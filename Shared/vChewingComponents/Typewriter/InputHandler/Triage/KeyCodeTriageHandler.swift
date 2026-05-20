// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

struct KeyCodeTriageHandler: TriageHandler {
  private let handler: InputHandlerProtocol

  init(handler: InputHandlerProtocol) {
    self.handler = handler
  }

  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    guard let keyCodeType = KeyCode(rawValue: input.keyCode) else {
      return .passToNext
    }

    switch keyCodeType {
    case .kEscape:
      return .handled(handler.handleEsc())
    case .kContextMenu, .kTab:
      return .handled(handler.revolveCandidate(reverseOrder: input.isShiftHold))
    case .kDownArrow, .kLeftArrow, .kRightArrow, .kUpArrow:
      return handleArrowKey(keyCodeType, input: input, state: state, context: context)
    case .kHome:
      return .handled(handler.handleHome())
    case .kEnd:
      return .handled(handler.handleEnd())
    case .kBackSpace:
      return .handled(handler.handleBackSpace(input: input))
    case .kWindowsDelete:
      return .handled(handler.handleDelete(input: input))
    case .kCarriageReturn, .kLineFeed:
      return handleEnter(input: input, state: state, context: context)
    case .kSymbolMenuPhysicalKeyIntl, .kSymbolMenuPhysicalKeyJIS:
      return handleSymbolMenuKey(keyCodeType, input: input, context: context)
    case .kSpace:
      return handleSpace(input: input, state: state, context: context)
    default:
      return .passToNext
    }
  }

  private func handleArrowKey(
    _ keyCodeType: KeyCode,
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    let rotation: Bool = (input.isOptionHold || input.isShiftHold) && state.type == .ofInputting
    let isVertical = context.session.isVerticalTyping

    switch (keyCodeType, isVertical) {
    case (.kLeftArrow, false), (.kUpArrow, true):
      return .handled(handler.handleBackward(input: input))
    case (.kDownArrow, true), (.kRightArrow, false):
      return .handled(handler.handleForward(input: input))
    case (.kLeftArrow, true), (.kUpArrow, false):
      return .handled(rotation ? handler.revolveCandidate(reverseOrder: true) : handler.handleClockKey())
    case (.kDownArrow, false), (.kRightArrow, true):
      return .handled(rotation ? handler.revolveCandidate(reverseOrder: false) : handler.handleClockKey())
    default:
      return .passToNext
    }
  }

  private func handleEnter(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    let frontNode = context.assembler.assembledSentence.last
    let result = handler.handleEnter(input: input) {
      guard context.currentTypingMethod == .vChewingFactory else { return [] }
      guard let frontNode = frontNode else { return [] }
      let pair = KeyValuePaired(keyArray: frontNode.keyArray, value: frontNode.value)
      return context.generateArrayOfAssociates(withPair: pair)
    }
    return .handled(result)
  }

  private func handleSymbolMenuKey(
    _ keyCodeType: KeyCode,
    input: InputSignalProtocol,
    context: TriageContext
  ) -> TriageResult {
    let isJIS = keyCodeType == .kSymbolMenuPhysicalKeyJIS
    switch input.commonKeyModifierFlags {
    case []:
      return .handled(handler.handlePunctuationList(alternative: false, isJIS: isJIS))
    case [.option, .shift]:
      return .handled(handler.handlePunctuationList(alternative: true, isJIS: isJIS))
    case .option:
      return .handled(handler.revolveTypingMethod())
    default:
      return .passToNext
    }
  }

  private func handleSpace(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    switch state.type {
    case .ofEmpty:
      if !input.isOptionHold, !input.isControlHold, !input.isCommandHold {
        context.session.switchState(State.ofCommitting(textToCommit: input.isShiftHold ? " " : " "))
        return .handled(true)
      }
      return .passToNext
    case .ofInputting:
      return handleSpaceInInputting(input: input, state: state, context: context)
    default:
      return .passToNext
    }
  }

  private func handleSpaceInInputting(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult {
    if input.isShiftHold, !input.isControlHold, !input.isOptionHold {
      return .handled(handler.revolveCandidate(reverseOrder: input.isCommandHold))
    }

    if context.currentTypingMethod == .codePoint {
      context.errorCallback?("FDD88EDB")
      context.session.switchState(State.ofAbortion())
      return .handled(true)
    }

    if context.currentTypingMethod == .romanNumerals {
      if context.strCodePointBuffer.isEmpty {
        context.errorCallback?("A8F3C5D2")
        context.session.switchState(State.ofAbortion())
        return .handled(true)
      }
      return .handled(context.commitRomanNumeral(session: context.session))
    }

    if context.currentTypingMethod == .vChewingFactory, context.prefs.mixedAlphanumericalEnabled,
       !context.mixedAlphanumericalBuffer.isEmpty {
      if let result = MixedAlphanumericalTypewriter(handler).handle(input) {
        return .handled(result)
      }
    }

    if context.assembler.cursor < context.assembler.length, (try? context.assembler.insertKey(" ")) != nil {
      let textToCommit = context.commitOverflownComposition()
      var inputting = context.generateStateOfInputting(sansReading: false, guarded: false)
      inputting.textToCommit = textToCommit
      context.session.switchState(inputting)
    } else {
      let displayedText = context.committableDisplayText(sansReading: false)
      if !displayedText.isEmpty, !context.isConsideredEmptyForNow() {
        context.session.switchState(State.ofCommitting(textToCommit: displayedText))
      }
      context.session.switchState(State.ofCommitting(textToCommit: " "))
    }
    return .handled(true)
  }
}
