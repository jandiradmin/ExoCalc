# ExoCalc — planned

## Next release (after 1.5.1) — collecting; release only when Yan says so

Done, in main:
- [x] Room below: 4 empty rows under the caret (all apps)
- [x] Setting "Show only the last 20 lines" (off by default): older lines scroll off the top, still on the sheet
- [x] Back within a minute: caret and keyboard as left. Later: caret on a new empty last line, digits keypad on phones
- [ ] Try on devices: iPhone (keypad after >1 min), Mac (hide/show window), Android, Windows

To do:
- [ ] Google Workspace Marketplace: Cloud project, OAuth consent screen, privacy/terms pages on exokey.top, store listing (en/uk/ru), icons, screenshots, review
- [ ] Mirror releases v1.5.0 and v1.5.1 on git.exokey.top (needs Yan: token or web UI)

Ideas:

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
