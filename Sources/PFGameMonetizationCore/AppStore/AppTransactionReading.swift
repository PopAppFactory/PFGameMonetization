// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import StoreKit

/// The App Store environment a verified record of the first download comes from.
public enum AppStoreEnvironment: Equatable, Sendable {
  case production
  /// The sandbox, TestFlight included.
  case sandbox
  /// StoreKit testing in Xcode.
  case xcode
}

/// What `AppTransaction.shared` answers.
public enum AppTransactionAnswer: Equatable, Sendable {
  case verified(environment: AppStoreEnvironment, download: OriginalDownload)
  /// The read failed for want of a network.
  case networkError
  /// The record is missing or fails verification.
  case unverified
}

/// Reads the App Store's record of the app's first download. Tests answer with
/// `AppTransactionReaderStub`.
public protocol AppTransactionReading: Sendable {
  func read() async -> AppTransactionAnswer
}

/// Reads `AppTransaction.shared`.
public struct LiveAppTransactionReader: AppTransactionReading {

  public init() {}

  public func read() async -> AppTransactionAnswer {
    do {
      switch try await AppTransaction.shared {
      case let .verified(transaction):
        let environment: AppStoreEnvironment = switch transaction.environment {
        case .production: .production
        case .xcode: .xcode
        default: .sandbox
        }
        return .verified(
          environment: environment,
          download: OriginalDownload(build: transaction.originalAppVersion, purchaseDate: transaction.originalPurchaseDate))
      case .unverified:
        return .unverified
      }
    } catch {
      return Self.isNetworkError(error) ? .networkError : .unverified
    }
  }

  static func isNetworkError(_ error: Error) -> Bool {
    if case StoreKitError.networkError = error { return true }
    return error is URLError
  }
}
