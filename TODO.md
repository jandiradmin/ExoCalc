# ExoCalc — planned

## Next release (after 1.4.0) — collecting; release only when Yan says so
Done, in main:
- [x] Currency names in 5 languages with word forms: CAD, AUD, NZD, HKD, SGD, CZK, SEK, DKK, NOK, RON, MDL, MXN, PLN, CHF, JPY, CNY
- [x] Hints offer currency codes, not words ("дол" → USD CAD AUD…); phone keypad: USD key with 16 codes behind a long press; examples with codes
- [x] Yuan as in Chinese invoices: RMB, CNH, 元, 人民币, 块/kuai, 万元 (×10 000), 亿, CN¥, RMB¥, full-width signs
- [x] Codes glued to the amount: CNY133888, USD100; signs US$, C$, A$, HK$, NZ$, S$
- [x] Bare ¥ is yuan (was yen) with a hint: RMB/CNY for yuan, JPY for yen — mention in the release notes, old sheets change
- [x] Donate button: PayPal on Mac / Windows / Android, In-App Purchase tips on iOS

Before the release:
- [ ] Try on real devices: donate button opens PayPal (Mac, Windows, Android); USD long press on iPhone and Android; ¥ hint
- [ ] Yan: App Store Connect — Paid Apps agreement and 3 consumables (ids in CLAUDE.md, Donations); without them iOS hides the tips
- [ ] Release Mac + Windows + Android, iOS to TestFlight; site (engine.js, data.js, version, links), Homebrew tap, mirror on git.exokey.top, winget

Ideas:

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
