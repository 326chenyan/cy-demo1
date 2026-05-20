// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - InputTriageStrategy

/// 策略模式協議，用來拆分按鍵分診邏輯，使各個分診組件可獨立測試。
public protocol InputTriageStrategy {
  associatedtype Handler: InputHandlerProtocol
  
  /// 初始化策略
  init()
  
  /// 處理按鍵輸入訊號。
  /// - Parameters:
  ///   - input: 鍵盤輸入訊號。
  ///   - handler: 處理按鍵的調度模組上下文。
  /// - Returns: 回傳 `Bool` 表示輸入是否被徹底攔截且無需後續處理；回傳 `nil` 表示當前策略不處理該輸入，交由下一個策略處理。
  func triage(input: InputSignalProtocol, handler: Handler) -> Bool?
}
