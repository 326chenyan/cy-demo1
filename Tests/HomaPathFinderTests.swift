import XCTest

#if canImport(vChewing)
@testable import vChewing
#endif

final class HomaPathFinderTests: XCTestCase {
  func testEmptySegmentsReturnEmptyAssembledSentence() {
    var assembledSentence = [Homa.GramInPath](
      arrayLiteral: .init(gram: makeGram(keys: ["seed"], value: "seed", probability: 1), isExplicit: false)
    )
    let config = makeConfig(keyCount: 0, segments: [])

    _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)

    XCTAssertTrue(assembledSentence.isEmpty)
  }

  func testSinglePathGraphBuildsSentenceInBacktrackingOrder() {
    var segments = makeEmptySegments(count: 3)
    segments[0][1] = makeNode(keys: ["a"], value: "甲", probability: 1)
    segments[1][1] = makeNode(keys: ["b"], value: "乙", probability: 2)
    segments[2][1] = makeNode(keys: ["c"], value: "丙", probability: 3)

    let assembledSentence = assemble(config: makeConfig(keyCount: 3, segments: segments))

    XCTAssertEqual(assembledSentence.map(\.value), ["甲", "乙", "丙"])
    XCTAssertEqual(assembledSentence.map(\.keyArray), [["a"], ["b"], ["c"]])
  }

  func testMultiBranchGraphSelectsHighestScoringPath() {
    var segments = makeEmptySegments(count: 3)
    segments[0][1] = makeNode(keys: ["a"], value: "甲", probability: 2)
    segments[0][2] = makeNode(keys: ["a", "b"], value: "甲乙", probability: 9)
    segments[1][1] = makeNode(keys: ["b"], value: "乙", probability: 2)
    segments[2][1] = makeNode(keys: ["c"], value: "丙", probability: 1)

    let assembledSentence = assemble(config: makeConfig(keyCount: 3, segments: segments))

    XCTAssertEqual(assembledSentence.map(\.value), ["甲乙", "丙"])
    XCTAssertEqual(assembledSentence.map(\.keyArray), [["a", "b"], ["c"]])
  }

  func testUnreachableDpStateIsSkippedDuringTransition() {
    var segments = makeEmptySegments(count: 3)
    segments[0][2] = makeNode(keys: ["a", "b"], value: "甲乙", probability: 1)
    segments[1][2] = makeNode(keys: ["b", "c"], value: "乙丙", probability: 100)
    segments[2][1] = makeNode(keys: ["c"], value: "丙", probability: 1)

    let assembledSentence = assemble(config: makeConfig(keyCount: 3, segments: segments))

    XCTAssertEqual(assembledSentence.map(\.value), ["甲乙", "丙"])
    XCTAssertEqual(assembledSentence.count, 2)
  }

  func testBacktrackingStopsCleanlyWhenParentAtCurrentPositionIsNil() {
    var segments = makeEmptySegments(count: 3)
    segments[0][1] = makeNode(keys: ["a"], value: "甲", probability: 10)

    let assembledSentence = assemble(config: makeConfig(keyCount: 3, segments: segments))

    XCTAssertTrue(assembledSentence.isEmpty)
  }

  private func assemble(config: Homa.Config) -> [Homa.GramInPath] {
    var assembledSentence: [Homa.GramInPath] = []
    _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
    return assembledSentence
  }

  private func makeConfig(keyCount: Int, segments: [Homa.Segment]) -> Homa.Config {
    .init(
      keys: Array(repeating: .singleKey("key"), count: keyCount),
      segments: segments
    )
  }

  private func makeEmptySegments(count: Int) -> [Homa.Segment] {
    Array(repeating: [:], count: count)
  }

  private func makeNode(keys: [String], value: String, probability: Double) -> Homa.Node {
    .init(keyArray: keys, grams: [makeGram(keys: keys, value: value, probability: probability)])
  }

  private func makeGram(keys: [String], value: String, probability: Double) -> Homa.Gram {
    .init(keyArray: keys, current: value, probability: probability)
  }
}

extension HomaPathFinderTests {
  static let allTests = [
    ("testEmptySegmentsReturnEmptyAssembledSentence", testEmptySegmentsReturnEmptyAssembledSentence),
    ("testSinglePathGraphBuildsSentenceInBacktrackingOrder", testSinglePathGraphBuildsSentenceInBacktrackingOrder),
    ("testMultiBranchGraphSelectsHighestScoringPath", testMultiBranchGraphSelectsHighestScoringPath),
    ("testUnreachableDpStateIsSkippedDuringTransition", testUnreachableDpStateIsSkippedDuringTransition),
    ("testBacktrackingStopsCleanlyWhenParentAtCurrentPositionIsNil", testBacktrackingStopsCleanlyWhenParentAtCurrentPositionIsNil),
  ]
}
