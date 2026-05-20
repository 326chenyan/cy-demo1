// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct CompositionAndCandidateCallStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 注音/磁帶按鍵輸入與漢音鍵盤符號輸入處理。
    if let compositionHandled = handler.handleComposition(input: input) {
      return compositionHandled
    }
    
    // 手動呼叫選字窗。
    if handler.callCandidateState(input: input) { return true }
    
    // Ctrl+Command+[] 輪替候選字。
    // Shift+Command+[] 被 Chrome 系瀏覽器佔用，所以改用 Ctrl。
    let ctrlCMD: Bool = input.commonKeyModifierFlags == [.control, .command]
    let ctrlShiftCMD: Bool = input.commonKeyModifierFlags == [.control, .command, .shift]
    if ctrlShiftCMD || ctrlCMD {
      if state.type == .ofInputting {
        // 此處 JIS 鍵盤判定無法用於螢幕鍵盤。所以，螢幕鍵盤的場合，系統會依照 US 鍵盤的判定方案。
        switch (input.keyCode, handler.isJISKeyboard?() ?? false) {
        case (30, true), (33, false): return handler.revolveCandidate(reverseOrder: true)
        case (30, false), (42, true): return handler.revolveCandidate(reverseOrder: false)
        default: break
        }
      }
    }
    
    return nil
  }
}
