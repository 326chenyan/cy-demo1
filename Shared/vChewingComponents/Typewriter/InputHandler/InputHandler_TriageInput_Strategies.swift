// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

// MARK: - Input Triage Strategy Protocol

/// 输入分诊策略协议，定义了处理输入信号的接口
public protocol InputTriageStrategy {
  /// 策略的名称，用于调试和日志
  var name: String { get }
  
  /// 尝试处理输入信号
  /// - Parameters:
  ///   - input: 输入信号
  ///   - context: 输入处理器上下文
  /// - Returns: 如果成功处理了输入，返回 true；如果不处理该输入，返回 false
  func handle(input: InputSignalProtocol, context: InputHandlerProtocol) -> Bool
}

// MARK: - Context Accessor Helper

/// 提供对 InputHandlerProtocol 实例的便捷访问，避免重复代码
private protocol InputHandlerContextAccessor {
  var context: InputHandlerProtocol { get }
}

extension InputHandlerContextAccessor {
  var session: Session? { context.session }
  var state: IMEState? { session?.state }
  var assembler: Homa.Assembler { context.assembler }
  var composer: Tekkon.Composer { context.composer }
  var prefs: PrefMgrProtocol { context.prefs }
  var currentLM: LMAssembly.LMInstantiator { context.currentLM }
  var currentTypingMethod: TypingMethod { context.currentTypingMethod }
}

// MARK: - KeyCode Triage Strategy

/// 按按键码进行分诊的策略
public struct KeyCodeTriageStrategy: InputTriageStrategy, InputHandlerContextAccessor {
  public let name: String = "KeyCodeTriage"
  
  private let context: InputHandlerProtocol
  
  public init(context: InputHandlerProtocol) {
    self.context = context
  }
  
  public func handle(input: InputSignalProtocol, context: InputHandlerProtocol) -> Bool {
    guard let keyCodeType = KeyCode(rawValue: input.keyCode) else { return false }
    guard let session = session, let state = state else { return false }
    
    switch keyCodeType {
    case .kEscape:
      return context.handleEsc()
    case .kContextMenu, .kTab:
      return context.revolveCandidate(reverseOrder: input.isShiftHold)
    case .kDownArrow, .kLeftArrow, .kRightArrow, .kUpArrow:
      return handleArrowKey(input, keyCodeType, session, state)
    case .kHome:
      return context.handleHome()
    case .kEnd:
      return context.handleEnd()
    case .kBackSpace:
      return context.handleBackSpace(input: input)
    case .kWindowsDelete:
      return context.handleDelete(input: input)
    case .kCarriageReturn, .kLineFeed:
      return handleEnter(input, context)
    case .kSymbolMenuPhysicalKeyIntl, .kSymbolMenuPhysicalKeyJIS:
      return handleSymbolMenuKey(input, keyCodeType, context)
    case .kSpace:
      return handleSpaceKey(input, state, session, context)
    default:
      return false
    }
  }
  
  private func handleArrowKey(
    _ input: InputSignalProtocol,
    _ keyCodeType: KeyCode,
    _ session: Session,
    _ state: IMEState
  ) -> Bool {
    let rotation: Bool = (input.isOptionHold || input.isShiftHold) && state.type == .ofInputting
    switch (keyCodeType, session.isVerticalTyping) {
    case (.kLeftArrow, false), (.kUpArrow, true):
      return context.handleBackward(input: input)
    case (.kDownArrow, true), (.kRightArrow, false):
      return context.handleForward(input: input)
    case (.kLeftArrow, true), (.kUpArrow, false):
      return rotation ? context.revolveCandidate(reverseOrder: true) : context.handleClockKey()
    case (.kDownArrow, false), (.kRightArrow, true):
      return rotation ? context.revolveCandidate(reverseOrder: false) : context.handleClockKey()
    default:
      return false
    }
  }
  
  private func handleEnter(_ input: InputSignalProtocol, _ context: InputHandlerProtocol) -> Bool {
    let frontNode = assembler.assembledSentence.last
    return context.handleEnter(input: input) {
      guard context.currentTypingMethod == .vChewingFactory else { return [] }
      guard let frontNode = frontNode else { return [] }
      let pair = KeyValuePaired(keyArray: frontNode.keyArray, value: frontNode.value)
      let associates = context.generateArrayOfAssociates(withPair: pair)
      return associates
    }
  }
  
  private func handleSymbolMenuKey(
    _ input: InputSignalProtocol,
    _ keyCodeType: KeyCode,
    _ context: InputHandlerProtocol
  ) -> Bool {
    let isJIS = keyCodeType == .kSymbolMenuPhysicalKeyJIS
    switch input.commonKeyModifierFlags {
    case []:
      return context.handlePunctuationList(alternative: false, isJIS: isJIS)
    case [.option, .shift]:
      return context.handlePunctuationList(alternative: true, isJIS: isJIS)
    case .option:
      return context.revolveTypingMethod()
    default:
      return false
    }
  }
  
  private func handleSpaceKey(
    _ input: InputSignalProtocol,
    _ state: IMEState,
    _ session: Session,
    _ context: InputHandlerProtocol
  ) -> Bool {
    switch state.type {
    case .ofEmpty:
      if !input.isOptionHold, !input.isControlHold, !input.isCommandHold {
        session.switchState(State.ofCommitting(textToCommit: input.isShiftHold ? "　" : " "))
        return true
      }
    case .ofInputting:
      if input.isShiftHold, !input.isControlHold, !input.isOptionHold {
        return context.revolveCandidate(reverseOrder: input.isCommandHold)
      }
      if currentTypingMethod == .codePoint {
        context.errorCallback?("FDD88EDB")
        session.switchState(State.ofAbortion())
        return true
      }
      if currentTypingMethod == .romanNumerals {
        if context.strCodePointBuffer.isEmpty {
          context.errorCallback?("A8F3C5D2")
          session.switchState(State.ofAbortion())
          return true
        }
        return context.commitRomanNumeral(session: session)
      }
      if currentTypingMethod == .vChewingFactory, prefs.mixedAlphanumericalEnabled,
         !context.mixedAlphanumericalBuffer.isEmpty {
        if let result = MixedAlphanumericalTypewriter(context).handle(input) {
          return result
        }
      }
      if assembler.cursor < assembler.length, (try? assembler.insertKey(" ")) != nil {
        let textToCommit = context.commitOverflownComposition
        var inputting = context.generateStateOfInputting()
        inputting.textToCommit = textToCommit
        session.switchState(inputting)
      } else {
        let displayedText = context.committableDisplayText()
        if !displayedText.isEmpty, !context.isConsideredEmptyForNow {
          session.switchState(State.ofCommitting(textToCommit: displayedText))
        }
        session.switchState(State.ofCommitting(textToCommit: " "))
      }
      return true
    default:
      break
    }
    return false
  }
}

// MARK: - State Triage Strategy

/// 按状态进行分诊的策略
public struct StateTriageStrategy: InputTriageStrategy, InputHandlerContextAccessor {
  public let name: String = "StateTriage"
  
  private let context: InputHandlerProtocol
  
  public init(context: InputHandlerProtocol) {
    self.context = context
  }
  
  public func handle(input: InputSignalProtocol, context: InputHandlerProtocol) -> Bool {
    guard let session = session, let state = state else { return false }
    
    switch state.type {
    case .ofAbortion, .ofCommitting, .ofDeactivated:
      return false
    case .ofAssociates, .ofCandidates, .ofSymbolTable:
      let result = context.handleCandidate(input: input)
      guard !result, state.type == .ofAssociates else { return true }
      session.switchState(State.ofEmpty())
      return context.triageInput(event: input)
    case .ofMarking:
      if context.handleMarkingState(input: input) { return true }
      session.switchState(state.convertedToInputting)
      return context.triageInput(event: input)
    case .ofEmpty, .ofInputting:
      return handleEmptyOrInputtingState(input, state, session, context)
    }
  }
  
  private func handleEmptyOrInputtingState(
    _ input: InputSignalProtocol,
    _ state: IMEState,
    _ session: Session,
    _ context: InputHandlerProtocol
  ) -> Bool {
    guard !(input.isInvalid && state.type == .ofEmpty) else { return false }
    
    let isFunctional: Bool = (input.isControlHold && input.beganWithLetter)
      || (input.isCommandHold || input.isOptionHotKey || input.isNonLaptopFunctionKey)
    if !state.hasComposition, isFunctional { return false }
    
    if let capsHandleResult = context.handleCapsLockAndAlphanumericalMode(input: input) {
      return capsHandleResult
    }
    
    if context.handleNumPadKeyInput(input: input) { return true }
    
    if prefs.classicHaninKeyboardSymbolModeShortcutEnabled {
      if let x = input.inputTextIgnoringModifiers,
         "¥\\".contains(x), input.keyModifierFlags.isEmpty {
        return context.revolveTypingMethod(to: .haninKeyboardSymbol)
      }
    }
    
    if let compositionHandled = context.handleComposition(input: input) {
      return compositionHandled
    }
    
    if context.callCandidateState(input: input) { return true }
    
    if handleCandidateWithBrackets(input, state, context) { return true }
    
    if let keyCodeTriaged = KeyCodeTriageStrategy(context: context).handle(input: input, context: context) {
      return keyCodeTriaged
    }
    
    if shouldDirectlyCommit(input, context) { return false }
    
    if context.handleArabicNumeralInputs(input: input) { return true }
    
    let queryStrings: [String] = context.punctuationQueryStrings(input: input)
    for queryString in queryStrings {
      if context.handlePunctuation(queryString) { return true }
    }
    
    if context.handleLettersWithShiftHold(input: input) { return true }
    
    return false
  }
  
  private func handleCandidateWithBrackets(
    _ input: InputSignalProtocol,
    _ state: IMEState,
    _ context: InputHandlerProtocol
  ) -> Bool {
    let ctrlCMD: Bool = input.commonKeyModifierFlags == [.control, .command]
    let ctrlShiftCMD: Bool = input.commonKeyModifierFlags == [.control, .command, .shift]
    
    guard ctrlShiftCMD || ctrlCMD else { return false }
    guard state.type == .ofInputting else { return false }
    
    let isJIS = context.isJISKeyboard?() ?? false
    switch (input.keyCode, isJIS) {
    case (30, true), (33, false):
      return context.revolveCandidate(reverseOrder: true)
    case (30, false), (42, true):
      return context.revolveCandidate(reverseOrder: false)
    default:
      return false
    }
  }
  
  private func shouldDirectlyCommit(_ input: InputSignalProtocol, _ context: InputHandlerProtocol) -> Bool {
    var cinDirectlyCommit = prefs.cassetteEnabled && !currentLM.keysToDirectlyCommit.isEmpty
    cinDirectlyCommit = cinDirectlyCommit && [.ofInputting, .ofEmpty].contains(state?.type)
    cinDirectlyCommit = cinDirectlyCommit && currentLM.keysToDirectlyCommit.contains(input.text)
    
    if cinDirectlyCommit,
       let quickPhraseKey = currentLM.cassetteQuickPhraseCommissionKey,
       quickPhraseKey == input.text {
      cinDirectlyCommit = false
    }
    
    return cinDirectlyCommit
  }
}

// MARK: - Final Blocking Strategy

/// 最终拦截策略，处理所有剩余的输入
public struct FinalBlockingStrategy: InputTriageStrategy, InputHandlerContextAccessor {
  public let name: String = "FinalBlocking"
  
  private let context: InputHandlerProtocol
  
  public init(context: InputHandlerProtocol) {
    self.context = context
  }
  
  public func handle(input: InputSignalProtocol, context: InputHandlerProtocol) -> Bool {
    guard let state = state else { return false }
    
    if state.hasComposition || !context.isComposerOrCalligrapherEmpty {
      vCLog(
        "Blocked data: charCode: \(input.charCode), keyCode: \(input.keyCode), text: \(input.text)"
      )
      context.errorCallback?("A9BFF20E")
      return true
    }
    
    return false
  }
}

// MARK: - Input Triage Strategy Manager

/// 输入分诊策略管理器，按顺序执行所有策略
public struct InputTriageStrategyManager {
  private let strategies: [InputTriageStrategy]
  
  public init(context: InputHandlerProtocol) {
    self.strategies = [
      StateTriageStrategy(context: context),
      FinalBlockingStrategy(context: context)
    ]
  }
  
  /// 按顺序执行所有策略，直到找到一个能处理输入的策略
  /// - Parameters:
  ///   - input: 输入信号
  ///   - context: 输入处理器上下文
  /// - Returns: 如果有策略成功处理了输入，返回 true；否则返回 false
  public func execute(input: InputSignalProtocol, context: InputHandlerProtocol) -> Bool {
    for strategy in strategies {
      if strategy.handle(input: input, context: context) {
        return true
      }
    }
    return false
  }
}
