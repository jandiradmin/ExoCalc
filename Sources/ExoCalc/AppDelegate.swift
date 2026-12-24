import AppKit
import SwiftUI
import Combine
import ExoCalcCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    let rates = RateStore(cacheURL: Storage.ratesURL)
    lazy var engine = Engine(rates: rates)
    let history = History()
    var calc: CalcWindowController!
    var statusItem: NSStatusItem!
    var settingsWindow: NSWindow?
    var helpWindow: NSWindow?
    var historyWindow: NSWindow?

    private var cancellables = Set<AnyCancellable>()
    private var lastHotKey: (Int, Int) = (-1, -1)
    private var refreshTimer: Timer?
    private var updateTimer: Timer?
    private var lastLang: Lang = L10n.lang
    private var snapshotMode = false

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        let s = AppSettings.shared
        NSApp.setActivationPolicy(s.showInDock ? .regular : .accessory)
        rates.useNBU = s.useNBU
        engine.settings = s.calcSettings

        calc = CalcWindowController(engine: engine, history: history)
        calc.onHide = { [weak self] in self?.hideWindow() }
        calc.hotKeyText = { HotKeyFormat.string(code: AppSettings.shared.hotKeyCode, mods: AppSettings.shared.hotKeyMods) }
        calc.ratesText = { [weak self] in self?.ratesTimeText() ?? "" }
        calc.applyAppearance()
        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
            makeSnapshot(to: CommandLine.arguments[i + 1])
            return
        }
        calc.loadState()
        let sync = CloudSync(calc: calc, history: history)
        sync.prepare()
        calc.sync = sync
        sync.settingsMaybeChanged()   // remembers the current settings
        sync.start()

        buildMainMenu()
        setupStatusItem()

        HotKey.shared.action = { [weak self] in self?.toggleWindow() }
        applyHotKey()

        rates.onChange = { [weak self] in
            self?.calc.recalc()
            self?.updateRatesStatus()
        }
        updateRatesStatus()
        refreshRates()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.rates.isStale { self.refreshRates() }
        }

        // Updates from GitHub Releases: shortly after start and every 12 hours.
        Updater.shared.onChange = { [weak self] in self?.calc.updateStatus() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { Updater.shared.check() }
        updateTimer = Timer.scheduledTimer(withTimeInterval: 12 * 3600, repeats: true) { _ in Updater.shared.check() }

        s.objectWillChange
            .sink { [weak self] _ in DispatchQueue.main.async { self?.settingsChanged() } }
            .store(in: &cancellables)

        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.calc.sync?.start()
            if self?.calc.window.isVisible == true { self?.calc.didReturn() }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(appResigned),
                                               name: NSApplication.didResignActiveNotification, object: nil)
        showWindow()
        if calc.pendingDemo {
            calc.pendingDemo = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.calc.demo.start() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    /// Renders the window with the example sheet to a PNG (for README screenshots) and quits.
    private func makeSnapshot(to path: String) {
        snapshotMode = true
        calc.textView.string = calc.welcomeText()
        calc.recalc()
        calc.window.setContentSize(NSSize(width: 760, height: 760))
        calc.window.center()
        calc.window.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.calc.recalc()
            FileHandle.standardError.write((self.calc.textView.debugSlots() + "\n").data(using: .utf8)!)
            if let view = self.calc.window.contentView?.superview,
               let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: rep)
                if let data = rep.representation(using: .png, properties: [:]) {
                    try? data.write(to: URL(fileURLWithPath: path))
                }
            }
            exit(0)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if snapshotMode { return }
        calc.recordCurrentLine()
        calc.saveState()
    }

    private func settingsChanged() {
        let s = AppSettings.shared
        if rates.useNBU != s.useNBU {
            rates.useNBU = s.useNBU
            calc.pins.clearRates()   // the rate source changed: recalculate with the new rates
            updateRatesStatus()
        }
        calc.applyAppearance()
        calc.sync?.settingsMaybeChanged()
        if lastHotKey != (s.hotKeyCode, s.hotKeyMods) { applyHotKey() }
        let policy: NSApplication.ActivationPolicy = s.showInDock ? .regular : .accessory
        if NSApp.activationPolicy() != policy {
            NSApp.setActivationPolicy(policy)
            if policy == .regular { NSApp.activate(ignoringOtherApps: true) }
        }
        statusItem?.isVisible = s.showInMenuBar || !s.showInDock
        if lastLang != L10n.lang {
            lastLang = L10n.lang
            calc.retranslateExamples()
            buildMainMenu()
            for w in [helpWindow, historyWindow] { w?.close() }
            helpWindow = nil
            historyWindow = nil
            settingsWindow?.title = tr("settingsTitle")
            updateRatesStatus()
        }
    }

    // MARK: - Window

    @objc func toggleWindow() {
        if calc.window.isVisible && calc.window.isKeyWindow && NSApp.isActive {
            hideWindow()
        } else {
            showWindow()
        }
    }

    @objc func showWindow() {
        NSApp.activate(ignoringOtherApps: true)
        calc.window.makeKeyAndOrderFront(nil)
        calc.window.makeFirstResponder(calc.textView)
        calc.didReturn()
    }

    @objc func hideWindow() {
        calc.didLeave()
        calc.recordCurrentLine()
        calc.saveState()
        calc.window.orderOut(nil)
        let others = [settingsWindow, helpWindow, historyWindow].contains { $0?.isVisible == true }
        if !others { NSApp.hide(nil) }
    }

    @objc private func appResigned() {
        calc.didLeave()
        guard AppSettings.shared.hideOnDeactivate, calc.window.isVisible else { return }
        calc.recordCurrentLine()
        calc.saveState()
        calc.window.orderOut(nil)
    }

    // MARK: - Hotkey

    func applyHotKey() {
        let s = AppSettings.shared
        lastHotKey = (s.hotKeyCode, s.hotKeyMods)
        let ok = HotKey.shared.register(code: UInt32(s.hotKeyCode), mods: UInt32(s.hotKeyMods))
        if !ok {
            calc.flashStatus(tr("hotkeyBusy", HotKeyFormat.string(code: s.hotKeyCode, mods: s.hotKeyMods)))
        }
        calc.updateStatus()
    }

    // MARK: - Rates

    @objc func refreshRates() {
        AppSettings.shared.ratesStatus = tr("updating")
        rates.refresh { [weak self] ok in
            if !ok { self?.calc.flashStatus(tr("ratesFailed")) }
            self?.updateRatesStatus()
        }
    }

    func ratesTimeText() -> String {
        guard let d = rates.updated else { return tr("never") }
        let f = DateFormatter()
        f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "dd.MM HH:mm"
        return f.string(from: d)
    }

    func updateRatesStatus() {
        var s = rates.updated == nil ? tr("ratesNotLoaded") : tr("ratesUpdated", ratesTimeText())
        if AppSettings.shared.useNBU, let nd = rates.nbuDate { s += " · " + tr("nbuOn", nd) }
        AppSettings.shared.ratesStatus = s
        calc.updateStatus()
    }

    // MARK: - Windows

    private func makeWindow<V: View>(_ title: String, _ view: V, resizable: Bool) -> NSWindow {
        let w = NSWindow(contentViewController: NSHostingController(rootView: view))
        w.title = title
        w.styleMask = resizable ? [.titled, .closable, .resizable] : [.titled, .closable]
        w.isReleasedWhenClosed = false
        w.appearance = NSAppearance(named: .darkAqua)
        w.center()
        return w
    }

    @objc func showSettings() {
        if settingsWindow == nil {
            settingsWindow = makeWindow(tr("settingsTitle"),
                                        SettingsView(onRefresh: { [weak self] in self?.refreshRates() }),
                                        resizable: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func showHelp() {
        if helpWindow == nil {
            let view = HelpView(engine: engine, onInsert: { [weak self] expr in
                self?.calc.insertLine(expr)
                self?.showWindow()
            }, onDemo: { [weak self] in
                self?.helpWindow?.close()
                self?.showWindow()
                self?.calc.demo.start()
            })
            helpWindow = makeWindow(tr("helpTitle"), view, resizable: true)
        }
        NSApp.activate(ignoringOtherApps: true)
        helpWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func showHistory() {
        if historyWindow == nil {
            let view = HistoryView(history: history) { [weak self] expr in
                self?.calc.insertLine(expr)
                self?.showWindow()
            }
            historyWindow = makeWindow(tr("historyTitle"), view, resizable: true)
        }
        NSApp.activate(ignoringOtherApps: true)
        historyWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc func biggerFont() { AppSettings.shared.fontSize = min(40, AppSettings.shared.fontSize + 1) }
    @objc func smallerFont() { AppSettings.shared.fontSize = max(10, AppSettings.shared.fontSize - 1) }
    @objc func resetFont() { AppSettings.shared.fontSize = 15 }

    // MARK: - Status bar item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let b = statusItem.button {
            b.image = StatusIcon.make()
            b.target = self
            b.action = #selector(statusClicked(_:))
            b.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem.isVisible = AppSettings.shared.showInMenuBar || !AppSettings.shared.showInDock
    }

    @objc private func statusClicked(_ sender: Any?) {
        let e = NSApp.currentEvent
        if e?.type == .rightMouseUp || e?.modifierFlags.contains(.control) == true {
            statusItem.menu = makeStatusMenu()
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggleWindow()
        }
    }

    private func hiddenUnless(_ on: Bool, _ i: NSMenuItem) -> NSMenuItem { i.isHidden = !on; return i }

    @objc func checkUpdates() {
        showWindow()
        calc.flashStatus(tr("updChecking"))
        Updater.shared.check { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let r?):
                let a = NSAlert()
                a.messageText = tr("updAvailable", r.version).replacingOccurrences(of: "⬆ ", with: "")
                a.addButton(withTitle: tr("updInstall"))
                a.addButton(withTitle: tr("cancel"))
                if a.runModal() == .alertFirstButtonReturn { self.calc.installUpdate() }
            case .success(nil):
                self.calc.flashStatus(tr("updNone", Updater.shared.currentVersion))
            case .failure(let e):
                self.calc.flashStatus(tr("updFailed", e.localizedDescription))
            }
        }
    }

    #if !APPSTORE
    @objc private func donate() { Donate.open() }
    @objc private func openSite() { Donate.openSite() }
    #endif

    private func makeStatusMenu() -> NSMenu {
        let m = NSMenu()
        func add(_ title: String, _ action: Selector) {
            let it = NSMenuItem(title: title, action: action, keyEquivalent: "")
            it.target = self
            m.addItem(it)
        }
        let hk = HotKeyFormat.string(code: AppSettings.shared.hotKeyCode, mods: AppSettings.shared.hotKeyMods)
        add(tr("showHide", hk), #selector(toggleWindow))
        add(tr("history"), #selector(showHistory))
        add(tr("help"), #selector(showHelp))
        add(tr("settings…"), #selector(showSettings))
        add(tr("refreshRates"), #selector(refreshRates))
        if Updater.enabled { add(tr("updCheck") + "…", #selector(checkUpdates)) }
        #if !APPSTORE
        add(tr("donate"), #selector(donate))
        #endif
        m.addItem(.separator())
        let quit = NSMenuItem(title: tr("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        m.addItem(quit)
        return m
    }

    // MARK: - Main menu (needed for ⌘C/⌘V and shortcuts)

    private func buildMainMenu() {
        let main = NSMenu()

        func item(_ title: String, _ action: Selector?, _ key: String,
                  _ mods: NSEvent.ModifierFlags = [.command], target: AnyObject? = nil) -> NSMenuItem {
            let it = NSMenuItem(title: title, action: action, keyEquivalent: key)
            it.keyEquivalentModifierMask = mods
            it.target = target
            return it
        }
        func submenu(_ title: String, _ items: [NSMenuItem]) {
            let holder = NSMenuItem()
            let menu = NSMenu(title: title)
            items.forEach { menu.addItem($0) }
            holder.submenu = menu
            main.addItem(holder)
        }

        submenu("ExoCalc", [
            item(tr("about"), #selector(showAbout), "", [], target: self),
            .separator(),
            hiddenUnless(Updater.enabled, item(tr("updCheck") + "…", #selector(checkUpdates), "", [], target: self)),
            item(tr("settings…"), #selector(showSettings), ",", target: self),
            .separator(),
            item(tr("closeWindow"), #selector(NSWindow.performClose(_:)), "w"),
            item(tr("quit"), #selector(NSApplication.terminate(_:)), "q"),
        ])

        let find = item(tr("find…"), #selector(NSTextView.performFindPanelAction(_:)), "f")
        find.tag = Int(NSTextFinder.Action.showFindInterface.rawValue)
        submenu(tr("edit"), [
            item(tr("undo"), Selector(("undo:")), "z"),
            item(tr("redo"), Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item(tr("cut"), #selector(NSText.cut(_:)), "x"),
            item(tr("copy"), #selector(NSText.copy(_:)), "c"),
            item(tr("paste"), #selector(NSText.paste(_:)), "v"),
            item(tr("selectAll"), #selector(NSText.selectAll(_:)), "a"),
            .separator(),
            item(tr("copyLine"), #selector(CalcWindowController.copyCurrentLine(_:)), "c", [.command, .shift], target: calc),
            item(tr("copyResult"), #selector(CalcWindowController.copyCurrentResult(_:)), "c", [.command, .control], target: calc),
            item(tr("copyAll"), #selector(CalcWindowController.copyAll(_:)), "c", [.command, .option], target: calc),
            .separator(),
            find,
            item(tr("complete"), #selector(NSTextView.complete(_:)), "\u{1b}", [.option]),
        ])

        submenu(tr("sheet"), [
            item(tr("examples"), #selector(CalcWindowController.insertExamples(_:)), "e", [.command, .shift], target: calc),
            item(tr("clearSheet"), #selector(CalcWindowController.clearSheet(_:)), "k", target: calc),
            item(tr("history"), #selector(showHistory), "y", target: self),
            .separator(),
            item(tr("bigger"), #selector(biggerFont), "=", target: self),
            item(tr("smaller"), #selector(smallerFont), "-", target: self),
            item(tr("actualSize"), #selector(resetFont), "0", target: self),
            .separator(),
            item(tr("refreshRates"), #selector(refreshRates), "r", target: self),
        ])

        let f1 = String(Character(Unicode.Scalar(UInt32(NSF1FunctionKey))!))
        var helpItems = [
            item(tr("helpItem"), #selector(showHelp), f1, [], target: self),
            item(tr("helpAlt"), #selector(showHelp), "/", [.command], target: self),
            .separator(),
            item(tr("demoTitle"), #selector(CalcWindowController.startDemo(_:)), "", [], target: calc),
        ]
        #if !APPSTORE
        helpItems += [.separator(), item(tr("donate"), #selector(donate), "", [], target: self),
                      item(tr("moreApps"), #selector(openSite), "", [], target: self)]
        #endif
        submenu(tr("help"), helpItems)

        NSApp.mainMenu = main
    }
}
