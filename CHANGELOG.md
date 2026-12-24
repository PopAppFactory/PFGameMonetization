# Changelog

Every release, newest first: the version, the date, and what a consumer pinning the previous
version has to change.

## Unreleased

Lifetime is paid at once. The package no longer has a free week of its own: the free week is the
monthly subscription's introductory offer, and the App Store runs it.

- **The start card.** Lifetime goes through the parents' gate to the App Store's purchase, as
  monthly does. Its line reads "Pay once, keep it forever", in 22 languages. For an account that
  has had the free week, the card takes the app's `premiumTitle` and `premiumText`, since
  `startTitle` offers the week.
- **`-PilotLapseAfter <seconds>`** lapses the simulated subscription that long after it starts. It
  replaces `-PilotWeek`, and simulates the store by itself.
- **`-PilotPremium ended`** is a lapsed subscription.

An app moving from 0.1.0 changes:

- `PremiumAccess.trial(endsOn:)` is gone: take the case out of each `switch`. A subscriber in the
  free week is `.subscribed`.
- `PremiumAccessing.startTrial()` is gone: take it out of the app's own stubs.
- `PremiumAccessModel` takes no `trialStore`, `now` or `trialLength`, `PremiumAccess.rule` takes no
  `trialEnd` or `now`, and `TrialStoring` is gone.
- An app that words `.startLifetimeTerms` itself words the new line.
- `-PilotWeek` and `-PilotPremium trial` are gone.

## 0.1.0, 2026-12-24

The first version. An app linking it has nothing earlier to change. It holds:

- **The access rule.** A player who first downloaded the app before its cut-off date is an
  earlier buyer and plays for free. Everyone else gets a 7-day free week, then needs a monthly
  subscription or a lifetime purchase. A one-time purchase an older version sold can count as a
  lifetime one.
- **The stores.** `AppStorePremiumStore` reads the download's record and the account's
  purchases through StoreKit 2. `KeychainPremiumStore` keeps the free week's end and the
  earlier-buyer answer on the device. `SimulatedPremiumStore` stands in for the App Store in
  DEBUG builds.
- **The model and the prompts.** `PremiumAccessModel` gives the access, one of eight states such
  as `.trial`, `.subscribed` or `.ended`. `PremiumPromptPolicy` says which card the menu and Play
  call for, and `PremiumPrompter` carries its answer out for a screen. The menu brings the ended
  card up by itself once a launch, and not after Play has shown it.
- **The services.** `PremiumRuntime` builds the stores, the model and the launch's policy once, at
  an app's root. `PremiumServices` adds the worker that starts the model, for apps on CombineRIBs.
- **The texts.** 20 generic texts in 22 languages, in `Premium.xcstrings`; each app gives four of
  its own.
- **The flow.** `PremiumFlowMachine` holds the cards' rules, and `PremiumFlowRunner` runs them on
  an app's own cards.
- **The flow RIB and the cards**, for apps on CombineRIBs and SpriteKit: the start, Premium, ended,
  offline and pending cards, the wait behind Play, and the seam for the app's parental gate. A
  skin gives the cards each app's look, and the area of the scene they stand in; `PlainPremiumSkin`
  draws a plain one.
- **The pilot.** In DEBUG builds, `-Pilot…` launch arguments set the store's answers or open a
  card at once, and `PremiumAccessibilityBridge` lists the cards' nodes for UI tests.
- **Test doubles**, in `PFGameMonetizationTesting`, and in `PFGameMonetizationCoreTesting` for an
  app that links the core alone.

It needs iOS 16, and is built and tested with Xcode 27.2. With that Xcode, a test target of an
Xcode project that links any of its products breaks a clean build: see README.md, "Linking the
test doubles".
