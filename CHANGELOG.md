# Changelog

Every release, newest first: the version, the date, and what a consumer pinning the previous
version has to change.

## 0.2.5, not tagged yet

An app moving from 0.2.4 has nothing to change. Its cards look the same on an iPad and on an iPhone
held sideways, but for a line of terms that takes two lines: its lines now come out near one length.
There a finger also finds a link of the card from the dot before it to the dot after it.

- **Cards on a phone held upright.** 0.2.4 set the start card's two prices side by side on a card 368
  points wide. On such a card the plans now stand one under the other, the art and the type are larger,
  a title under art is as wide as the paragraph, and the three links share one line, in columns with room
  for their longest words. `PremiumCardLayout.isNarrow` says so to a skin.
- **Letter spacing, capitals and underlines.** A skin gives each kind of text a `PremiumTextStyle`, from
  `style(for:)`. VoiceOver reads a text in capitals as it is written.
- **Art never runs under the close icon.** Where it would, the card asks the skin for it again, lower.
- **A gate for an app without one**, `PremiumSwipeGateBuilder`: a card in the skin's look that asks for a
  swipe with two fingers in a random direction, and closes after 5 seconds without a finger on it.
  VoiceOver asks for three fingers, and offers the four directions as actions. The app gives its words in
  `PremiumSwipeGateTextProviding`, and the picture over its title.
- **`E2E-swipe-gate/`** holds the gate's part of the end-to-end tests, for an app on that gate.
- **No gate, for an app that is not for children.** It gives `PremiumNoGate()` as
  `premiumGateBuilder`. The card then stays up, and a price opens the App Store's sheet over it, a link
  its page, and Get Premium the Premium card. An app with its own cards builds its `PremiumFlowMachine`
  with `hasGate: false`. `E2E-no-gate/` holds the tests that differ.
- **Art for each card.** `PremiumSkin.art(for:height:)` gives one card a picture of its own, also the
  offline and the pending card, which had none. Its default is what 0.2.4 drew.
- **A title as wide as the card.** With `PremiumCardLayout.isTitleUnderArtWide`, a title under art takes
  the paragraph's width on every screen, as it does on a phone held upright.
- **Three links on one line of a phone held upright.** With `PremiumCardLayout.linksStayOnOneLine` their
  type shrinks, down to 11 points, until the line is no wider than the buttons, with a dot between two.
- **Cards of one height**, for an app whose own popups are all of one size: `PremiumCardLayout.height`. The
  title stands at the top of each card, the links at its bottom, and the free room is above and below the
  buttons. On a card without links everything stands in the middle. `paddingUnderLinks` and
  `textToButtonWithoutLinks` set two gaps that such popups have otherwise, and `isSingleButtonWide` makes a
  card's only button as wide as `buttonsWidth`.
- **A title in the skin's own lines.** `PremiumSkin.titleLines(of:layout:)` gives each line its font, colour,
  letter spacing and height, such as the app's name over a smaller line. A line too long for the card gets
  smaller and stays whole. Its default is none, which leaves the title to the card.
- **Terms on the Premium card.** An app that returns true from `PremiumTextProviding.premiumHasTerms` gets
  the start card's buttons there, "$1.99 / month" and "$12.99 lifetime", with their terms under them.
- **The end-to-end tests take more of the cards' words as values**, for an app that words them itself. Their
  defaults are the words the tests had.
- **`slowAnswer`**, a value of the end-to-end tests: after how many seconds the slow store of `store-slow`
  answers. An app whose start takes long gives its own.

## 0.2.4, 2026-12-31

An app moving from 0.2.3 has nothing to change. A unit test that passes the gate and then expects the
purchase has to move its clock on by `PremiumFlowRunner.cardArrival` first.

- **The App Store's sheet comes once the card stands.** Past the gate, 0.2.3 asked for the purchase
  while the card was on its way back up. The sheet makes the app inactive, so the card could stop
  halfway and stay there behind the sheet. A purchase and a restore now wait 0.6 s after a card comes
  up, `PremiumFlowRunner.cardArrival`. An app with its own cards gets the same.
- **An Ask to Buy request for the monthly plan waits in Xcode's test store too.** That store, on iOS
  27.2 and 27.3, lists the request as bought once the app comes back to the front. 0.2.3 believed it:
  the pending card closed by itself, and the app opened before the parent had answered. The App Store
  lists nothing before the approval, so this changes Debug builds alone. For lifetime the test store
  gives nothing to tell a request by, and the app still opens too early there.
- **`E2E/`** has a 21st test, `ask-to-buy-in-the-sheet`, for the iPad. `ask-to-buy` now leaves the app
  and comes back while the request waits.

## 0.2.3, 2026-12-29

An app moving from 0.2.2 has nothing to change when its `PREMIUM_LEGACY_DATE` is written as
`2017-09-01T00:00:00Z` or as `2017-09-01`.

- **`PREMIUM_LEGACY_DATE` in any other form is refused.** `PremiumConfiguration` reports it as
  `.unreadableCutOffDate` and logs it, and nobody counts as an earlier buyer until it is corrected.
  0.2.2 read `01-09-17` as a day in the year 1 without a word, so every earlier buyer would have been
  asked to pay again. It also left out a time it could not read, ignored text after a date, and made
  2 March of 30 February.

## 0.2.2, 2026-12-28

An app moving from 0.2.1 has nothing to change.

- **A line of a Japanese, Korean or Chinese text ends between words.** In 0.2.1 it could end inside
  one, or between a number and what it counts: a card's title came out as 創造 / 力 or as 7 / 日間.

## 0.2.1, 2026-12-28

An app moving from 0.2.0 has nothing to change. The sources are those of 0.2.0.

- **`E2E/`** holds 20 end-to-end tests of the purchase. An app takes them in with a settings file and
  a few steps of its own. README.md, "End-to-end tests", says which.

## 0.2.0, 2026-12-26

An app moving from 0.1.0 has code to change: the end of this entry lists what.

Lifetime is paid at once. The package no longer has a free week of its own: the free week is the
monthly subscription's introductory offer, and the App Store runs it.

- **The start card.** Lifetime goes through the parents' gate to the App Store's purchase, as
  monthly does. Its line reads "Pay once, keep it forever", in 22 languages. For an account that
  has had the free week, the card takes the app's `premiumTitle` and `premiumText`, since
  `startTitle` offers the week.
- **`-PilotLapseAfter <seconds>`** lapses the simulated subscription that long after it starts. It
  replaces `-PilotWeek`, and simulates the store by itself.
- **`-PilotPremium ended`** is a lapsed subscription.

VoiceOver reads the cards. In 0.1.0 it read the prices, and neither the title, nor the paragraph, nor
the terms.

- **A card** reads as its title, its paragraph, each button with its terms, its links and its close
  icon, in that order. The title is a heading, and the terms are their button's value.
- **Only what is on top is found**: the card, the gate over it, or the wait.
- **VoiceOver goes to a card** once it is up, also when one follows another, and back to the screen
  once it has gone. Its escape gesture closes the card.
- **The wait** says what iOS says for its own activity indicator, "In progress", once its indicator
  shows.
- **UI tests find the same elements in every build**, with no launch argument. README.md, "What
  VoiceOver and a UI test find", lists the identifiers. They are in `PFGameMonetizationCore`, for an
  app that draws its own cards.
- **`PremiumPopoverHost.readingOrder`** sets the order on an app's own popup, and
  `slideOutUnderTheNext(completion:)` slides out a card that another replaces.
- **A touch on a button's terms** presses the button.

Two launch arguments of a DEBUG build serve end-to-end tests:

- **`-PilotGate pass|fail`** answers each parents' gate the flow raises, a second after it comes up.
  An app reads `PremiumPilot.gateAnswer` for a gate of its own.
- **`-PilotShowAccess`** names the access in a corner of the screen. A test reads it as the value of
  `premium.access`, also under a card, the gate or the wait.

An app moving from 0.1.0 changes:

- It needs modaal-foundation-spritekit 0.1.4 or later, whose `SceneNavigator` lists a scene's elements
  without holding the scene. Take out a line that made the whole SpriteKit view one accessibility
  element: with it every control stays hidden.
- `PremiumAccessibilityBridge`, `exposesNodesToUITests` and `-PilotUITest` are gone. A UI test that
  found a card by its node's name, or a line of terms by `….terms`, finds the title by
  `premium.card.start` and so on, and the terms as their button's value. The elements under a card are
  no longer found while the card is up.
- A line of the app's own that made the flow or the wait `accessibilityViewIsModal`, or that posted
  `.screenChanged` as the flow came and went, can go.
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
