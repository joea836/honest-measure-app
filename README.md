# Honest Construction Calculator: feet, inch and fraction calculator for iPhone

Honest Construction Calculator is an iPhone app for builders and carpenters. It adds, subtracts, multiplies and divides
feet, inches and fractions (and metric), and has guided jobs for rafters, stairs, concrete,
spacing marks and area. One payment unlocks everything; there is no subscription and no account.

## What is here

- `HonestMeasure.xcodeproj` – the Xcode project. Open it in Xcode 26 or later; nothing else to install.
- `HonestMeasure/` – the app's screens (SwiftUI). Every file in this folder is part of the app.
- `HonestMeasureUITests/` – tests that drive the real app on an iPhone simulator and take screenshots.
- `MeasureEngine/` – a Swift package with two parts:
  - `MeasureEngine`: the maths. Feet-inch-fraction quantities, the keypad's typing rules, the
    calculator and the job solvers. Pure Swift, no screens, no storage.
  - `ScreenModels`: what each job screen shows (fields, answers, the line drawing, saved data),
    worked out without SwiftUI so it can be tested anywhere.
- `docs/` – the App Store listing text and the privacy page.

## Running the tests

On a Mac: `cd MeasureEngine && swift test`, then run the `HonestMeasure` scheme's tests in Xcode.

On Linux (maths and screen logic only): `docker run --rm -v "$PWD/MeasureEngine":/pkg -w /pkg swift:6.1-noble swift test`

## Cloud builds

- `Tests` workflow: the plain-Swift tests on Linux, on every push.
- `App` workflow: builds the app on a Mac, runs the on-phone tests and force-pushes the
  screenshots to a `ci-screenshots-<branch>` branch. It only runs when app code changes.
- `TestFlight` workflow: run by hand. Builds a signed copy and uploads it to App Store Connect.
  Needs four repository secrets: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `ASC_TEAM_ID`.

## The purchase

One non-consumable in-app purchase unlocks the paid jobs, saving and sharing. Its product id is
in `HonestMeasure/Shop.swift` and must match the one created in App Store Connect:
`uk.co.strawberryworks.honestmeasure.pro`.

## Translations

Edit the English keys, Spanish and French translations, and British English overrides in
`scripts/make_strings.py`. Run `python3 scripts/make_strings.py` from the repository root
to regenerate `Shared/Localizable.xcstrings`. Both the app and widget targets include the
`Shared` folder, so Xcode bundles these translations with each target.

## Fonts

The design uses Barlow and Barlow Condensed, from Google Fonts, under the SIL Open Font Licence.
The font files and the licence (`OFL.txt`, which must ship with them) are in `Shared/Fonts/`, which the app and its widget both use.
