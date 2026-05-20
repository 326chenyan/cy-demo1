// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct EmptyAndInputtingStateTriageHandler: TriageHandler {
  private let handler: InputHandlerProtocol
  private let keyCodeHandler: KeyCodeTriageHandler

  init(handler: InputHandlerProtocol) {
    self.handler = handler
    self.keyCodeHandler = KeyCodeTriageHandler(handler: handler)
  }

  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    if shouldPassThrough(input: input, state: state) {
      return .handled(false)
    }

    if let capsResult = handler.handleCapsLockAndAlphanumericalMode(input: input) {
      return .handled(capsResult)
    }

    if handler.handleNumPadKeyInput(input: input) {
      return .handled(true)
    }

    if handleHaninSymbolShortcut(input: input, context: context) {
      return .handled(true)
    }

    if let compositionResult = handler.handleComposition(input: input) {
      return .handled(compositionResult)
    }

    if handler.callCandidateState(input: input) {
      return .handled(true)
    }

    if let bracketResult = handleRevolveCandidateWithBrackets(input: input, state: state, context: context) {
      return .handled(bracketResult)
    }

    if let keyCodeResult = keyCodeHandler.handle(input: input, state: state, context: context) {
      if case .handled(let value) = keyCodeResult {
        return .handled(value)
      }
    }

    if shouldCassetteDirectlyCommit(input: input, state: state, context: context) {
      return .handled(false)
    }

    if handler.handleArabicNumeralInputs(input: input) {
      return .handled(true)
    }

    if handlePunctuation(input: input, context: context) {
      return .handled(true)
    }

    if handler.handleLettersWithShiftHold(input: input) {
      return .handled(true)
    }

    return .passToNext
  }

  private func shouldPassThrough(input: InputSignalProtocol, state: State) -> Bool {
    guard !(input.isInvalid && state.type == .ofEmpty) else { return true }

    let isFunctional: Bool = (input.isControlHold && input.beganWithLetter)
      || (input.isCommandHold || input.isOptionHotKey || input.isNonLaptopFunctionKey)
    if !state.hasComposition, isFunctional { return true }

    return false
  }

  private func handleHaninSymbolShortcut(input: InputSignalProtocol, context: TriageContext) -> Bool {
    guard context.prefs.classicHaninKeyboardSymbolModeShortcutEnabled else { return false }
    guard let x = input.inputTextIgnoringModifiers,
          "¥\\".contains(x), input.keyModifierFlags.isEmpty else { return false }
    return handler.revolveTypingMethod(to: .haninKeyboardSymbol)
  }

  private func handleRevolveCandidateWithBrackets(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool? {
    let ctrlCMD: Bool = input.commonKeyModifierFlags == [.control, .command]
    let ctrlShiftCMD: Bool = input.commonKeyModifierFlags == [.control, .command, .shift]
    guard ctrlShiftCMD || ctrlCMD else { return nil }
    guard state.type == .ofInputting else { return nil }

    let isJIS = context.isJISKeyboard?() ?? false
    switch (input.keyCode, isJIS) {
    case (30, true), (33, false):
      return handler.revolveCandidate(reverseOrder: true)
    case (30, false), (42, true):
      return handler.revolveCandidate(reverseOrder: false)
    default:
      return nil
    }
  }

  private func shouldCassetteDirectlyCommit(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> Bool {
    var cinDirectlyCommit = context.prefs.cassetteEnabled && !context.currentLM.keysToDirectlyCommit.isEmpty
    cinDirectlyCommit = cinDirectlyCommit && [.ofInputting, .ofEmpty].contains(state.type)
    cinDirectlyCommit = cinDirectlyCommit && context.currentLM.keysToDirectlyCommit.contains(input.text)
    if cinDirectlyCommit,
       let quickPhraseKey = context.currentLM.cassetteQuickPhraseCommissionKey,
       quickPhraseKey == input.text {
      cinDirectlyCommit = false
    }
    return cinDirectlyCommit
  }

  private func handlePunctuation(input: InputSignalProtocol, context: TriageContext) -> Bool {
    let queryStrings: [String] = handler.punctuationQueryStrings(input: input)
    for queryString in queryStrings {
      guard !handler.handlePunctuation(queryString) else { return true }
    }
    return false
  }
}
