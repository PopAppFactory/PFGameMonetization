// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import PFGameMonetizationCoreTesting
import XCTest

final class PremiumTextsTests: XCTestCase {

  private let price = "$1.99"

  func testEveryTextIsInEveryCatalogueLanguageWithItsPrice() {
    let english = texts("en")
    for language in PremiumTexts.catalogueLanguages {
      let texts = texts(language)
      XCTAssertEqual(texts.catalogueLanguage(for: language), language)
      for text in PremiumText.all(price: price) {
        let value = texts.text(text)
        XCTAssertFalse(value.isEmpty, "\(language) \(text.key)")
        XCTAssertNotEqual(value, text.key, "\(language) \(text.key) is missing")
        XCTAssertFalse(value.contains("%"), "\(language) \(text.key) left a format: \(value)")
        let prices = value.components(separatedBy: price).count - 1
        let englishPrices = english.text(text).components(separatedBy: price).count - 1
        XCTAssertEqual(prices, englishPrices, "\(language) \(text.key): \(value)")
      }
    }
  }

  func testTheStartCardsPriceAndBothLinesAreInEveryLanguage() {
    for language in PremiumTexts.catalogueLanguages {
      let texts = texts(language)
      XCTAssertTrue(texts.text(.startMonthly(price: price)).contains(price), language)
      XCTAssertFalse(texts.text(.startMonthlyTerms).isEmpty, language)
      XCTAssertFalse(texts.text(.startMonthlyTermsNoOffer).isEmpty, language)
      XCTAssertNotEqual(texts.text(.startMonthlyTerms), texts.text(.startMonthlyTermsNoOffer), language)
    }
  }

  func testTheEnglishIsTheCatalogues() {
    let texts = texts("en")
    XCTAssertEqual(texts.text(.startMonthly(price: price)), "$1.99 / month")
    XCTAssertEqual(texts.text(.startMonthlyTerms), "7 days free, then renews monthly")
    XCTAssertEqual(texts.text(.startMonthlyTermsNoOffer), "Renews monthly")
    XCTAssertEqual(texts.text(.endedButton(price: price)), "Get Premium from $1.99/month")
    XCTAssertEqual(texts.text(.offlineTitle), "Cannot validate the purchase while offline")
    XCTAssertEqual(texts.text(.offlineText), "Connect to the internet, then try again.")
    XCTAssertEqual(texts.text(.manageSubscription), "Manage subscription")
  }

  func testALanguageOtherThanTheSimulatorsIsRead() {
    XCTAssertEqual(texts("uk").text(.restore), "Відновити покупки")
    XCTAssertEqual(texts("de").text(.premiumMonthly(price: "1,99 €")), "1,99 €/Monat (Abo)")
  }

  func testARegionalLanguageFindsItsBaseLanguage() {
    let texts = texts("pt-BR")
    XCTAssertEqual(texts.catalogueLanguage(for: "pt-BR"), "pt")
    XCTAssertEqual(texts.text(.privacy), "Política de Privacidade")
    XCTAssertEqual(self.texts("zh-Hans-CN").text(.restore), "恢复购买")
    XCTAssertEqual(self.texts("pt_PT").text(.restore), "Restaurar compras")
  }

  func testALanguageTheCatalogueLacksFindsEnglish() {
    let texts = texts("el")
    XCTAssertEqual(texts.catalogueLanguage(for: "el"), "en")
    XCTAssertEqual(texts.text(.restore), "Restore purchases")
  }

  func testAnOverrideWinsAndAnEmptyOneIsIgnored() {
    let provider = PremiumTextProviderStub(language: "de")
    provider.overrides[.restore] = "Käufe zurückholen"
    provider.overrides[.privacy] = ""
    let texts = PremiumTexts(provider: provider)
    XCTAssertEqual(texts.text(.restore), "Käufe zurückholen")
    XCTAssertEqual(texts.text(.privacy), "Datenschutzrichtlinie")
  }

  func testTheAppsFourTextsComeFromTheProvider() {
    let texts = texts("de")
    for text in PremiumAppText.allCases {
      XCTAssertEqual(texts.text(text), text.rawValue)
    }
  }

  func testArabicIsRightToLeft() {
    XCTAssertTrue(texts("ar").isRightToLeft)
    XCTAssertFalse(texts("en").isRightToLeft)
    XCTAssertFalse(texts("zh-Hans").isRightToLeft)
  }

  func testTheDefaultLanguageIsTheMainBundlesChoice() {
    final class Plain: PremiumTextProviding {
      func text(_ text: PremiumAppText) -> String { "" }
    }
    let provider = Plain()
    XCTAssertEqual(provider.language, Bundle.main.preferredLocalizations.first ?? "en")
    XCTAssertNil(provider.override(.ok))
  }

  private func texts(_ language: String) -> PremiumTexts {
    PremiumTexts(provider: PremiumTextProviderStub(language: language))
  }
}
