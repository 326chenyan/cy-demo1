// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

enum TriageResult {
  case handled(Bool)
  case passToNext
  case recurseWithEmptyState

  var shouldReturn: Bool {
    switch self {
    case .handled(let value): return true
    case .passToNext: return false
    case .recurseWithEmptyState: return true
    }
  }

  var returnValue: Bool {
    switch self {
    case .handled(let value): return value
    case .recurseWithEmptyState: return true
    case .passToNext: fatalError("Cannot extract returnValue from passToNext")
    }
  }
}

protocol TriageHandler {
  func handle(
    input: InputSignalProtocol,
    state: State,
    context: TriageContext
  ) -> TriageResult
}

struct TriageContext {
  let session: Session
  let prefs: PrefMgrProtocol
  let currentLM: LMAssembly.LMInstantiator
  let currentTypingMethod: TypingMethod
  let errorCallback: ((String) -> ())?
  let isJISKeyboard: (() -> Bool)?
  let isCompositorEmpty: Bool
  let isComposerOrCalligrapherEmpty: Bool
  let assembler: Homa.Assembler
  let composer: Tekkon.Composer
  let calligrapher: String
  let strCodePointBuffer: String
  let mixedAlphanumericalBuffer: String

  func generateStateOfInputting(sansReading: Bool, guarded: Bool) -> State
  func committableDisplayText(sansReading: Bool) -> String
  func commitOverflownComposition() -> String
  func generateArrayOfAssociates(withPair: KeyValuePaired) -> [KeyValuePaired]
  func commitRomanNumeral(session: Session) -> Bool
  func isConsideredEmptyForNow() -> Bool
}
