// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct MarkingStateTriageHandler: TriageHandler {
  private let handler: InputHandlerProtocol

  init(handler: InputHandlerProtocol) {
    self.handler = handler
  }

  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    if handler.handleMarkingState(input: input) { return .handled(true) }
    context.session.switchState(state.convertedToInputting)
    return .recurseWithEmptyState
  }
}
