// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCoreTesting
import XCTest

final class PremiumPrompterTests: XCTestCase {

  private var calls: [String] = []

  func testACardOpensAndNoPromptGoesOn() {
    let prompter = PremiumPrompter(access: PremiumAccessStub(access: .ended))
    prompter.ask({ $0 == .ended ? .card(.ended) : nil }, actions: actions)
    XCTAssertEqual(calls, ["card ended"])

    prompter.ask({ _ in nil }, actions: actions)
    XCTAssertEqual(calls, ["card ended", "proceed"])
    XCTAssertFalse(prompter.isWaiting)
  }

  func testAWaitAsksAgainWithTheSettledAccess() {
    let access = PremiumAccessStub(access: .checking)
    let prompter = PremiumPrompter(access: access)
    var asked: [PremiumAccess] = []
    prompter.ask(
      {
        asked.append($0)
        return $0 == .checking ? .wait : .card(.start)
      }, actions: actions)
    XCTAssertTrue(prompter.isWaiting)
    XCTAssertEqual(calls, ["wait"])

    access.accessSubject.send(.notStarted)
    XCTAssertFalse(prompter.isWaiting)
    XCTAssertEqual(asked, [.checking, .notStarted])
    XCTAssertEqual(calls, ["wait", "hideWait", "card start"])
  }

  func testAskingDuringAWaitDoesNothing() {
    let prompter = PremiumPrompter(access: PremiumAccessStub(access: .checking))
    prompter.ask({ _ in .wait }, actions: actions)
    prompter.ask({ _ in .card(.start) }, actions: actions)
    XCTAssertEqual(calls, ["wait"])
  }

  func testACancelledWaitNeitherHidesNorOpensACard() {
    let access = PremiumAccessStub(access: .checking)
    let prompter = PremiumPrompter(access: access)
    prompter.ask({ $0 == .checking ? .wait : .card(.start) }, actions: actions)
    prompter.cancel()
    access.accessSubject.send(.notStarted)
    XCTAssertFalse(prompter.isWaiting)
    XCTAssertEqual(calls, ["wait"])
  }

  private var actions: PremiumPrompter.Actions {
    PremiumPrompter.Actions(
      showWait: { [unowned self] in calls.append("wait") },
      hideWait: { [unowned self] in calls.append("hideWait") },
      openCard: { [unowned self] in calls.append("card \($0)") },
      proceed: { [unowned self] in calls.append("proceed") })
  }
}
