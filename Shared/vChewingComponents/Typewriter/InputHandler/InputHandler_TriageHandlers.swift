// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - TriageHandlerProtocol

public protocol TriageHandlerProtocol {
  associatedtype Handler: InputHandlerProtocol
  typealias Session = Handler.Session
  typealias State = Handler.State

  func handle(input: InputSignalProtocol, handler: Handler) -> Bool?
}

// MARK: - TriageOrchestrator

public struct TriageOrchestrator<Handler: InputHandlerProtocol> {
  public typealias Session = Handler.Session

  private let handlers: [(InputSignalProtocol, Handler) -> Bool?]

  public init(handlers: [(InputSignalProtocol, Handler) -> Bool?]) {
    self.handlers = handlers
  }

  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool {
    for handle in handlers {
      if let result = handle(input, handler) {
        return result
      }
    }
    return false
  }
}