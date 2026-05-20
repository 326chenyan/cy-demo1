// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

@testable import vChewing
import XCTest

final class Homa_PathFinderTests: XCTestCase {

  // MARK: - 輔助方法

  private func makeGram(
    keyArray: [String],
    current: String,
    probability: Double
  ) -> Homa.Gram {
    Homa.Gram(keyArray: keyArray, current: current, probability: probability)
  }

  private func makeNode(
    keyArray: [String],
    grams: [Homa.Gram]
  ) -> Homa.Node {
    Homa.Node(keyArray: keyArray, grams: grams)
  }

  // MARK: - 測項 1：空 segments 輸入時返回空的 assembledSentence

  func testEmptySegmentsReturnsEmptyAssembledSentence() {
    var sentence: [Homa.GramInPath] = [
      .init(
        gram: makeGram(keyArray: ["x"], current: "X", probability: 1),
        isExplicit: false
      )
    ]

    let config = Homa.Config(keys: [.singleKey("a")], segments: [])

    Homa.PathFinder(config: config, assembledSentence: &sentence)

    XCTAssertTrue(
      sentence.isEmpty,
      "空 segments 應使 assembledSentence 為空陣列"
    )
  }

  // MARK: - 測項 2：單節點圖（一條直線路徑）的正確回溯

  func testSingleNodeGraphCorrectBacktrack() {
    let gramA = makeGram(keyArray: ["a"], current: "A", probability: 10)
    let gramB = makeGram(keyArray: ["b"], current: "B", probability: 10)
    let gramC = makeGram(keyArray: ["c"], current: "C", probability: 10)

    let config = Homa.Config(
      keys: [
        .singleKey("a"),
        .singleKey("b"),
        .singleKey("c"),
      ],
      segments: [
        [1: makeNode(keyArray: ["a"], grams: [gramA])],
        [1: makeNode(keyArray: ["b"], grams: [gramB])],
        [1: makeNode(keyArray: ["c"], grams: [gramC])],
      ]
    )

    var sentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &sentence)

    XCTAssertEqual(sentence.count, 3, "直線路徑應回溯出 3 個節點")
    XCTAssertEqual(sentence[0].value, "A")
    XCTAssertEqual(sentence[1].value, "B")
    XCTAssertEqual(sentence[2].value, "C")
  }

  // MARK: - 測項 3：多分支路徑中選擇最高評分路徑

  func testMultiBranchSelectsHighestScoringPath() {
    let gramA = makeGram(keyArray: ["a"], current: "A", probability: 5)
    let gramAB = makeGram(keyArray: ["a", "b"], current: "AB", probability: 3)
    let gramB = makeGram(keyArray: ["b"], current: "B", probability: 5)
    let gramBC = makeGram(
      keyArray: ["b", "c"], current: "BC", probability: 100)
    let gramC = makeGram(keyArray: ["c"], current: "C", probability: 5)

    let config = Homa.Config(
      keys: [
        .singleKey("a"),
        .singleKey("b"),
        .singleKey("c"),
      ],
      segments: [
        [
          1: makeNode(keyArray: ["a"], grams: [gramA]),
          2: makeNode(keyArray: ["a", "b"], grams: [gramAB]),
        ],
        [
          1: makeNode(keyArray: ["b"], grams: [gramB]),
          2: makeNode(keyArray: ["b", "c"], grams: [gramBC]),
        ],
        [
          1: makeNode(keyArray: ["c"], grams: [gramC]),
        ],
      ]
    )

    var sentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &sentence)

    // 最佳路徑為 A(5) + BC(100) = 105
    XCTAssertEqual(sentence.count, 2, "最優路徑應有 2 個節點")
    XCTAssertEqual(sentence[0].value, "A")
    XCTAssertEqual(sentence[1].value, "BC")
  }

  // MARK: - 測項 4：dp[i] 為不可達狀態（Double(Int32.min)）時正確跳過

  func testUnreachableDPStateIsSkipped() {
    let gramAB = makeGram(
      keyArray: ["a", "b"], current: "AB", probability: 10)
    let gramB = makeGram(keyArray: ["b"], current: "B", probability: 5)
    let gramC = makeGram(keyArray: ["c"], current: "C", probability: 5)

    let config = Homa.Config(
      keys: [
        .singleKey("a"),
        .singleKey("b"),
        .singleKey("c"),
      ],
      segments: [
        [
          2: makeNode(keyArray: ["a", "b"], grams: [gramAB]),
        ],
        [
          1: makeNode(keyArray: ["b"], grams: [gramB]),
        ],
        [
          1: makeNode(keyArray: ["c"], grams: [gramC]),
        ],
      ]
    )

    var sentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &sentence)

    // 位置 0 → 跳兩格到位置 2（AB，分數 10）
    // 位置 1 → dp[1] = Double(Int32.min)，被跳過
    // 位置 2 → C（分數 5），總分 15
    // 最終路徑：AB + C
    XCTAssertEqual(sentence.count, 2, "不可達位置被跳過後仍能正確組句")
    XCTAssertEqual(sentence[0].value, "AB")
    XCTAssertEqual(sentence[1].value, "C")
  }

  // MARK: - 測項 5：回溯構建路徑時 parent[currentPos] 為 nil 的正確處理

  func testNilParentInBacktrackIsHandled() {
    let gramA = makeGram(keyArray: ["a"], current: "A", probability: 5)

    let config = Homa.Config(
      keys: [
        .singleKey("a"),
        .singleKey("b"),
      ],
      segments: [
        [
          1: makeNode(keyArray: ["a"], grams: [gramA]),
        ],
        [:],
      ]
    )

    var sentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &sentence)

    // 位置 0 → A，到達位置 1，dp[1]=5
    // 位置 1 → segments[1]為空，無法到達位置 2，dp[2]=Double(Int32.min)
    // 回溯：currentPos=2，parent[2] 為 nil → break
    // resultReversed 為空，不賦值，assembledSentence 保持空
    XCTAssertTrue(
      sentence.isEmpty,
      "parent[currentPos] 為 nil 時應安全退出，assembledSentence 為空"
    )
  }
}