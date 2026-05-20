// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

public struct KeyCodeTriageStrategy<Handler: InputHandlerProtocol>: InputTriageStrategy {
  public init() {}
  
  public func triage(input: InputSignalProtocol, handler: Handler) -> Bool? {
    guard let session = handler.session else { return nil }
    let state = session.state
    
    guard [.ofEmpty, .ofInputting].contains(state.type) else { return nil }
    guard let keyCodeType = KeyCode(rawValue: input.keyCode) else { return nil }
    
    switch keyCodeType {
    case .kEscape: return handler.handleEsc()
    case .kContextMenu, .kTab: return handler.revolveCandidate(reverseOrder: input.isShiftHold)
    case .kDownArrow, .kLeftArrow, .kRightArrow, .kUpArrow:
      let rotation: Bool = (input.isOptionHold || input.isShiftHold) && state.type == .ofInputting
      handleArrowKey: switch (keyCodeType, session.isVerticalTyping) {
      case (.kLeftArrow, false), (.kUpArrow, true): return handler.handleBackward(input: input)
      case (.kDownArrow, true), (.kRightArrow, false): return handler.handleForward(input: input)
      case (.kLeftArrow, true), (.kUpArrow, false):
        return rotation ? handler.revolveCandidate(reverseOrder: true) : handler.handleClockKey()
      case (.kDownArrow, false), (.kRightArrow, true):
        return rotation ? handler.revolveCandidate(reverseOrder: false) : handler.handleClockKey()
      default: break handleArrowKey
      }
    case .kHome: return handler.handleHome()
    case .kEnd: return handler.handleEnd()
    case .kBackSpace: return handler.handleBackSpace(input: input)
    case .kWindowsDelete: return handler.handleDelete(input: input)
      case .kCarriageReturn, .kLineFeed:
      let frontNode = handler.assembler.assembledSentence.last
      return handler.handleEnter(input: input) {
        guard handler.currentTypingMethod == .vChewingFactory else { return [] }
        guard let frontNode = frontNode else { return [] }
        let pair = Homa.CandidatePair(keyArray: frontNode.keyArray, value: frontNode.value)
        return handler.generateArrayOfAssociates(withPair: pair)
      }
    case .kSymbolMenuPhysicalKeyIntl, .kSymbolMenuPhysicalKeyJIS:
      let isJIS = keyCodeType == .kSymbolMenuPhysicalKeyJIS
      switch input.commonKeyModifierFlags {
      case []:
        return handler.handlePunctuationList(alternative: false, isJIS: isJIS)
      case [.option, .shift]:
        return handler.handlePunctuationList(alternative: true, isJIS: isJIS)
      case .option:
        return handler.revolveTypingMethod()
      default: break
      }
    case .kSpace:
      return handleSpace(input: input, handler: handler, state: state, session: session)
    default: break
    }
    return nil
  }
  
  private func handleSpace(input: InputSignalProtocol, handler: Handler, state: Handler.State, session: Handler.Session) -> Bool? {
    // 空格字符輸入行為處理。
    switch state.type {
    case .ofEmpty:
      if !input.isOptionHold, !input.isControlHold, !input.isCommandHold {
        session.switchState(Handler.State.ofCommitting(textToCommit: input.isShiftHold ? "　" : " "))
        return true
      }
    case .ofInputting:
      // 臉書等網站會攔截 Tab 鍵，所以用 Shift+Command+Space 對候選字詞做正向/反向輪替。
      if input.isShiftHold, !input.isControlHold, !input.isOptionHold {
        return handler.revolveCandidate(reverseOrder: input.isCommandHold)
      }
      if handler.currentTypingMethod == .codePoint {
        handler.errorCallback?("FDD88EDB")
        session.switchState(Handler.State.ofAbortion())
        return true
      }
      if handler.currentTypingMethod == .romanNumerals {
        if handler.strCodePointBuffer.isEmpty {
          handler.errorCallback?("A8F3C5D2")
          session.switchState(Handler.State.ofAbortion())
          return true
        }
        return handler.commitRomanNumeral(session: session)
      }
      // 中英混打模式：Space 按鍵交由 MixedAlphanumericalTypewriter 處理，
      // 避免直接進入組字區送字邏輯而將讀音字串以原文 commit。
      if handler.currentTypingMethod == .vChewingFactory, handler.prefs.mixedAlphanumericalEnabled,
         !handler.mixedAlphanumericalBuffer.isEmpty {
        if let result = MixedAlphanumericalTypewriter(handler).handle(input) {
          return result
        }
      }
      if handler.assembler.cursor < handler.assembler.length, (try? handler.assembler.insertKey(" ")) != nil {
        // 一邊吃一邊屙（僅對位列黑名單的 App 用這招限制組字區長度）。
        let textToCommit = handler.commitOverflownComposition
        var inputting = handler.generateStateOfInputting()
        inputting.textToCommit = textToCommit
        session.switchState(inputting)
      } else {
        let displayedText = handler.committableDisplayText()
        if !displayedText.isEmpty, !handler.isConsideredEmptyForNow {
          session.switchState(Handler.State.ofCommitting(textToCommit: displayedText))
        }
        session.switchState(Handler.State.ofCommitting(textToCommit: " "))
      }
      return true
    default: break
    }
    return nil
  }
}
