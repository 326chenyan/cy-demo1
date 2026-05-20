// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct TerminalFallbackStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return false }
    let state = session.state
    
    // 終末處理（Still Nothing）：
    // 對剩下的漏網之魚做攔截處理、直接將當前狀態繼續回呼給 SessionCtl。
    // 否則的話，可能會導致輸入法行為異常：部分應用會阻止輸入法完全攔截某些按鍵訊號。
    // 砍掉這一段會導致「F1-F12 按鍵干擾組字區」的問題。
    // 暫時只能先恢復這段，且補上偵錯彙報機制，方便今後排查故障。
    if state.hasComposition || !handler.isComposerOrCalligrapherEmpty {
      vCLog(
        "Blocked data: charCode: \(input.charCode), keyCode: \(input.keyCode), text: \(input.text)"
      )
      handler.errorCallback?("A9BFF20E")
      return true
    }

    return false
  }
}
