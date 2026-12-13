# ExoCalc — planned

## Next release (after 1.5.0) — collecting; release only when Yan says so
Done, in main:
- [x] Height in feet and inches: "1780 mm in ft in", "in ft+in", "в футах и дюймах" → 5′ 10.08″; also "in lb oz", "in h min"
- [x] Fix: "1780 mm in ft+in" gave 5.92 ft (added 1 inch) instead of an error or the split
- [x] Sheets script ready to be a Marketplace add-on: menu under Extensions, works in AuthMode.NONE, dist/appsscript.json (scopes, urlFetchWhitelist)

To do:
- [ ] Google Workspace Marketplace: Cloud project, OAuth consent screen, privacy/terms pages on exokey.top, store listing (en/uk/ru), icons, screenshots, review
- [ ] Mirror release v1.5.0 on git.exokey.top (needs Yan: token or web UI)

Ideas:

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
