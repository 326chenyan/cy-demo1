//
//  Homa_PathFinderTests.swift
//  vChewing
//

import XCTest
@testable import vChewing

class Homa_PathFinderTests: XCTestCase {

  // 空 segments 输入时返回空的 assembledSentence
  func testEmptySegmentsReturnsEmptyAssembledSentence() {
    var config = Homa.Config()
    config.segments = []
    config.keys = []
    
    var assembledSentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    
    XCTAssertTrue(assembledSentence.isEmpty, "空 segments 输入时应该返回空的 assembledSentence")
  }

  // 单节点图（一条直线路径）的正确回溯
  func testSingleNodeGraph() {
    var config = Homa.Config()
    config.keys = [.singleKey("a"), .singleKey("b")]
    
    let node1 = Homa.Node(keyArray: ["a"], grams: [
      Homa.Gram(keyArray: ["a"], current: "A", probability: -1.0)
    ])
    let node2 = Homa.Node(keyArray: ["b"], grams: [
      Homa.Gram(keyArray: ["b"], current: "B", probability: -1.0)
    ])
    
    config.segments = [
      [1: node1],
      [1: node2]
    ]
    
    var assembledSentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    
    XCTAssertEqual(assembledSentence.count, 2, "单节点图（一条直线路径）应该正确回溯出 2 个节点")
    XCTAssertEqual(assembledSentence.first?.gram.current, "A")
    XCTAssertEqual(assembledSentence.last?.gram.current, "B")
  }

  // 多分支路径中选择最高评分路径
  func testMultiBranchGraphWithHighestScore() {
    var config = Homa.Config()
    config.keys = [.singleKey("a"), .singleKey("b")]
    
    let nodeA = Homa.Node(keyArray: ["a"], grams: [
      Homa.Gram(keyArray: ["a"], current: "A", probability: -2.0)
    ])
    let nodeB = Homa.Node(keyArray: ["b"], grams: [
      Homa.Gram(keyArray: ["b"], current: "B", probability: -2.0)
    ])
    let nodeAB = Homa.Node(keyArray: ["a", "b"], grams: [
      Homa.Gram(keyArray: ["a", "b"], current: "AB", probability: -1.5)
    ])
    
    config.segments = [
      [1: nodeA, 2: nodeAB],
      [1: nodeB]
    ]
    
    var assembledSentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    
    XCTAssertEqual(assembledSentence.count, 1, "多分支路径中应该选择最高评分路径")
    XCTAssertEqual(assembledSentence.first?.gram.current, "AB")
  }

  // dp[i] 为不可达状态（ Double(Int32.min) ）时正确跳过
  func testUnreachableStateSkip() {
    var config = Homa.Config()
    config.keys = [.singleKey("a"), .singleKey("b"), .singleKey("c")]
    
    let nodeA = Homa.Node(keyArray: ["a"], grams: [
      Homa.Gram(keyArray: ["a"], current: "A", probability: -1.0)
    ])
    let nodeC = Homa.Node(keyArray: ["c"], grams: [
      Homa.Gram(keyArray: ["c"], current: "C", probability: -1.0)
    ])
    
    // config.segments count should be at least equal to config.keys.count for DP logic to run properly.
    config.segments = [
      [1: nodeA],
      [:], // Empty segment at position 1 -> dp[2] cannot be updated from dp[1] -> dp[2] remains Int32.min
      [1: nodeC] // position 2 to 3
    ]
    
    var assembledSentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    
    XCTAssertTrue(assembledSentence.isEmpty, "dp[i] 为不可达状态时应该正确跳过，最终导致 parent[3] 为 nil 从而返回空")
  }

  // 回溯构建路径时 parent[currentPos] 为 nil 的正确处理
  func testParentNilHandling() {
    var config = Homa.Config()
    config.keys = [.singleKey("a"), .singleKey("b")]
    
    let nodeA = Homa.Node(keyArray: ["a"], grams: [
      Homa.Gram(keyArray: ["a"], current: "A", probability: -1.0)
    ])
    
    config.segments = [
      [1: nodeA],
      [:]
    ]
    
    var assembledSentence: [Homa.GramInPath] = []
    Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    
    XCTAssertTrue(assembledSentence.isEmpty, "回溯构建路径时 parent[currentPos] 为 nil 时应该正确处理并终止回溯")
  }
}
