// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct CandidateStateTriageHandler: TriageHandler {
  private let handler: InputHandlerProtocol

  init(handler: InputHandlerProtocol) {
    self.handler = handler
  }

  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    let result = handler.handleCandidate(input: input)
    guard !result, state.type == .ofAssociates else { return .handled(true) }
    context.session.switchState(State.ofEmpty())
    return .recurseWithEmptyState
  }
}
