// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - StateTransitionTriageHandler

public struct StateTransitionTriageHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public typealias Session = Handler.Session
  public typealias State = Handler.State

  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return false }
    let state = session.state

    switch state.type {
    case .ofAbortion, .ofCommitting, .ofDeactivated:
      return false

    case .ofAssociates, .ofCandidates, .ofSymbolTable:
      let result = handler.handleCandidate(input: input)
      guard !result, state.type == .ofAssociates else { return true }
      session.switchState(State.ofEmpty())
      return nil

    case .ofMarking:
      if handler.handleMarkingState(input: input) { return true }
      session.switchState(state.convertedToInputting)
      return nil

    case .ofEmpty, .ofInputting:
      return nil
    }
  }
}