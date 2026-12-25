import SwiftUI
import ExoCalcCore

struct ContentView: View {
    @EnvironmentObject var model: CalcModel
    @State private var showHelp = false
    @State private var showSettings = false
    @State private var confirmClear = false
    @State private var showHistory = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CalcEditor(model: model)
                    .ignoresSafeArea(.container, edges: .bottom)
                    .overlay(alignment: .bottom) {
                        if let step = model.demoStep { DemoCard(step: step) }
                        else if !model.status.isEmpty || model.total != nil || model.lastAnswer != nil { statusBar }
                    }
            }
            .background(Color(Theme.bg))
            .navigationTitle("ExoCalc")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(Theme.bg), for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showHelp = true } label: { Image(systemName: "questionmark.circle") }
                        .keyboardShortcut("/", modifiers: .command)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showHistory = true } label: { Image(systemName: "clock.arrow.circlepath") }
                        .keyboardShortcut("y", modifiers: .command)
                        .accessibilityLabel(tr("history"))
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Quick clear; always asks first (same dialog as the menu item).
                    Button { askClear() } label: {
                        // Same circle as "?" and "…", only red.
                        // Filled, so it reads as a calculator key and not as "©".
                        Image(systemName: "c.circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color(red: 1, green: 0.27, blue: 0.23))
                    }
                    .accessibilityLabel(tr("clearSheet"))
                    Menu {
                        Button { model.editor?.undoStep() } label: { Label(tr("undo"), systemImage: "arrow.uturn.backward") }
                        Button { model.editor?.redoStep() } label: { Label(tr("redo"), systemImage: "arrow.uturn.forward") }
                        Divider()
                        Button { showHistory = true } label: { Label(tr("history"), systemImage: "clock.arrow.circlepath") }
                        Button { model.editor?.copyAll() } label: { Label(tr("copyAll"), systemImage: "doc.on.doc") }
                        Button { model.insertExamples() } label: { Label(tr("examples"), systemImage: "text.badge.plus") }
                        Button { model.startDemo() } label: { Label(tr("demoTitle"), systemImage: "play.circle") }
                        Button { model.refreshRates() } label: { Label(tr("refreshNow"), systemImage: "arrow.clockwise") }
                        Divider()
                        Button(role: .destructive) { askClear() } label: { Label(tr("clearSheet"), systemImage: "trash") }
                    } label: { Image(systemName: "ellipsis.circle") }
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .keyboardShortcut(",", modifiers: .command)
                }
            }
            .confirmationDialog(tr("clearSheet"), isPresented: $confirmClear, titleVisibility: .visible) {
                Button(tr("clearSheet"), role: .destructive) { model.clearSheet() }
                Button(tr("clearDontAsk"), role: .destructive) { model.askBeforeClear = false; model.clearSheet() }
            } message: {
                Text(tr("clearConfirm"))
            }
            .sheet(isPresented: $showHistory) { HistorySheet(history: model.history).environmentObject(model) }
            .sheet(isPresented: $showHelp) { HelpSheet().environmentObject(model) }
            .sheet(isPresented: $showSettings) { SettingsSheet().environmentObject(model) }
            .onAppear {
                if !model.pendingDemo {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { model.editor?.appDidReturn(coldStart: true) }
                }
                guard model.pendingDemo else { return }
                model.pendingDemo = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { model.startDemo() }
            }
        }
    }

    private func askClear() {
        if model.askBeforeClear { confirmClear = true } else { model.clearSheet() }
    }

    private var statusBar: some View {
        let text = model.status
        let color: Color = model.statusIsCopy ? Color(Theme.result)
            : (model.status.hasPrefix("⚠") ? Color(Theme.hint) : Color(Theme.status))
        return HStack(spacing: 10) {
            Text(text)
                .font(.caption)
                .foregroundColor(color)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let t = model.total {
                Button { model.copyTotal() } label: {
                    Text("Σ " + t.text).font(.footnote.weight(.medium).monospacedDigit())
                        .foregroundColor(Color(t.number == nil ? Theme.hint : Theme.result))
                }
                .buttonStyle(.plain)
                .layoutPriority(1)
                .accessibilityHint(tr("totalTip"))
            }
            if let a = model.lastAnswer {
                Menu {
                    Section(a.full) {
                        ShareLink(item: a.full) { Label(tr("shareFull"), systemImage: "equal.square") }
                        ShareLink(item: a.result) { Label(tr("shareResult"), systemImage: "number.square") }
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.footnote.weight(.medium))
                        .foregroundColor(Color(Theme.result))
                        .frame(width: 32, height: 22)
                        .contentShape(Rectangle())
                }
                .layoutPriority(1)
                .accessibilityLabel(tr("share"))
            }
        }
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(Theme.bg))
            .animation(.easeOut(duration: 0.15), value: model.status)
    }
}

/// Caption of the demo lesson with Skip / Next.
struct DemoCard: View {
    @EnvironmentObject var model: CalcModel
    let step: Int

    var body: some View {
        let steps = Examples.demoSteps()
        let last = step + 1 >= steps.count
        VStack(alignment: .leading, spacing: 12) {
            if steps[step].caption == tr("demoKeys") {
                // The real keypad, playing a hold and a page swipe by itself (try it too).
                KeypadPreview()
                    .frame(height: 256)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            if steps[step].caption == tr("demo4") {
                // A sample of the hint bar after "12 inches in": the unit used most comes first.
                HStack(spacing: 5) {
                    ForEach(["mm", "cm", "m", "ft", "km"], id: \.self) { w in
                        Text(w)
                            .font(.system(size: 16, weight: .medium, design: .monospaced))
                            .foregroundColor(Color(Theme.unit))
                            .padding(.horizontal, 11).padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.17)))
                    }
                }
            }
            Text(steps[step].caption)
                .font(.body.weight(.medium))
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("\(step + 1)/\(steps.count)")
                    .font(.footnote.monospacedDigit())
                    .foregroundColor(.secondary)
                Spacer()
                if !last {
                    Button(tr("demoSkip")) { model.endDemo() }
                        .foregroundColor(.secondary)
                        .padding(.trailing, 8)
                }
                Button(last ? tr("demoStart") : tr("demoNext")) { model.nextDemoStep() }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(Theme.result).opacity(0.8))
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(white: 0.17)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.12)))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 4)
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.easeOut(duration: 0.2), value: step)
    }
}

/// Demo lesson: a copy of the digits keypad that shows holds and page swipes.
struct KeypadPreview: UIViewRepresentable {
    func makeUIView(context: Context) -> NumPad {
        let p = NumPad(target: nil, preview: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { p.playShowcase() }
        return p
    }
    func updateUIView(_ p: NumPad, context: Context) {}
    static func dismantleUIView(_ p: NumPad, coordinator: ()) { p.stopShowcase() }
}

struct HelpSheet: View {
    @EnvironmentObject var model: CalcModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { model.startDemo() }
                    } label: {
                        Label(tr("demoTitle"), systemImage: "play.circle.fill")
                            .font(.headline)
                    }
                    Text(tr("helpTapHint"))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                let notes = Examples.helpNotes()
                ForEach(Array(Examples.helpSections().enumerated()), id: \.offset) { _, sec in
                    Section(sec.0) {
                        if let n = notes[sec.0] { Text(n).font(.footnote).foregroundColor(.secondary) }
                        ForEach(sec.1, id: \.self) { ex in
                            Button {
                                model.insertLine(ex)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                if let n = notes[ex] { Text(n).font(.footnote).foregroundColor(.secondary).multilineTextAlignment(.leading) }
                                HStack {
                                    Text(ex).font(.system(.body, design: .monospaced)).foregroundColor(.primary)
                                    Spacer()
                                    Text(model.engine.evaluate(ex).display ?? "")
                                        .font(.system(.body, design: .monospaced))
                                        .foregroundColor(Color(Theme.result))
                                        .lineLimit(1)
                                }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(tr("help"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(tr("done")) { dismiss() } }
            }
        }
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var m: CalcModel
    @Environment(\.dismiss) private var dismiss

    private var preview: String {
        m.engine.number(1234567.5, decimals: m.calcSettings.decimals) + "   ·   " + m.engine.number(0.125, decimals: m.calcSettings.decimals)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("numbers")) {
                    Picker(tr("decimalSep"), selection: $m.decimalSeparator) {
                        Text(tr("dot")).tag(".")
                        Text(tr("comma")).tag(",")
                    }
                    Picker(tr("groupSep"), selection: $m.groupingSeparator) {
                        Text(tr("gNone")).tag("")
                        Text(tr("gSpace")).tag(" ")
                        Text(tr("gComma")).tag(",")
                        Text(tr("gDot")).tag(".")
                        Text(tr("gApos")).tag("'")
                    }
                    Stepper(value: $m.decimals, in: 0...10) { Text(tr("decimals", String(m.decimals))) }
                    Toggle(tr("trimZeros"), isOn: $m.trimZeros)
                    Picker(tr("dateFormat"), selection: $m.dateFormat) {
                        Text("31.12.2026").tag("dmy")
                        Text("12/31/2026").tag("mdy")
                        Text("2026-12-31").tag("ymd")
                    }
                    HStack {
                        Text(tr("example"))
                        Spacer()
                        Text(preview).font(.system(.footnote, design: .monospaced)).foregroundColor(Color(Theme.result))
                    }
                }
                Section(tr("font")) {
                    Stepper(value: $m.fontSize, in: 12...30, step: 1) { Text(tr("fontSize", String(Int(m.fontSize)))) }
                }
                Section {
                    Toggle(tr("lastLines"), isOn: $m.lastLinesOnly)
                } footer: {
                    Text(tr("lastLinesHint"))
                }
                Section(tr("behavior")) {
                    Picker(tr("language"), selection: $m.language) {
                        Text(tr("langSystem")).tag("")
                        Text("Русский").tag("ru")
                        Text("Українська").tag("uk")
                        Text("English").tag("en")
                        Text("Español").tag("es")
                        Text("Français").tag("fr")
                    }
                    Toggle(tr("askBeforeClear"), isOn: $m.askBeforeClear)
                }
                Section {
                    Toggle(tr("icloudSync"), isOn: Binding(get: { m.icloudSync }, set: { m.icloudSync = $0 }))
                } footer: {
                    Text(tr("icloudSyncHint"))
                }
                Section(tr("rates")) {
                    Toggle(tr("useNBU"), isOn: $m.useNBU)
                    Text(m.ratesStatus).font(.footnote).foregroundColor(.secondary)
                    Button(tr("refreshNow")) { m.refreshRates() }
                    Text(tr("ratesSources")).font(.caption).foregroundColor(.secondary)
                }
                TipSection()
                // Plain text: the site has a donation button (App Review 3.1.1).
                Section { Text(tr("moreApps")).font(.footnote).foregroundColor(.secondary) }
            }
            .navigationTitle(tr("settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(tr("done")) { dismiss() } }
            }
        }
    }
}

struct HistorySheet: View {
    @ObservedObject var history: History
    @EnvironmentObject var model: CalcModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var confirmClearAll = false

    private var filtered: [History.Entry] {
        query.isEmpty ? history.entries : history.entries.filter { $0.line.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                if history.entries.isEmpty {
                    Text(tr("historyEmpty")).foregroundColor(.secondary)
                } else {
                    Section {
                        ForEach(filtered) { e in row(e) }
                            .onDelete { idx in history.remove(ids: Set(idx.map { filtered[$0].id })) }
                    } footer: {
                        Text(tr("historyHintTouch"))
                    }
                }
            }
            .searchable(text: $query, prompt: tr("searchHistory"))
            .navigationTitle(tr("history"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("clearAll"), role: .destructive) { confirmClearAll = true }
                        .disabled(history.entries.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) { Button(tr("done")) { dismiss() } }
            }
            .confirmationDialog(tr("clearAll"), isPresented: $confirmClearAll, titleVisibility: .visible) {
                Button(tr("clearAll"), role: .destructive) { history.clear() }
            }
        }
    }

    private func row(_ e: History.Entry) -> some View {
        Button {
            model.insertLine(e.expr)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(e.expr)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.primary)
                HStack {
                    Text(e.date, format: .dateTime.day().month(.twoDigits).hour().minute())
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if let n = e.note {
                        Text(n).font(.caption).foregroundColor(Color(Theme.unit)).lineLimit(1)
                    }
                    Spacer()
                    Text(e.result)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(Color(Theme.result))
                }
            }
        }
        .contextMenu {
            Button { model.insertLine(e.expr); dismiss() } label: { Label(tr("insertToSheet"), systemImage: "text.insert") }
            Button { UIPasteboard.general.string = e.line } label: { Label(tr("copyExprResult"), systemImage: "doc.on.doc") }
            Button(role: .destructive) { history.remove(ids: [e.id]) } label: { Label(tr("delete"), systemImage: "trash") }
        }
    }
}
