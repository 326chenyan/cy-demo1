// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct TriagePipeline {
  private let handler: InputHandlerProtocol
  private let terminalHandler: TerminalFallbackTriageHandler

  init(handler: InputHandlerProtocol) {
    self.handler = handler
    self.terminalHandler = TerminalFallbackTriageHandler(handler: handler)
  }

  func execute(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool {
    switch state.type {
    case .ofAbortion, .ofCommitting, .ofDeactivated:
      return false
    case .ofAssociates, .ofCandidates, .ofSymbolTable:
      return handleCandidateState(input: input, state: state, context: context)
    case .ofMarking:
      return handleMarkingState(input: input, state: state, context: context)
    case .ofEmpty, .ofInputting:
      return handleEmptyAndInputtingState(input: input, state: state, context: context)
    }
  }

  private func handleCandidateState(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool {
    let handler = CandidateStateTriageHandler(handler: self.handler)
    let result = handler.handle(input: input, state: state, context: context)
    if case .recurseWithEmptyState = result {
      context.session.switchState(State.ofEmpty())
      return execute(input: input, state: State.ofEmpty(), context: context)
    }
    return result.returnValue
  }

  private func handleMarkingState(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool {
    let handler = MarkingStateTriageHandler(handler: self.handler)
    let result = handler.handle(input: input, state: state, context: context)
    if case .recurseWithEmptyState = result {
      context.session.switchState(state.convertedToInputting)
      return execute(input: input, state: state.convertedToInputting, context: context)
    }
    return result.returnValue
  }

  private func handleEmptyAndInputtingState(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool {
    let handler = EmptyAndInputtingStateTriageHandler(handler: self.handler)
    let result = handler.handle(input: input, state: state, context: context)
    if case .passToNext = result {
      return terminalHandler.handle(input: input, state: state, context: context).returnValue
    }
    return result.returnValue
  }
}
