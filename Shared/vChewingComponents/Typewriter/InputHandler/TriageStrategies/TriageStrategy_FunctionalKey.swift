// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct FunctionalKeyStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 提前放行一些用不到的特殊按鍵輸入情形。
    guard !(input.isInvalid && state.type == .ofEmpty) else { return false }
    
    // 如果當前組字器為空的話，就不再攔截某些修飾鍵，畢竟這些鍵可能會會用來觸發某些功能。
    let isFunctional: Bool = (input.isControlHold && input.beganWithLetter)
      || (input.isCommandHold || input.isOptionHotKey || input.isNonLaptopFunctionKey)
    if !state.hasComposition, isFunctional { return false }
    
    return nil
  }
}
