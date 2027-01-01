// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import PFGameMonetizationCoreTesting
import XCTest

final class PremiumFlowMachineTests: XCTestCase {

  private let privacy = URL(string: "https://example.com/privacy")!
  private let terms = URL(string: "https://example.com/terms")!
  private let prices = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true)

  // MARK: - Opening

  func testTheFlowOpensOnItsCard() {
    for (entry, kind) in [(PremiumFlowEntry.start, PremiumCard.Kind.start), (.ended, .ended), (.offline, .offline),
                          (.premium, .premium), (.pending, .pending)] {
      var machine = machine(entry)
      XCTAssertEqual(machine.handle(.started), [.showCard(card(kind))], "\(entry)")
    }
  }

  func testManageSubscriptionGoesThroughTheGateThenOpensTheSheetAndCloses() {
    var machine = machine(.manageSubscription)
    XCTAssertEqual(machine.handle(.started), [.attachGate])
    XCTAssertEqual(machine.handle(.gatePassed), [.detachGate, .manageSubscriptions, .close])
  }

  func testAFailedGateBeforeManageSubscriptionClosesTheFlow() {
    for event in [PremiumFlowEvent.gateFailed, .gateClosed] {
      var machine = machine(.manageSubscription)
      _ = machine.handle(.started)
      XCTAssertEqual(machine.handle(event), [.detachGate, .close], "\(event)")
    }
  }

  // MARK: - Closing

  func testClosingTheStartCardStartsNothingAndRecordsIt() {
    var machine = started(.start)
    XCTAssertEqual(machine.handle(.action(.close)), [.playButtonSound, .recordStartCardClosed, .close])
    XCTAssertEqual(machine.handle(.action(.choose(.monthly))), [], "a closed flow takes no touch")
  }

  func testClosingTheEndedCardBuysNothing() {
    var machine = started(.ended)
    XCTAssertEqual(machine.handle(.action(.close)), [.playButtonSound, .close])
  }

  func testEveryButtonAndLinkPlaysTheButtonSound() {
    let actions: [PremiumCardAction] = [.close, .choose(.monthly), .choose(.lifetime), .privacy, .terms, .restore]
    for action in actions {
      var machine = started(.start)
      XCTAssertEqual(machine.handle(.action(action)).first, .playButtonSound, "\(action)")
    }
  }

  // MARK: - The gate

  func testEachPlanGoesThroughTheGateThenIsBought() {
    for plan in PremiumPlan.allCases {
      var machine = started(.start)
      XCTAssertEqual(machine.handle(.action(.choose(plan))), [.playButtonSound, .hideCard, .attachGate], "\(plan)")
      XCTAssertEqual(
        machine.handle(.gatePassed),
        [.detachGate, .showCard(card(.start)), .setBusy(true), .purchase(plan)], "\(plan)")
    }
  }

  func testALifetimePurchaseThatDoesNotLandLeavesTheStartCardUp() {
    for outcome in [PurchaseOutcome.cancelled, .failed] {
      var machine = started(.start)
      _ = machine.handle(.action(.choose(.lifetime)))
      _ = machine.handle(.gatePassed)
      XCTAssertEqual(machine.handle(.purchaseEnded(outcome)), [.setBusy(false)], "\(outcome)")
    }
  }

  func testAPurchaseThatLandsClosesTheFlowAfterTheDelay() {
    var machine = started(.start)
    _ = machine.handle(.action(.choose(.monthly)))
    _ = machine.handle(.gatePassed)
    XCTAssertEqual(machine.handle(.purchaseEnded(.purchased)), [.closeAfterDelay])
    XCTAssertEqual(machine.handle(.action(.close)), [], "the card waits")
    XCTAssertEqual(machine.handle(.closeDelayEnded), [.recordStartCardClosed, .close])
  }

  func testAFailedOrClosedGateBringsBackTheCardAndBuysNothing() {
    for event in [PremiumFlowEvent.gateFailed, .gateClosed] {
      for entry in [PremiumFlowEntry.start, .ended] {
        var machine = started(entry)
        _ = machine.handle(.action(entry == .start ? .choose(.monthly) : .getPremium))
        let kind: PremiumCard.Kind = entry == .start ? .start : .ended
        XCTAssertEqual(machine.handle(event), [.detachGate, .showCard(card(kind))], "\(entry) \(event)")
        XCTAssertEqual(machine.handle(.gatePassed), [], "a gate that is down passes nothing")
      }
    }
  }

  func testTheStartCardsLinksGoThroughTheGateThenBringTheCardBack() {
    var machine = started(.start)
    for (action, url) in [(PremiumCardAction.privacy, privacy), (.terms, terms)] {
      XCTAssertEqual(machine.handle(.action(action)), [.playButtonSound, .hideCard, .attachGate])
      XCTAssertEqual(machine.handle(.gatePassed), [.detachGate, .openURL(url), .showCard(card(.start))])
    }
    XCTAssertEqual(machine.handle(.action(.restore)), [.playButtonSound, .hideCard, .attachGate])
    XCTAssertEqual(machine.handle(.gatePassed), [.detachGate, .showCard(card(.start)), .setBusy(true), .restore])
    XCTAssertEqual(machine.handle(.action(.close)), [], "busy while the restore runs")
    XCTAssertEqual(machine.handle(.restoreEnded), [.setBusy(false)])
  }

  func testGetPremiumGoesThroughTheGateToPremium() {
    var machine = started(.ended)
    XCTAssertEqual(machine.handle(.action(.getPremium)), [.playButtonSound, .hideCard, .attachGate])
    XCTAssertEqual(machine.handle(.gatePassed), [.detachGate, .showCard(card(.premium))])
  }

  func testOnPremiumThePlansAndLinksNeedNoGate() {
    var machine = started(.premium)
    XCTAssertEqual(machine.handle(.action(.privacy)), [.playButtonSound, .openURL(privacy)])
    XCTAssertEqual(machine.handle(.action(.terms)), [.playButtonSound, .openURL(terms)])
    XCTAssertEqual(machine.handle(.action(.restore)), [.playButtonSound, .setBusy(true), .restore])
    XCTAssertEqual(machine.handle(.restoreEnded), [.setBusy(false)])
    XCTAssertEqual(machine.handle(.action(.buy(.lifetime))), [.playButtonSound, .setBusy(true), .purchase(.lifetime)])
    XCTAssertEqual(machine.handle(.purchaseEnded(.failed)), [.setBusy(false)])
    XCTAssertEqual(machine.handle(.action(.buy(.monthly))), [.playButtonSound, .setBusy(true), .purchase(.monthly)])
  }

  // MARK: - Without a gate

  func testWithoutAGateThePlansAndLinksOfTheStartCardGoStraightOnAndTheCardStays() {
    var machine = started(.start, hasGate: false)
    XCTAssertEqual(machine.handle(.action(.privacy)), [.playButtonSound, .openURL(privacy)])
    XCTAssertEqual(machine.handle(.action(.terms)), [.playButtonSound, .openURL(terms)])
    XCTAssertEqual(machine.handle(.action(.restore)), [.playButtonSound, .setBusy(true), .restore])
    XCTAssertEqual(machine.handle(.restoreEnded), [.setBusy(false)])
    for plan in PremiumPlan.allCases {
      XCTAssertEqual(
        machine.handle(.action(.choose(plan))), [.playButtonSound, .setBusy(true), .purchase(plan)], "\(plan)")
      XCTAssertEqual(machine.handle(.purchaseEnded(.cancelled)), [.setBusy(false)], "\(plan)")
    }
    XCTAssertEqual(machine.handle(.action(.close)), [.playButtonSound, .recordStartCardClosed, .close])
  }

  func testWithoutAGateGetPremiumBringsThePremiumCard() {
    var machine = started(.ended, hasGate: false)
    XCTAssertEqual(machine.handle(.action(.getPremium)), [.playButtonSound, .showCard(card(.premium))])
  }

  func testWithoutAGateManageSubscriptionOpensTheSheetAndCloses() {
    var machine = machine(.manageSubscription, hasGate: false)
    XCTAssertEqual(machine.handle(.started), [.manageSubscriptions, .close])
  }

  // MARK: - Purchases

  func testACancelledOrFailedPurchaseLeavesTheCardAsItWas() {
    for outcome in [PurchaseOutcome.cancelled, .failed] {
      var machine = started(.premium)
      _ = machine.handle(.action(.buy(.monthly)))
      XCTAssertEqual(machine.handle(.purchaseEnded(outcome)), [.setBusy(false)], "\(outcome)")
      XCTAssertEqual(machine.handle(.action(.buy(.monthly))).last, .purchase(.monthly), "the card takes touches again")
    }
  }

  func testWhileAPurchaseIsUnderWayTheCardsControlsWait() {
    var machine = started(.premium)
    _ = machine.handle(.action(.buy(.monthly)))
    for action in [PremiumCardAction.buy(.lifetime), .close, .privacy, .restore] {
      XCTAssertEqual(machine.handle(.action(action)), [], "\(action)")
    }
  }

  func testAPendingPurchaseShowsThePendingCardWhoseOKCloses() {
    var machine = started(.premium)
    _ = machine.handle(.action(.buy(.monthly)))
    XCTAssertEqual(machine.handle(.purchaseEnded(.pending)), [.showCard(card(.pending))])
    XCTAssertEqual(machine.handle(.action(.ok)), [.playButtonSound, .close])
  }

  // MARK: - Access and prices

  func testTheMomentPlayOpensTheFlowClosesAfterTheDelay() {
    var machine = started(.start)
    XCTAssertEqual(machine.handle(.accessChanged(.notStarted)), [])
    XCTAssertEqual(machine.handle(.accessChanged(.lifetime)), [.closeAfterDelay])
    XCTAssertEqual(machine.handle(.accessChanged(.subscribed)), [], "once")
    XCTAssertEqual(machine.handle(.closeDelayEnded), [.recordStartCardClosed, .close])
  }

  func testPlayOpeningWhileTheGateIsUpTakesTheGateDown() {
    var machine = started(.start)
    _ = machine.handle(.action(.choose(.monthly)))
    _ = machine.handle(.accessChanged(.subscribed))
    XCTAssertEqual(machine.handle(.closeDelayEnded), [.detachGate, .recordStartCardClosed, .close])
  }

  func testTheOfflineCardsOKRevalidatesAndCloses() {
    var machine = started(.offline)
    XCTAssertEqual(machine.handle(.action(.ok)), [.playButtonSound, .revalidate, .close])
  }

  func testNewPricesUpdateTheCardThatIsUp() {
    var machine = PremiumFlowMachine(entry: .start, texts: texts, links: links, prices: nil)
    XCTAssertEqual(
      machine.handle(.started),
      [.showCard(PremiumCard.make(.start, texts: texts, prices: nil, links: links))])
    XCTAssertEqual(machine.handle(.pricesChanged(prices)), [.updateCard(card(.start))])

    var pending = started(.pending)
    XCTAssertEqual(pending.handle(.pricesChanged(prices)), [])
  }

  // MARK: - The cards

  func testTheStartCardShowsBothPlansWithTheirTermsAndTheLinks() {
    let card = card(.start)
    XCTAssertTrue(card.showsArt)
    XCTAssertEqual(card.title, "startTitle")
    XCTAssertEqual(card.text, "startText")
    XCTAssertEqual(card.arrangement, .row)
    XCTAssertEqual(card.buttons, [
      PremiumCard.Button(action: .choose(.monthly), title: "$1.99 / month", terms: "7 days free, then renews monthly"),
      PremiumCard.Button(action: .choose(.lifetime), title: "$12.99 lifetime", terms: "Pay once, keep it forever"),
    ])
    XCTAssertEqual(card.links.map(\.action), [.privacy, .terms, .restore])
    XCTAssertTrue(card.closable)
  }

  func testTheMonthlyLineAndTheTitleFollowTheOffer() {
    func line(_ open: Bool?) -> String? {
      let prices = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: open)
      return PremiumCard.make(.start, texts: texts, prices: prices, links: links).buttons[0].terms
    }
    XCTAssertEqual(line(true), "7 days free, then renews monthly")
    XCTAssertEqual(line(nil), "7 days free, then renews monthly", "not yet read")
    XCTAssertEqual(line(false), "Renews monthly")
    let noOffer = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: false)
    let card = PremiumCard.make(.start, texts: texts, prices: noOffer, links: links)
    XCTAssertEqual(card.buttons[1].terms, "Pay once, keep it forever")
    XCTAssertEqual(card.title, "premiumTitle", "the start title offers a free week")
    XCTAssertEqual(card.text, "premiumText")
    XCTAssertEqual(card.kind, .start)
  }

  /// The Premium card comes once a subscription has ended, when the free week is gone.
  func testThePremiumCardWordsItsPlansAsTheAppSays() {
    XCTAssertEqual(card(.premium).buttons, [
      PremiumCard.Button(action: .buy(.monthly), title: "$1.99/month (subscription)"),
      PremiumCard.Button(action: .buy(.lifetime), title: "$12.99 (lifetime access)"),
    ])
    let provider = PremiumTextProviderStub(language: "en")
    provider.premiumHasTerms = true
    let card = PremiumCard.make(.premium, texts: PremiumTexts(provider: provider), prices: prices, links: links)
    XCTAssertEqual(card.buttons, [
      PremiumCard.Button(action: .buy(.monthly), title: "$1.99 / month", terms: "Renews monthly"),
      PremiumCard.Button(action: .buy(.lifetime), title: "$12.99 lifetime", terms: "Pay once, keep it forever"),
    ])
  }

  func testAPriceTheStoreHasNotGivenShowsAsAnEllipsis() {
    let card = PremiumCard.make(.ended, texts: texts, prices: nil, links: links)
    XCTAssertEqual(card.buttons.map(\.title), ["Get Premium from …/month"])
  }

  func testALinkWithoutItsURLIsNotOnTheCard() {
    let card = PremiumCard.make(.premium, texts: texts, prices: prices, links: PremiumLinks(privacy: nil, terms: terms))
    XCTAssertEqual(card.links.map(\.action), [.terms, .restore])
    XCTAssertEqual(card.arrangement, .column)
  }

  func testThePendingAndOfflineCardsHaveOneOKAndNoArt() {
    for kind in [PremiumCard.Kind.pending, .offline] {
      let card = card(kind)
      XCTAssertFalse(card.showsArt)
      XCTAssertEqual(card.buttons.map(\.action), [.ok])
      XCTAssertEqual(card.arrangement, .single)
      XCTAssertEqual(card.links, [])
    }
    XCTAssertEqual(card(.offline).title, "Cannot validate the purchase while offline")
  }

  // MARK: - Helpers

  private var links: PremiumLinks { PremiumLinks(privacy: privacy, terms: terms) }
  private let texts = PremiumTexts(provider: PremiumTextProviderStub(language: "en"))

  private func card(_ kind: PremiumCard.Kind) -> PremiumCard {
    PremiumCard.make(kind, texts: texts, prices: prices, links: links)
  }

  private func machine(_ entry: PremiumFlowEntry, hasGate: Bool = true) -> PremiumFlowMachine {
    PremiumFlowMachine(entry: entry, texts: texts, links: links, prices: prices, hasGate: hasGate)
  }

  private func started(_ entry: PremiumFlowEntry, hasGate: Bool = true) -> PremiumFlowMachine {
    var machine = machine(entry, hasGate: hasGate)
    _ = machine.handle(.started)
    return machine
  }
}
