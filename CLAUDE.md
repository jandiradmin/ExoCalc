# ExoCalc — notes for Claude Code

Notepad calculator (Numi-like) for macOS, Windows and iPhone/iPad. Owner: Yan (answer in Russian, short numbered steps).

## Layout
- `Sources/ExoCalcCore/` — shared engine (Swift, Foundation only): Lexer, Parser (evaluates while parsing), Units, Rates, DateTime, Strings (ru/en/uk via `tr(key, args)`), Examples (welcome sheet + help examples).
- `Sources/ExoCalc/` — macOS app (AppKit + SwiftUI). Results column is `ResultOverlay` above the scroll view; result clicks are caught by a window-level event monitor in `CalcWindowController`. `Updater.swift` — GitHub Releases check + in-place install.
- `Sources/exocalc-cli/` — CLI and `--selftest` (SelfTest.swift: all engine cases).
- `iOS/` — iPhone/iPad app (SwiftUI + UITextView, own digits keypad `NumPad`, `KeyBar`). Project is generated: `cd iOS && xcodegen generate`. Team RU5B5M38AJ (free personal team: reinstall every 7 days).
- `windows/` — Tauri 2 app. `src/engine.js` is a JS port of the Swift engine, `src/data.js` holds units/strings tables (keep in sync with Swift by hand), `tests/selftest.mjs` mirrors SelfTest.swift.

## Rules
- Any engine change goes into BOTH Swift (`Sources/ExoCalcCore`) and JS (`windows/src/engine.js`, `data.js`), plus a test case in BOTH SelfTest.swift and selftest.mjs.
- New UI strings: add to `Strings.swift` AND `windows/src/data.js` (order: ru, en, uk).

## Build and test
```
./build.sh --install                      # Mac app → /Applications, runs selftest (native arch; UNIVERSAL=1 for arm64+x86_64)
.build/release/exocalc-cli --selftest
cd windows && node tests/selftest.mjs     # JS engine tests
cd iOS && xcodebuild -project ExoCalc-iOS.xcodeproj -scheme ExoCalc-iOS -destination 'id=00008150-000054D23CF0401C' -derivedDataPath /tmp/exo-ios-dev -allowProvisioningUpdates build
xcrun devicectl device install app --device 00008150-000054D23CF0401C /tmp/exo-ios-dev/Build/Products/Debug-iphoneos/ExoCalc.app
```

## Release (Mac + Windows)
1. Bump version in `Resources/Info.plist` (CFBundleShortVersionString, CFBundleVersion), `windows/package.json`, `windows/package-lock.json` (top), `windows/src-tauri/tauri.conf.json`, `windows/src-tauri/Cargo.toml`, `windows/src-tauri/Cargo.lock` (package `exocalc`).
2. Commit, `git tag vX.Y.Z && git push origin vX.Y.Z`, `gh release create vX.Y.Z --verify-tag --notes-file …` (notes in en/uk/ru).
3. Site page https://exokey.top/exocalc/ lives in ~/exokey/docs/exocalc: copy `windows/src/{engine,data,datetime}.js` to its `js/`, bump the version and the Windows .exe link, push ~/exokey main (deploys in ~1 min).
4. GitHub Actions attach `ExoCalc-macOS.zip` (macos.yml, universal, macOS 12+) and the Windows `.exe`/`.msi` + `latest.json` (windows.yml).

## Two places: GitHub (main) + git.exokey.top (mirror)
- GitHub works again (Dec 2026). Releases, tap and updater use GitHub; everything is also kept on https://git.exokey.top/yan/ExoCalc.
- `git push origin` pushes to both (origin has two push URLs; `github` remote is GitHub only).
- Each release: GitHub release via `gh` (Actions attach files), then the same release with the same files on git.exokey.top
  (web UI, or API `POST /api/v1/repos/yan/ExoCalc/releases/<id>/assets` with a token).
- Homebrew tap: GitHub jandiradmin/homebrew-tap (main) and git.exokey.top/yan/homebrew-tap (mirror) — push the same commit to both.
  `Casks/exocalc.rb` downloads from GitHub: version + sha256 of the Actions-built `ExoCalc-macOS.zip`.
- Fallback without GitHub Actions: Mac zip `UNIVERSAL=1 ./build.sh && ditto -c -k --keepParent build/ExoCalc.app build/ExoCalc-macOS.zip`;
  Windows `.exe` cross-built on the Mac (NSIS only, unsigned). One-time: `brew install nsis llvm lld`,
  `rustup target add x86_64-pc-windows-msvc`, `cargo install --locked cargo-xwin`.
```
cd windows
export PATH="$(brew --prefix llvm)/bin:$(brew --prefix lld)/bin:$PATH"
LC_ALL=en_US.UTF-8 npx tauri build --runner cargo-xwin --target x86_64-pc-windows-msvc --bundles nsis
```
  Check it in Parallels ("Windows 11" VM; `~/Downloads` is shared as `Z:\Downloads`): `<exe> /S` installs silently to `%LOCALAPPDATA%\ExoCalc`.

## Android
- Same Tauri app as Windows (`windows/`): desktop-only plugins sit behind `cfg(desktop)` in `lib.rs`/Cargo.toml; `src/mobile.js` is the phone keypad (iPhone layout), `platform.js` `isMobile` turns off tray/hotkey/updater calls. Android project: `windows/src-tauri/gen/android` (committed; `MainActivity.kt` handles insets).
- Build (arm64, ~8 MB):
```
cd windows
export ANDROID_HOME=/opt/homebrew/share/android-commandlinetools NDK_HOME=$ANDROID_HOME/ndk/27.2.12479018 JAVA_HOME=/opt/homebrew/opt/openjdk@17
npx tauri android build --apk --target aarch64
```
  Release builds are signed by gradle with `~/.android-keys/exocalc-upload.jks` (password in `~/.android-keys/exocalc.properties`, outside the repo). Losing it means users cannot update over the installed app.
  Each release: attach `ExoCalc_X.Y.Z_android.apk` to the GitHub release and bump the Android link on the site.

## Windows signing and winget
- Authenticode: SignPath Foundation (free OSS). windows.yml signs on tags only when repo variable `SIGNPATH_ORGANIZATION_ID` and secret `SIGNPATH_API_TOKEN` exist; project slug `ExoCalc`, policy `release-signing`, artifact config `installers` (= `windows/signpath/installers.xml`). After signing, updater `.sig` files are regenerated.
- winget: manifests in `windows/winget/<version>/` (package `jandiradmin.ExoCalc`), submitted as a PR to microsoft/winget-pkgs. Update URL + SHA256 for each release.

## Updates
- Windows: tauri-plugin-updater, endpoint `releases/latest/download/latest.json`, signed with the key in GitHub secret `TAURI_SIGNING_PRIVATE_KEY` (copy on the Mac: `~/.exocalc-keys/`). Losing the key breaks auto-update for installed copies.
- Mac: `Updater.swift` reads the GitHub API, downloads `ExoCalc-macOS.zip`, swaps the bundle after quit and relaunches.

## Google Sheets
- `sheets/`: `=EXOCALC(…)` custom functions (Apps Script). `node sheets/build.mjs` makes `sheets/dist/ExoCalc.gs` = windows/src engine + `sheets/src/main.js` + help sidebar; `node sheets/test.mjs` tests it. Rebuild after engine changes; attach to releases as `ExoCalc-Sheets.gs`.

## Chrome extension
- `chrome/`: select a price or a measurement on a page → card with conversions. `node chrome/build.mjs` makes `chrome/dist` (load unpacked; not committed) = `chrome/src` + windows/src engine, version from `windows/package.json`; `node chrome/test.mjs` tests `convert.js` (what is offered for a selection, target units). Rebuild after engine changes.

## Donations
- Mac / Windows / Android: Buy Me a Coffee link (buymeacoffee.com/exokey; was PayPal until 1.5.0), fixed in `SettingsView.swift` (`Donate`), `windows/src-tauri/src/lib.rs` (`open_donate`) and `platform.js`.
- iOS: In-App Purchase tips (`iOS/ExoCalc/Tips.swift`, App Review 3.1.1 — no external donate link in the iOS app). Hidden until the consumables
  `com.jandiradmin.exocalc.tip.small|medium|large` exist in App Store Connect.

- Next to it, everywhere: "More ExoKey apps: exokey.top" (`moreApps`). In store builds (iOS, Mac App Store, Google Play) it is plain text, not a link: the site has a donation button.
- Sheets (`sheets/src/help.html`) and the Chrome popup have both links.

## Plans
See `TODO.md` (iCloud sync after Apple Developer membership, iOS history, widget).
