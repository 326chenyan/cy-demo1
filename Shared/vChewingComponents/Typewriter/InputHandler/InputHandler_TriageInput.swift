// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

/// 該檔案乃輸入調度模組當中「用來規定當 IMK 接受按鍵訊號時且首次交給輸入調度模組處理時、
/// 輸入調度模組要率先處理」的部分。據此判斷是否需要將按鍵處理委派給其它成員函式。

enum InputTriage {
  enum Decision {
    case handled(Bool)
    case next
    case finalFallback
  }

  struct Context<Handler: InputHandlerProtocol> {
    let handler: Handler
    let session: Handler.Session
    let input: any InputSignalProtocol

    var state: Handler.State { session.state }
    var isActiveInputState: Bool { [.ofEmpty, .ofInputting].contains(state.type) }
  }

  protocol Strategy {
    associatedtype Handler: InputHandlerProtocol
    func handle(_ context: Context<Handler>) -> Decision
  }

  struct Coordinator<Handler: InputHandlerProtocol> {
    func handle(_ context: Context<Handler>) -> Bool {
      if let result = resolve(SessionStateStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(ActiveInputStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(KeyCodeStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(CassetteStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(ArabicNumeralStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(PunctuationStrategy<Handler>().handle(context), context: context) {
        return result
      }
      if let result = resolve(ShiftLetterStrategy<Handler>().handle(context), context: context) {
        return result
      }
      return finalFallback(context)
    }

    private func resolve(_ decision: Decision, context: Context<Handler>) -> Bool? {
      switch decision {
      case .handled(let result):
        return result
      case .next:
        return nil
      case .finalFallback:
        return finalFallback(context)
      }
    }

    private func finalFallback(_ context: Context<Handler>) -> Bool {
      switch FinalFallbackStrategy<Handler>().handle(context) {
      case .handled(let result):
        return result
      case .next, .finalFallback:
        return false
      }
    }
  }

  struct SessionStateStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      switch context.state.type {
      case .ofAbortion, .ofCommitting, .ofDeactivated:
        return .handled(false)
      case .ofAssociates, .ofCandidates, .ofSymbolTable:
        let result = context.handler.handleCandidate(input: context.input)
        guard !result, context.state.type == .ofAssociates else { return .handled(true) }
        context.session.switchState(Handler.State.ofEmpty())
        return .handled(context.handler.triageInput(event: context.input))
      case .ofMarking:
        if context.handler.handleMarkingState(input: context.input) {
          return .handled(true)
        }
        context.session.switchState(context.state.convertedToInputting)
        return .handled(context.handler.triageInput(event: context.input))
      case .ofEmpty, .ofInputting:
        return .next
      }
    }
  }

  struct ActiveInputStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }
      guard !(context.input.isInvalid && context.state.type == .ofEmpty) else { return .handled(false) }

      let isFunctional = (context.input.isControlHold && context.input.beganWithLetter)
        || (context.input.isCommandHold || context.input.isOptionHotKey || context.input.isNonLaptopFunctionKey)
      if !context.state.hasComposition, isFunctional {
        return .handled(false)
      }

      if let capsHandleResult = context.handler.handleCapsLockAndAlphanumericalMode(input: context.input) {
        return .handled(capsHandleResult)
      }

      if context.handler.handleNumPadKeyInput(input: context.input) {
        return .handled(true)
      }

      if context.handler.prefs.classicHaninKeyboardSymbolModeShortcutEnabled,
         let inputText = context.input.inputTextIgnoringModifiers,
         "¥\\".contains(inputText), context.input.keyModifierFlags.isEmpty {
        return .handled(context.handler.revolveTypingMethod(to: .haninKeyboardSymbol))
      }

      if let compositionHandled = context.handler.handleComposition(input: context.input) {
        return .handled(compositionHandled)
      }

      if context.handler.callCandidateState(input: context.input) {
        return .handled(true)
      }

      let ctrlCommand = context.input.commonKeyModifierFlags == [.control, .command]
      let ctrlShiftCommand = context.input.commonKeyModifierFlags == [.control, .command, .shift]
      if (ctrlShiftCommand || ctrlCommand), context.state.type == .ofInputting {
        switch (context.input.keyCode, context.handler.isJISKeyboard?() ?? false) {
        case (30, true), (33, false):
          return .handled(context.handler.revolveCandidate(reverseOrder: true))
        case (30, false), (42, true):
          return .handled(context.handler.revolveCandidate(reverseOrder: false))
        default:
          break
        }
      }

      return .next
    }
  }

  struct KeyCodeStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }
      guard let keyCodeType = KeyCode(rawValue: context.input.keyCode) else { return .next }

      switch keyCodeType {
      case .kEscape:
        return .handled(context.handler.handleEsc())
      case .kContextMenu, .kTab:
        return .handled(context.handler.revolveCandidate(reverseOrder: context.input.isShiftHold))
      case .kDownArrow, .kLeftArrow, .kRightArrow, .kUpArrow:
        guard let result = handleArrowKey(keyCodeType, context: context) else { return .next }
        return .handled(result)
      case .kHome:
        return .handled(context.handler.handleHome())
      case .kEnd:
        return .handled(context.handler.handleEnd())
      case .kBackSpace:
        return .handled(context.handler.handleBackSpace(input: context.input))
      case .kWindowsDelete:
        return .handled(context.handler.handleDelete(input: context.input))
      case .kCarriageReturn, .kLineFeed:
        return .handled(handleEnter(context))
      case .kSymbolMenuPhysicalKeyIntl, .kSymbolMenuPhysicalKeyJIS:
        guard let result = handleSymbolMenu(keyCodeType, context: context) else { return .next }
        return .handled(result)
      case .kSpace:
        guard let result = handleSpace(context) else { return .next }
        return .handled(result)
      default:
        return .next
      }
    }

    private func handleArrowKey(_ keyCodeType: KeyCode, context: Context<Handler>) -> Bool? {
      let rotation = (context.input.isOptionHold || context.input.isShiftHold)
        && context.state.type == .ofInputting
      switch (keyCodeType, context.session.isVerticalTyping) {
      case (.kLeftArrow, false), (.kUpArrow, true):
        return context.handler.handleBackward(input: context.input)
      case (.kDownArrow, true), (.kRightArrow, false):
        return context.handler.handleForward(input: context.input)
      case (.kLeftArrow, true), (.kUpArrow, false):
        return rotation ? context.handler.revolveCandidate(reverseOrder: true) : context.handler.handleClockKey()
      case (.kDownArrow, false), (.kRightArrow, true):
        return rotation ? context.handler.revolveCandidate(reverseOrder: false) : context.handler.handleClockKey()
      default:
        return nil
      }
    }

    private func handleEnter(_ context: Context<Handler>) -> Bool {
      let frontNode = context.handler.assembler.assembledSentence.last
      return context.handler.handleEnter(input: context.input) {
        guard context.handler.currentTypingMethod == .vChewingFactory else { return [] }
        guard let frontNode else { return [] }
        let pair = Handler.KeyValuePaired(keyArray: frontNode.keyArray, value: frontNode.value)
        return context.handler.generateArrayOfAssociates(withPair: pair)
      }
    }

    private func handleSymbolMenu(_ keyCodeType: KeyCode, context: Context<Handler>) -> Bool? {
      let isJIS = keyCodeType == .kSymbolMenuPhysicalKeyJIS
      switch context.input.commonKeyModifierFlags {
      case []:
        return context.handler.handlePunctuationList(alternative: false, isJIS: isJIS)
      case [.option, .shift]:
        return context.handler.handlePunctuationList(alternative: true, isJIS: isJIS)
      case .option:
        return context.handler.revolveTypingMethod()
      default:
        return nil
      }
    }

    private func handleSpace(_ context: Context<Handler>) -> Bool? {
      switch context.state.type {
      case .ofEmpty:
        guard !context.input.isOptionHold, !context.input.isControlHold, !context.input.isCommandHold else {
          return nil
        }
        context.session.switchState(Handler.State.ofCommitting(textToCommit: context.input.isShiftHold ? "　" : " "))
        return true
      case .ofInputting:
        if context.input.isShiftHold, !context.input.isControlHold, !context.input.isOptionHold {
          return context.handler.revolveCandidate(reverseOrder: context.input.isCommandHold)
        }
        if context.handler.currentTypingMethod == .codePoint {
          context.handler.errorCallback?("FDD88EDB")
          context.session.switchState(Handler.State.ofAbortion())
          return true
        }
        if context.handler.currentTypingMethod == .romanNumerals {
          if context.handler.strCodePointBuffer.isEmpty {
            context.handler.errorCallback?("A8F3C5D2")
            context.session.switchState(Handler.State.ofAbortion())
            return true
          }
          return context.handler.commitRomanNumeral(session: context.session)
        }
        if context.handler.currentTypingMethod == .vChewingFactory,
           context.handler.prefs.mixedAlphanumericalEnabled,
           !context.handler.mixedAlphanumericalBuffer.isEmpty,
           let result = MixedAlphanumericalTypewriter(context.handler).handle(context.input) {
          return result
        }
        if context.handler.assembler.cursor < context.handler.assembler.length,
           (try? context.handler.assembler.insertKey(" ")) != nil {
          let textToCommit = context.handler.commitOverflownComposition
          var inputting = context.handler.generateStateOfInputting()
          inputting.textToCommit = textToCommit
          context.session.switchState(inputting)
        } else {
          let displayedText = context.handler.committableDisplayText()
          if !displayedText.isEmpty, !context.handler.isConsideredEmptyForNow {
            context.session.switchState(Handler.State.ofCommitting(textToCommit: displayedText))
          }
          context.session.switchState(Handler.State.ofCommitting(textToCommit: " "))
        }
        return true
      default:
        return nil
      }
    }
  }

  struct CassetteStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }

      var directlyCommit = context.handler.prefs.cassetteEnabled
        && !context.handler.currentLM.keysToDirectlyCommit.isEmpty
      directlyCommit = directlyCommit && [.ofInputting, .ofEmpty].contains(context.state.type)
      directlyCommit = directlyCommit && context.handler.currentLM.keysToDirectlyCommit.contains(context.input.text)
      if directlyCommit,
         let quickPhraseKey = context.handler.currentLM.cassetteQuickPhraseCommissionKey,
         quickPhraseKey == context.input.text {
        directlyCommit = false
      }
      return directlyCommit ? .finalFallback : .next
    }
  }

  struct ArabicNumeralStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }
      return context.handler.handleArabicNumeralInputs(input: context.input) ? .handled(true) : .next
    }
  }

  struct PunctuationStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }
      for queryString in context.handler.punctuationQueryStrings(input: context.input) {
        if context.handler.handlePunctuation(queryString) {
          return .handled(true)
        }
      }
      return .next
    }
  }

  struct ShiftLetterStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      guard context.isActiveInputState else { return .next }
      return context.handler.handleLettersWithShiftHold(input: context.input) ? .handled(true) : .next
    }
  }

  struct FinalFallbackStrategy<Handler: InputHandlerProtocol>: Strategy {
    func handle(_ context: Context<Handler>) -> Decision {
      if context.state.hasComposition || !context.handler.isComposerOrCalligrapherEmpty {
        vCLog(
          "Blocked data: charCode: \(context.input.charCode), keyCode: \(context.input.keyCode), text: \(context.input.text)"
        )
        context.handler.errorCallback?("A9BFF20E")
        return .handled(true)
      }
      return .handled(false)
    }
  }
}

// MARK: - § 根據狀態調度按鍵輸入 (Handle Input with States) * Triage

extension InputHandlerProtocol {
  public func triageInput(event input: InputSignalProtocol) -> Bool {
    guard let session = session else { return false }
    currentLM.syncPrefs()
    let context = InputTriage.Context(handler: self, session: session, input: input)
    return InputTriage.Coordinator<Self>().handle(context)
  }
}
