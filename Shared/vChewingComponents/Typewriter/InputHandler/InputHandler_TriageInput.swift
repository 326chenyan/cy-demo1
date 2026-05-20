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
    guard let session = session else { return false }
    var state: State { session.state }
    currentLM.syncPrefs()

    let context = TriageContext(
      session: session,
      prefs: prefs,
      currentLM: currentLM,
      currentTypingMethod: currentTypingMethod,
      errorCallback: errorCallback,
      isJISKeyboard: isJISKeyboard,
      isCompositorEmpty: isCompositorEmpty,
      isComposerOrCalligrapherEmpty: isComposerOrCalligrapherEmpty,
      assembler: assembler,
      composer: composer,
      calligrapher: calligrapher,
      strCodePointBuffer: strCodePointBuffer,
      mixedAlphanumericalBuffer: mixedAlphanumericalBuffer,
      generateStateOfInputting: { [weak self] sansReading, guarded in
        self?.generateStateOfInputting(sansReading: sansReading, guarded: guarded) ?? State.ofAbortion()
      },
      committableDisplayText: { [weak self] sansReading in
        self?.committableDisplayText(sansReading: sansReading) ?? ""
      },
      commitOverflownComposition: { [weak self] in
        self?.commitOverflownComposition ?? ""
      },
      generateArrayOfAssociates: { [weak self] pair in
        self?.generateArrayOfAssociates(withPair: pair) ?? []
      },
      commitRomanNumeral: { [weak self] session in
        self?.commitRomanNumeral(session: session) ?? false
      },
      isConsideredEmptyForNow: { [weak self] in
        self?.isConsideredEmptyForNow ?? false
      }
    )

    let pipeline = TriagePipeline(handler: self)
    return pipeline.execute(input: input, state: state, context: context)
  }
}
