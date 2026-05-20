// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - InvalidInputGuardHandler

public struct InvalidInputGuardHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return false }
    let state = session.state
    guard !(input.isInvalid && state.type == .ofEmpty) else { return false }
    return nil
  }
}

// MARK: - FunctionalKeyPassThroughHandler

public struct FunctionalKeyPassThroughHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return false }
    let state = session.state
    let isFunctional = (input.isControlHold && input.beganWithLetter)
      || (input.isCommandHold || input.isOptionHotKey || input.isNonLaptopFunctionKey)
    guard state.hasComposition || !isFunctional else { return false }
    return nil
  }
}

// MARK: - CapsLockHandler

public struct CapsLockHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    handler.handleCapsLockAndAlphanumericalMode(input: input)
  }
}

// MARK: - NumPadHandler

public struct NumPadHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    handler.handleNumPadKeyInput(input: input) ? true : nil
  }
}

// MARK: - HaninSymbolShortcutHandler

public struct HaninSymbolShortcutHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard handler.prefs.classicHaninKeyboardSymbolModeShortcutEnabled else { return nil }
    guard let x = input.inputTextIgnoringModifiers,
          "¥\\".contains(x),
          input.keyModifierFlags.isEmpty
    else { return nil }
    return handler.revolveTypingMethod(to: .haninKeyboardSymbol)
  }
}

// MARK: - CompositionDispatchHandler

public struct CompositionDispatchHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    handler.handleComposition(input: input)
  }
}

// MARK: - CandidateInvocationHandler

public struct CandidateInvocationHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    handler.callCandidateState(input: input) ? true : nil
  }
}

// MARK: - BracketCandidateRotationHandler

public struct BracketCandidateRotationHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let ctrlCMD = input.commonKeyModifierFlags == [.control, .command]
    let ctrlShiftCMD = input.commonKeyModifierFlags == [.control, .command, .shift]
    guard ctrlShiftCMD || ctrlCMD else { return nil }
    guard session.state.type == .ofInputting else { return nil }
    switch (input.keyCode, handler.isJISKeyboard?() ?? false) {
    case (30, true), (33, false):
      return handler.revolveCandidate(reverseOrder: true)
    case (30, false), (42, true):
      return handler.revolveCandidate(reverseOrder: false)
    default:
      return nil
    }
  }
}

// MARK: - PostKeyCodeTriageHandler

public struct PostKeyCodeTriageHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    if handler.prefs.cassetteEnabled,
       !handler.currentLM.keysToDirectlyCommit.isEmpty,
       handler.currentLM.keysToDirectlyCommit.contains(input.text) {
      if let quickPhraseKey = handler.currentLM.cassetteQuickPhraseCommissionKey,
         quickPhraseKey == input.text {
        // quickPhraseKey 匹配：不跳過，繼續處理阿拉伯數字/標點/Shift字母
      } else {
        // 非 quickPhraseKey 的磁帶直接提交鍵：跳過後續檢查，直接進入 FinalGuard
        return nil
      }
    }

    if handler.handleArabicNumeralInputs(input: input) { return true }

    let queryStrings = handler.punctuationQueryStrings(input: input)
    for queryString in queryStrings {
      guard !handler.handlePunctuation(queryString) else { return true }
    }

    if handler.handleLettersWithShiftHold(input: input) { return true }

    return nil
  }
}