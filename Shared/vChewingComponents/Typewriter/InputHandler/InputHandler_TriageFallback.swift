// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - FinalGuardHandler

public struct FinalGuardHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return false }
    let state = session.state
    guard state.hasComposition || !handler.isComposerOrCalligrapherEmpty else { return nil }
    vCLog(
      "Blocked data: charCode: \(input.charCode), keyCode: \(input.keyCode), text: \(input.text)"
    )
    handler.errorCallback?("A9BFF20E")
    return true
  }
}