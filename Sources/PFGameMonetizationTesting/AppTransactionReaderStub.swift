// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Foundation

/// Answers what the test sets: a verified record from an environment, a network error, or a
/// failed verification. Counts its reads.
public final class AppTransactionReaderStub: AppTransactionReading, @unchecked Sendable {

  public var answer: AppTransactionAnswer {
    get { lock.withLock { storedAnswer } }
    set { lock.withLock { storedAnswer = newValue } }
  }

  public var reads: Int { lock.withLock { storedReads } }

  public init(answer: AppTransactionAnswer = .verified(
    environment: .sandbox, download: OriginalDownload(build: "1.0", purchaseDate: Date(timeIntervalSince1970: 1_800_000_000)))) {
    storedAnswer = answer
  }

  /// A verified record from production, of a first download of `build` on `date`.
  public static func production(build: String, date: Date) -> AppTransactionReaderStub {
    AppTransactionReaderStub(answer: .verified(environment: .production, download: OriginalDownload(build: build, purchaseDate: date)))
  }

  public func read() async -> AppTransactionAnswer {
    lock.withLock {
      storedReads += 1
      return storedAnswer
    }
  }

  private let lock = NSLock()
  private var storedAnswer: AppTransactionAnswer
  private var storedReads = 0
}
#endif
