// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct CapsLockAndNumPadStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 若 Caps Lock 被啟用的話，則暫停對注音輸入的處理。
    // 這裡的處理仍舊有用，不然 Caps Lock 英文模式無法直接鍵入小寫字母。
    if let capsHandleResult = handler.handleCapsLockAndAlphanumericalMode(input: input) {
      return capsHandleResult
    }
    
    // 處理九宮格數字鍵盤區域。
    if handler.handleNumPadKeyInput(input: input) { return true }
    
    return nil
  }
}
