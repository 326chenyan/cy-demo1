// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct HaninSymbolStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    
    // 判斷是否響應傳統的漢音鍵盤符號模式熱鍵。
    if handler.prefs.classicHaninKeyboardSymbolModeShortcutEnabled {
      guard let x = input.inputTextIgnoringModifiers,
            "¥\\".contains(x), input.keyModifierFlags.isEmpty
      else { return nil }
      return handler.revolveTypingMethod(to: .haninKeyboardSymbol)
    }
    
    return nil
  }
}
