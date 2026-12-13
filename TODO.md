# ExoCalc — planned

## Next release (after 1.5.1) — collecting; release only when Yan says so

Done, in main:
- [x] Inch fractions: mixed numbers in input ("2 3/4\"", "5′ 10 1/2″"); output like a tape measure: "in in 1/16", "in ft in 1/8", "в дюймах дробью" (1/16)
- [x] Mac and Windows: Clear Sheet asks first, with "Don't ask again"; switch "Ask before clearing the sheet" in Settings

To do:
- [ ] Google Workspace Marketplace: Cloud project, OAuth consent screen, privacy/terms pages on exokey.top, store listing (en/uk/ru), icons, screenshots, review
- [ ] Mirror releases v1.5.0, v1.5.1 and v1.5.2 on git.exokey.top (needs Yan: token or web UI)

Ideas:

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
