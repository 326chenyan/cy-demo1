// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct ArabicNumeralAndPunctuationStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 全形/半形阿拉伯數字輸入。
    if handler.handleArabicNumeralInputs(input: input) { return true }

    // 標點符號。
    let queryStrings: [String] = handler.punctuationQueryStrings(input: input)
    for queryString in queryStrings {
      if handler.handlePunctuation(queryString) { return true }
    }

    // 摁住 Shift+字母鍵 的處理
    if handler.handleLettersWithShiftHold(input: input) { return true }
    
    return nil
  }
}
