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
    guard session != nil else { return false }
    currentLM.syncPrefs()

    let orchestrator = TriageOrchestrator<Self>(handlers: [
      { input, handler in StateTransitionTriageHandler().handle(input: input, handler: handler) },
      { input, handler in InvalidInputGuardHandler().handle(input: input, handler: handler) },
      { input, handler in FunctionalKeyPassThroughHandler().handle(input: input, handler: handler) },
      { input, handler in CapsLockHandler().handle(input: input, handler: handler) },
      { input, handler in NumPadHandler().handle(input: input, handler: handler) },
      { input, handler in HaninSymbolShortcutHandler().handle(input: input, handler: handler) },
      { input, handler in CompositionDispatchHandler().handle(input: input, handler: handler) },
      { input, handler in CandidateInvocationHandler().handle(input: input, handler: handler) },
      { input, handler in BracketCandidateRotationHandler().handle(input: input, handler: handler) },
      { input, handler in KeyCodeTriageHandler().handle(input: input, handler: handler) },
      { input, handler in PostKeyCodeTriageHandler().handle(input: input, handler: handler) },
      { input, handler in FinalGuardHandler().handle(input: input, handler: handler) },
    ])

    return orchestrator.triage(input: input, handler: self)
  }
}