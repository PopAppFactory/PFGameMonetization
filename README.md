# PFGameMonetization

A Swift package with the monetization engine PopAppFactory's games share. It sells a monthly
subscription, whose first 7 days are free, and a lifetime purchase, through StoreKit 2. It holds
the rule that decides whether a game can be played, and the cards that offer the purchase, with a
layer for apps built on CombineRIBs and SpriteKit.

**Status, 2026-12-31:** version 0.2.4. [CHANGELOG.md](CHANGELOG.md) says what each version changes, and
what an app changes to take it.

Public so that apps and their CI resolve it without credentials. The code is proprietary: see
[LICENSE](LICENSE).

## Build and test

With Xcode 27.2 and its iOS 27.2 simulator, from the repository root:

```bash
bash scripts/check-agent-rules.sh   # CLAUDE.md is byte-identical to AGENTS.md
bash scripts/check-headers.sh       # every Swift file starts with the FabFun header
xcodebuild test -scheme PFGameMonetization-Package \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation
```

The playground app needs [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.45.4 to write its
project. Its tests take about 5 minutes, most of it the UI tests:

```bash
bash Playground/scripts/generate-project.sh   # set XCODEGEN when xcodegen is not on the PATH
xcodebuild test -project Playground/Playground.xcodeproj -scheme Playground \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation
```

## Using it from an app

Add it to the app's `Package.swift`:

```swift
.package(
  url: "https://github.com/PopAppFactory/PFGameMonetization.git",
  .upToNextMinor(from: "0.2.4")),
```

A version is a tag `MAJOR.MINOR.PATCH` with no `v`, as the foundation packages tag theirs. While
on 0.x, a minor version may change the API, so `.upToNextMinor` takes patch versions only. No
credential is needed.

The `Package.resolved` at this repository's root pins its own CI. SwiftPM reads only the root
package's lockfile, so each app pins this package's dependencies in its own.

The package has four products:

- `PFGameMonetizationSpriteKitRIBs`, for an app on CombineRIBs and SpriteKit: the access worker,
  the flow RIB, the cards and the gate's seam. It brings `PFGameMonetizationCore` with it.
- `PFGameMonetizationCore` alone: the access rule, the stores, the model, the prompt policy, the
  flow and the texts, for an app with its own UI.
- `PFGameMonetizationTesting`: fakes and stubs for the app's tests, built in DEBUG only.
- `PFGameMonetizationCoreTesting`: the same without the gate's stub, for an app that links the core
  alone.

### Wiring it in

The playground in `Playground/` is a complete app that does each step below.
`Playground/Sources/Root/RootComponent.swift` builds everything once, at the root.

1. **Info.plist.** Set `IN_APP_PURCHASE_PRODUCT_ID_SUBSCRIPTION_MONTHLY`,
   `IN_APP_PURCHASE_PRODUCT_ID_LIFETIME`, `PREMIUM_LEGACY_DATE` (the moment the app went free,
   as `2017-09-01T00:00:00Z`, or as `2017-09-01` for that day's midnight in UTC), `PRIVACY_LINK`
   and `TERMS_LINK`. `PremiumConfiguration()` reads them, and logs each one it cannot use. While
   `PREMIUM_LEGACY_DATE` is empty, or holds a date in any other form, nobody counts as an earlier
   buyer, and an update that sets it finds them. An app whose older version sold
   one-time purchases also sets `PREMIUM_EARLIER_PRODUCT_IDS`, an array of their product IDs:
   whoever owns one has lifetime access.
2. **The services.** Build one `PremiumServices` at the root, with a publisher that sends each time
   the app returns to the front. It builds the store, what the device keeps, the access model and
   this launch's prompt policy. Start its `worker` with the root's interactor, after the worker
   that sends the publisher. The app's screens read `access`.
3. **The prompts.** Give each screen that asks a `PremiumPrompter`. Ask it 1 s after the menu
   appears, and on Play: it carries out the policy's answer. For a wait, cover the scene with
   `PremiumWaitNode.show`. For a card, `PremiumFlowBuilder` builds the flow, and the menu's router
   attaches it on the menu's popup layer.
4. **The app's parts.** The flow's dependency asks for the app's four texts
   (`PremiumTextProviding`), its parental gate (`PremiumGateBuildable`), and its look
   (`PremiumSkin`; `PlaygroundSkin` subclasses `PlainPremiumSkin`). The package words the other
   20 texts in 22 languages. A children's app without a gate takes `PremiumSwipeGateBuilder`: a card
   in the same look that asks for a swipe with two fingers. The app words it in
   `PremiumSwipeGateTextProviding`, and can draw the swipe over its title. An app that is not for
   children can give `PremiumNoGate()`: a price then opens the App Store's sheet at once. Apple asks
   each app in the Kids category for a gate before purchases and before links out of the app. Four
   parts of a skin are easy to miss:
   - **A frame of the app's own.** The cards and the wait stand in the middle of the safe area.
     Override `cardArea(on:)` when the app draws a frame inside it.
   - **A font that lacks a script.** iOS sets the missing letters in another font. Where that font
     has more leading, as Hiragino has for Japanese, the card kit takes the system font for them,
     so a title of two lines stays off the text under it. To choose the font yourself, return it
     from `font(for:size:)` for that language, or name it in the font's cascade list.
   - **A phone held upright.** Its cards are narrow: the plans stand one under the other, and the art
     and the type are larger than on the same phone held sideways. A skin that sets sizes of its own
     in `layout(for:)` looks at `isNarrow`, and multiplies the sizes it is given rather than name new
     ones.
   - **Popups of one size.** Where the app's own popups are all of one size, set `height` beside
     `cardWidth` in `layout(for:)`. Every card is then that large, and its type shrinks until all of it
     has room. `isNarrow` stands the plans one under the other there too. `titleLines(of:layout:)` letters
     a title in the app's own lines, such as its name over a smaller line.

   While a card is up, the app holds what moves under it. SpriteKit starts every node of a scene
   again when the scene goes on, after the App Store's sheet has closed or the app has come back to
   the front: each node's `isPaused` is `false` then. So hold the nodes again in the scene's
   `update(_:)` for as long as the card is up.
5. **The pilot.** In a DEBUG build, `PremiumServices` reads launch arguments such as
   `-PilotPremium ended` or `-PilotOwns subscribed`, and stands `SimulatedPremiumStore` in for the
   App Store. `-PilotPopup premium` asks the menu to open that card at once: the menu opens
   `pilotPrompt`. Two more serve an end-to-end test, and leave the App Store or a StoreKit test
   session in place:
   - `-PilotGate pass` or `-PilotGate fail` answers each parents' gate the flow raises, a second
     after it comes up. An app with a gate of its own, such as one in front of its settings, reads
     `PremiumPilot().gateAnswer` and answers it the same way.
     A test then waits for what follows, the purchase or the card that comes back, and not for the
     gate: on a slow simulator the gate has answered before the test looks.
   - `-PilotShowAccess` names the access in a corner of the screen: see `premium.access` in the table
     below.

   `PremiumPilot`'s doc comment lists every argument.
6. **VoiceOver and UI tests.** Present the scenes with `SceneNavigator`, or in an
   `AccessibleSKView` of your own, from modaal-foundation-spritekit 0.1.4 or later. VoiceOver then
   reads the cards and the wait, and a UI test finds the same elements in every build, with no launch
   argument: see "What VoiceOver and a UI test find". The app does this for its parents' gate:
   - Lay it out. The flow adds the gate's node to the scene and no more: a gate that waits for the
     scene's next layout asks for one as it is built, or nobody sees it.
   - Give each key an `accessibilityLabel`, in the app's language, and an identifier.
   - On `PremiumPopoverHost`, return the gate's texts and keys from `readingOrder`. On another node,
     post `.screenChanged` when the gate is up and when it has gone.
   - VoiceOver keeps two-finger swipes for itself. A gate that asks for a swipe takes VoiceOver's
     three-finger swipe in `accessibilityScroll(_:)`, says so in its label, and offers the same
     answers as `accessibilityCustomActions`, for Switch Control and Voice Control. iOS reports the
     direction the content scrolls: `.down` is three fingers moving up, and
     `PremiumSwipeDirection(scroll:)` says so. The package's swipe gate does all of this.
   - A gate that closes by itself stays up while VoiceOver or Switch Control is on.

### What VoiceOver and a UI test find

On a card VoiceOver reads the title, the paragraph, each button with its terms, the links and the
close icon, in that order in every language. It finds only the card, the gate or the wait that is on
top, and nothing under it. It goes to a card's title once the card is up, and back to the screen once
the card has gone. Its escape gesture closes a card that has a close icon.

| identifier | element |
| --- | --- |
| `premium.card.start`, `premium.card.ended`, `premium.card.premium`, `premium.card.pending`, `premium.card.offline` | the title of the card that is up |
| `premium.text` | its paragraph |
| `premium.button.monthly`, `premium.button.lifetime` | the start card's prices; the value is the terms under them |
| `premium.button.getPremium` | the ended card's button |
| `premium.button.buyMonthly`, `premium.button.buyLifetime` | the Premium card's prices |
| `premium.button.ok` | the pending and offline cards' button |
| `premium.link.privacy`, `premium.link.terms`, `premium.link.restore` | the links |
| `premium.button.close` | the close icon |
| `premium.wait` | the wait; it says what iOS says for its own activity indicator, "In progress" |
| `premium.access` | with `-PilotShowAccess`, a label in the corner whose value is the access: `checking`, `offline`, `unverified`, `notStarted`, `subscribed`, `lifetime` or `ended`. A test finds it under a card, the gate and the wait too |

`Playground/UITests/PlaygroundUITests.swift` shows the queries. While a purchase runs, the card's
buttons and links are disabled, and no element stands for them.

### End-to-end tests

`E2E/` holds 21 tests of the purchase that every app on this package can run. They cover the first
start, both plans, the App Store's own sheet, refunds and Ask to Buy. They also cover a purchase that
does not go through, the parents' gate, the links and VoiceOver.

The tests drive a Debug build in a simulator, with a StoreKit test session and the pilot's launch
arguments. The app links nothing for them. Each test is a JSON file in the format `e2e/1.0`. The
command [`e2e`](https://github.com/modaal-agent/modaal-e2e) runs them.

An app takes them in with the `settings.json` of its own folder of tests:

```json
{
  "schema": "e2e/1.0",
  "include": [{ "package": "PFGameMonetization", "folder": "E2E" }],
  "values": {
    "name": "My Game",
    "monthly": "com.example.mygame.monthly",
    "monthlyPrice": "$1.99",
    "lifetime": "com.example.mygame.lifetime",
    "lifetimePrice": "$12.99",
    "startText": "Enjoy all six games.",
    "premiumTitle": "My Game Premium: six games & endless play",
    "premiumText": "Unlock all six games.",
    "menuSays": "Settings Button"
  },
  "defaults": { "store": { "config": "../MyGame.storekit" } }
}
```

The app gives these values:

| value | what |
| --- | --- |
| `name` | the app's name in the start card's title and in the product's name, "My Game Premium monthly" |
| `monthly`, `lifetime` | the product IDs |
| `monthlyPrice`, `lifetimePrice` | their prices in the `.storekit` file |
| `startText`, `premiumTitle`, `premiumText` | the app's own English texts on the cards |
| `menuSays` | what VoiceOver says once a card has closed and the menu is back; `""` for a menu without elements |
| `offlineText`, `manage`, `link` | where they differ from `E2E/settings.json`: the offline card's text, the identifier of Manage subscription, and what VoiceOver says after a link's name |
| `slowAnswer` | for an app whose first card comes late, after a film say: how many seconds after its start the slow store of `store-slow` answers. They are 12. The wait has to be up by then, and ends by itself after 10 s |
| `startTitleBegins`, `startTitleEnds` | where the start card's title differs: what it says before and after `name` |
| `renewsMonthly`, `premiumMonthlyEnds`, `premiumLifetimeEnds` | where the app words them itself: the monthly plan's terms without a free week, and what follows the price on the Premium card's two buttons |

The app also gives the steps that depend on its screens, a file each in `shared/`:

| steps | what they do |
| --- | --- |
| `menu` | wait until the menu takes touches |
| `open-round`, `close-round` | go from the menu to a screen with a locked touch, and back |
| `touch` | make the locked touch, the one that raises a card without Premium |
| `hold` | hold a finger on that screen for 25 s, or carry a piece for that long |
| `find-manage` | go from the menu to where Manage subscription is |
| `no-manage` | see that Manage subscription is missing there, and go back to the menu |

A file in the app's folder replaces the file of `E2E/` with the same name. An app writes its own
`play` when its unlocked touch does more than the locked one. An app whose gate asks for no year of
birth writes its own `gate-fail`, `gate` and `voiceover-purchase`. For the package's swipe gate they
are in `E2E-swipe-gate/`, and for an app without a gate in `E2E-no-gate/`. The app includes that
folder after `E2E`:

```json
"include": [
  { "package": "PFGameMonetization", "folder": "E2E" },
  { "package": "PFGameMonetization", "folder": "E2E-swipe-gate" }
]
```

### An app with its own UI

An app without CombineRIBs and SpriteKit links `PFGameMonetizationCore` alone. Steps 1, 3 and 5
stay as above. Instead of the rest:

- Build one `PremiumRuntime` at the root, and call `model.start()` when the app starts.
- For each card a `PremiumPrompter` opens, build a `PremiumFlowMachine` on its entry and a
  `PremiumFlowRunner` on the machine. Set the runner's `output`, which shows the app's own cards
  and its parents' gate, and call `start()`. Send the runner each card's actions and the gate's
  answer, and drop it on `flowDidClose()`.
- Let VoiceOver read the cards as the table above says, and give each element the same identifier:
  `card.kind.identifier` for the title, `PremiumIdentifier.text`, `action.identifier` for a button or
  a link, with a button's terms as its value, and `PremiumIdentifier.wait`.

### Linking the test doubles

Where the tests live decides how they link `PFGameMonetizationTesting`:

- **A test target in a Swift package** links it like any other product:
  `.product(name: "PFGameMonetizationTesting", package: "PFGameMonetization")`.
- **A test target in an Xcode project must link no product of this package.** With Xcode 27.2,
  Xcode then builds the package as frameworks and skips the strings plugin. A clean build fails,
  with "Build input file cannot be found" for `Premium.swift`. Link the doubles into the app, as
  `Playground/project.yml` does, and let the tests reach them through their host app.

## Layout

| path | what |
| --- | --- |
| `AGENTS.md` | the rules an agent working in this repository follows |
| `CLAUDE.md` | a byte-identical copy of `AGENTS.md`, the file Claude Code reads |
| `LICENSE` | the terms: proprietary, all rights reserved |
| `CHANGELOG.md` | what each tagged version changes |
| `Package.swift`, `Package.resolved` | the package's four products, and the versions its own CI resolves |
| `Sources/PFGameMonetizationCore` | the core: the access rule, the stores, the model, the flow's rules and the texts |
| `Sources/PFGameMonetizationSpriteKitRIBs` | the layer for apps on CombineRIBs and SpriteKit |
| `Sources/PFGameMonetizationCoreTesting` | the core's test doubles |
| `Sources/PFGameMonetizationTesting` | the same, with the parents' gate's stub |
| `Tests/` | the package's tests |
| `E2E/` | end-to-end tests of the purchase that every app on the package takes in; `shared/` holds their steps |
| `E2E-swipe-gate/` | the same for the package's swipe gate, in place of the tests of a gate that asks for a year of birth |
| `E2E-no-gate/` | the same for an app without a gate |
| `Playground/` | an app on the package, with its unit and UI tests; `project.yml` is its XcodeGen spec |
| `Playground/scripts/generate-project.sh` | writes `Playground.xcodeproj` and pins it to the root `Package.resolved` |
| `Playground/scripts/draw-textures.swift` | draws the playground's plain textures into `Resources/Assets.xcassets` |
| `scripts/check-agent-rules.sh` | compares `CLAUDE.md` with `AGENTS.md` |
| `scripts/check-headers.sh` | checks that every Swift file starts with the FabFun header |
| `.github/workflows/agent-rules.yml` | runs `check-agent-rules.sh` on GitHub's `ubuntu-latest` |
| `.github/workflows/ci.yml` | the header check, the package's tests and the playground's tests on GitHub's `xcode-27` runner |
| `CONTRIBUTING.md` | how a change is made and checked, what CI runs, the GitHub settings and rulesets, and why the repository is public |
| `SECURITY.md` | how to report a vulnerability, what counts as one, and who can run code on CI |

## Contributing

The repository takes no issues and no pull requests from outside PopAppFactory.
[CONTRIBUTING.md](CONTRIBUTING.md) covers how a change is made and checked, and why the repository
is public. Vulnerabilities go through [SECURITY.md](SECURITY.md).

## License

Proprietary. Copyright (c) 2026 FabFun KVK 92807224, all rights reserved, apart from the right
[GitHub's Terms of Service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service)
(§D.5) give GitHub users to view and fork a public repository. See [LICENSE](LICENSE).
