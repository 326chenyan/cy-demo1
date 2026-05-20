// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct TerminalFallbackTriageHandler: TriageHandler {
  private let handler: InputHandlerProtocol

  init(handler: InputHandlerProtocol) {
    self.handler = handler
  }

  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    guard state.hasComposition || !context.isComposerOrCalligrapherEmpty else {
      return .handled(false)
    }
    vCLog(
      "Blocked data: charCode: \(input.charCode), keyCode: \(input.keyCode), text: \(input.text)"
    )
    context.errorCallback?("A9BFF20E")
    return .handled(true)
  }
}
