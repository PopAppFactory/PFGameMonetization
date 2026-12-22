# Changelog

Every release, newest first: the version, the date, and what a consumer pinning the previous
version has to change.

## Unreleased

## 0.1.0, 2026-12-20

The first version. An app linking it has nothing earlier to change. It holds:

- **The access rule.** A player who first downloaded the app before its cut-off date is an
  earlier buyer and plays for free. Everyone else gets a 7-day free week, then needs a monthly
  subscription or a lifetime purchase.
- **The stores.** `AppStorePremiumStore` reads the download's record and the account's
  purchases through StoreKit 2. `KeychainPremiumStore` keeps the free week's end and the
  earlier-buyer answer on the device. `SimulatedPremiumStore` stands in for the App Store in
  DEBUG builds.
- **The model and the prompts.** `PremiumAccessModel` gives the access, one of eight states such
  as `.trial`, `.subscribed` or `.ended`. `PremiumPromptPolicy` says which card the menu and Play
  call for, and `PremiumPrompter` carries its answer out for a screen.
- **The services.** `PremiumServices` builds the stores, the model and the launch's policy once,
  at an app's root.
- **The texts.** 19 generic texts in 22 languages, in `Premium.xcstrings`; each app gives four of
  its own.
- **The flow and the cards**, for apps on CombineRIBs and SpriteKit: the start, Premium, ended,
  offline and pending cards, the wait behind Play, and the seam for the app's parental gate. A
  skin gives the cards each app's look; `PlainPremiumSkin` draws a plain one.
- **The pilot.** In DEBUG builds, `-Pilot…` launch arguments set the store's answers or open a
  card at once, and `PremiumAccessibilityBridge` lists the cards' nodes for UI tests.
- **Test doubles**, in `PFGameMonetizationTesting`.

It needs iOS 16, and is built and tested with Xcode 27.2. With that Xcode, a test target of an
Xcode project that links any of its products breaks a clean build: see README.md, "Linking the
test doubles".
