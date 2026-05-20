// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct CassetteDirectCommitStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 磁帶模式：如果有定義 keysToDirectlyCommit 的話，對符合條件的輸入訊號不再作處理。
    var cinDirectlyCommit = handler.prefs.cassetteEnabled && !handler.currentLM.keysToDirectlyCommit.isEmpty
    cinDirectlyCommit = cinDirectlyCommit && handler.currentLM.keysToDirectlyCommit.contains(input.text)
    if cinDirectlyCommit,
       let quickPhraseKey = handler.currentLM.cassetteQuickPhraseCommissionKey,
       quickPhraseKey == input.text {
      cinDirectlyCommit = false
    }
    
    if cinDirectlyCommit {
      if state.hasComposition || !handler.isComposerOrCalligrapherEmpty {
        vCLog(
          "Blocked data: charCode: \(input.charCode), keyCode: \(input.keyCode), text: \(input.text)"
        )
        handler.errorCallback?("A9BFF20E")
        return true
      }
      return false
    }
    
    return nil
  }
}
