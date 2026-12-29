# ExoCalc — planned

## Next release (after 1.5.1) — collecting; release only when Yan says so

To do:
- [x] Google Workspace Marketplace: approved 2026-12-15 (script version 3 = 1.5.6). Next: trademark line in the listing, uk/ru listing languages, site guide → Marketplace link. Each new Sheets release: paste new .gs, new deployment version, update Script version in App Configuration
- [ ] Mirror releases v1.5.0 … v1.5.8 on git.exokey.top (needs Yan: token or web UI)

- [ ] New app icon on iPhone (next iOS version): `design/icon-2027/icon-ios-1024.png` → `AppIcon.appiconset/icon-1024.png`. Do not withdraw the build waiting for App Review because of it. Done for 1.5.11: Mac, Windows, Android, Chrome, Sheets, docs (`design/icon-2027/make-sizes.swift` draws the sizes). Left: store listings, new Play AAB, icons on exokey.top (docs/media → media/exocalc).

Ideas:
- 1.5.8 (Sheets): one formula =EXOCALC_WORDS(amount; currency; language) — with a currency (argument or from the expression) it writes money in words, without — a plain number; keep EXOCALC_MONEYWORDS as an alias. Decide after the Marketplace review.

1.5.11 (released 2026-12-29): new icon; amperes, volts, more power units, W = V × A; percentages in Help and the lesson; share the last result (Mac, Android).
1.5.10 (released 2026-12-22): new lesson, hint bar that learns (iOS, Android) with unit names in the right form, inch/foot signs as a conversion target; Mac 1.5.10 (20) in TestFlight, iOS 1.2.2 (27).
1.5.9 (released 2026-12-20): fraction signs (½, 2¾, ³⁄₁₆) in input, results and keypads; Σ of the column or selection in the status line (bare number, errors for non-numbers and mixed units), selected rows copied as one editable expression; Mac App Store build without the Buy Me a Coffee link; iOS 1.2.1 (26).
1.5.8 (released 2026-12-18): phone keypad — swipe between pages, page dots, corner hints, demo step with the live keypad; duplicate unit in the Android hold menu fixed.
1.5.7 (released 2026-12-16): day/week/month/year in the interface language (plural forms), untouched examples follow a language change, "год" = hours unless the interface is Russian, "в днях"/"у тижнях"; iOS 1.2 (24).
1.5.6 (released 2026-12-14): 2^10 kg, keypad page 2 (units left, gray right), long press shows the key's own unit, Sheets EXOCALC_WORDS / EXOCALC_MONEYWORDS; iOS 1.2 (23).
1.5.5 (released 2026-12-13): fractions in tape-measure order, no rates line on iOS, no USD/UAH in Settings; iOS 1.2 (22).
1.5.4 (released 2026-12-13): phone keypad — ⌫ above Enter, mm key, inch fraction key 1/16, data units in "other"; iOS 1.2 (21).
1.5.3 (released 2026-12-13): inch fractions (2 3/4", in in 1/16, дробью), Mac/Windows clear confirmation with "don't ask again", help examples.
1.5.2 (released 2026-12-13): 4 empty rows under the caret, setting "last 20 lines", back after a minute → new line + digits keypad; iOS "clear and don't ask again" + setting. Not yet tried on devices.
1.5.1 (released 2026-12-13): feet and inches ("in ft in", "lb oz"), fix "in ft+in", donate → Buy Me a Coffee, Sheets menu under Extensions; pages /exocalc/sheets, /privacy, /terms.
1.5.0 (released 2026-12-12): currency names and codes, Chinese yuan formats, ¥ = yuan with a hint, donate button, Google Sheets script.

## Sync between devices
- [x] iPhone ↔ iPad via iCloud key-value store (iOS/ExoCalc/CloudSync.swift; sheet, history, settings except font size; rates are not synced)
- [ ] Mac via the same store (identifier RU5B5M38AJ.com.jandiradmin.exocalc): needs a provisioning profile with iCloud for the Developer ID build
  - First sync / conflicts: history = union by date (duplicates collapsed);
    sheet = the most recently edited one, lines of the other sheet go to history marked "from <device>, <date>";
    settings = most recently changed. Same rule for offline edits on two devices later. No line-by-line merging.
- [ ] Later, if Windows is needed: own server, no registration, end-to-end encrypted.
      One device creates a sync code (QR / 24 characters); the code gives both the ID (hash) and the key (HKDF).
      The server stores only encrypted blobs and never sees the key.

## Later
- [ ] iPhone/iPad: widget / Shortcuts action
- [ ] iPhone/iPad: TestFlight / App Store (needs Apple Developer membership, $99/yr)
- [ ] Mac: notarization once the Apple Developer membership is active
