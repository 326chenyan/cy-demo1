// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

/// 該檔案乃輸入調度模組當中「用來規定當 IMK 接受按鍵訊號時且首次交給輸入調度模組處理時、
/// 輸入調度模組要率先處理」的部分。據此判斷是否需要將按鍵處理委派給其它成員函式。

// MARK: - § 根據狀態調度按鍵輸入 (Handle Input with States) * Triage

extension InputHandlerProtocol {
  public func triageInput(event input: InputSignalProtocol) -> Bool {
    currentLM.syncPrefs()

    let strategies: [(InputSignalProtocol, Self) -> Bool?] = [
      AbortionCommittingDeactivatedStrategy<Self>().triage,
      CandidateStateStrategy<Self>().triage,
      MarkingStateStrategy<Self>().triage,
      FunctionalKeyStrategy<Self>().triage,
      CapsLockAndNumPadStrategy<Self>().triage,
      HaninSymbolStrategy<Self>().triage,
      CompositionAndCandidateCallStrategy<Self>().triage,
      KeyCodeTriageStrategy<Self>().triage,
      CassetteDirectCommitStrategy<Self>().triage,
      ArabicNumeralAndPunctuationStrategy<Self>().triage,
      TerminalFallbackStrategy<Self>().triage
    ]

    for strategy in strategies {
      if let result = strategy(input, self) {
        return result
      }
    }
    
    return false
  }
}
