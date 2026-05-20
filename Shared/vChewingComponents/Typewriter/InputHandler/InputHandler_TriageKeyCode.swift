// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - KeyCodeTriageHandler

public struct KeyCodeTriageHandler<Handler: InputHandlerProtocol>: TriageHandlerProtocol {
  public typealias Session = Handler.Session
  public typealias State = Handler.State

  public init() {}

  public func handle(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    guard let keyCodeType = KeyCode(rawValue: input.keyCode) else { return nil }
    let state = session.state

    switch keyCodeType {
    case .kEscape:
      return handler.handleEsc()

    case .kContextMenu, .kTab:
      return handler.revolveCandidate(reverseOrder: input.isShiftHold)

    case .kDownArrow, .kLeftArrow, .kRightArrow, .kUpArrow:
      return triageArrowKey(keyCodeType: keyCodeType, input: input, handler: handler, session: session, state: state)

    case .kHome:
      return handler.handleHome()

    case .kEnd:
      return handler.handleEnd()

    case .kBackSpace:
      return handler.handleBackSpace(input: input)

    case .kWindowsDelete:
      return handler.handleDelete(input: input)

    case .kCarriageReturn, .kLineFeed:
      return triageEnter(input: input, handler: handler)

    case .kSymbolMenuPhysicalKeyIntl, .kSymbolMenuPhysicalKeyJIS:
      return triageSymbolMenu(keyCodeType: keyCodeType, input: input, handler: handler)

    case .kSpace:
      return triageSpace(input: input, handler: handler, session: session, state: state)

    default:
      return nil
    }
  }

  // MARK: Private

  private func triageArrowKey(
    keyCodeType: KeyCode,
    input: InputSignalProtocol,
    handler: Handler,
    session: Session,
    state: State
  ) -> Bool? {
    let rotation = (input.isOptionHold || input.isShiftHold) && state.type == .ofInputting
    switch (keyCodeType, session.isVerticalTyping) {
    case (.kLeftArrow, false), (.kUpArrow, true):
      return handler.handleBackward(input: input)
    case (.kDownArrow, true), (.kRightArrow, false):
      return handler.handleForward(input: input)
    case (.kLeftArrow, true), (.kUpArrow, false):
      return rotation ? handler.revolveCandidate(reverseOrder: true) : handler.handleClockKey()
    case (.kDownArrow, false), (.kRightArrow, true):
      return rotation ? handler.revolveCandidate(reverseOrder: false) : handler.handleClockKey()
    default:
      return nil
    }
  }

  private func triageEnter(input: InputSignalProtocol, handler: Handler) -> Bool? {
    let frontNode = handler.assembler.assembledSentence.last
    return handler.handleEnter(input: input) {
      guard handler.currentTypingMethod == .vChewingFactory else { return [] }
      guard let frontNode = frontNode else { return [] }
      let pair = Homa.CandidatePair(keyArray: frontNode.keyArray, value: frontNode.value)
      let associates = handler.generateArrayOfAssociates(withPair: pair)
      return associates
    }
  }

  private func triageSymbolMenu(
    keyCodeType: KeyCode,
    input: InputSignalProtocol,
    handler: Handler
  ) -> Bool? {
    let isJIS = keyCodeType == .kSymbolMenuPhysicalKeyJIS
    switch input.commonKeyModifierFlags {
    case []:
      return handler.handlePunctuationList(alternative: false, isJIS: isJIS)
    case [.option, .shift]:
      return handler.handlePunctuationList(alternative: true, isJIS: isJIS)
    case .option:
      return handler.revolveTypingMethod()
    default:
      return nil
    }
  }

  private func triageSpace(
    input: InputSignalProtocol,
    handler: Handler,
    session: Session,
    state: State
  ) -> Bool? {
    switch state.type {
    case .ofEmpty:
      if !input.isOptionHold, !input.isControlHold, !input.isCommandHold {
        session.switchState(State.ofCommitting(textToCommit: input.isShiftHold ? "　" : " "))
        return true
      }
      return nil

    case .ofInputting:
      return triageSpaceDuringInputting(input: input, handler: handler, session: session)

    default:
      return nil
    }
  }

  private func triageSpaceDuringInputting(
    input: InputSignalProtocol,
    handler: Handler,
    session: Session
  ) -> Bool? {
    if input.isShiftHold, !input.isControlHold, !input.isOptionHold {
      return handler.revolveCandidate(reverseOrder: input.isCommandHold)
    }

    if handler.currentTypingMethod == .codePoint {
      handler.errorCallback?("FDD88EDB")
      session.switchState(State.ofAbortion())
      return true
    }

    if handler.currentTypingMethod == .romanNumerals {
      if handler.strCodePointBuffer.isEmpty {
        handler.errorCallback?("A8F3C5D2")
        session.switchState(State.ofAbortion())
        return true
      }
      return handler.commitRomanNumeral(session: session)
    }

    if handler.currentTypingMethod == .vChewingFactory,
       handler.prefs.mixedAlphanumericalEnabled,
       !handler.mixedAlphanumericalBuffer.isEmpty {
      if let result = MixedAlphanumericalTypewriter(handler).handle(input) {
        return result
      }
    }

    if handler.assembler.cursor < handler.assembler.length,
       (try? handler.assembler.insertKey(" ")) != nil {
      let textToCommit = handler.commitOverflownComposition
      var inputting = handler.generateStateOfInputting()
      inputting.textToCommit = textToCommit
      session.switchState(inputting)
    } else {
      let displayedText = handler.committableDisplayText()
      if !displayedText.isEmpty, !handler.isConsideredEmptyForNow {
        session.switchState(State.ofCommitting(textToCommit: displayedText))
      }
      session.switchState(State.ofCommitting(textToCommit: " "))
    }
    return true
  }
}