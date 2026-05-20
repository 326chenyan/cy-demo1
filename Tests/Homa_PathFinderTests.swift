import XCTest
@testable import vChewing

final class Homa_PathFinderTests: XCTestCase {

    func testEmptySegmentsInput() {
        var config = Homa.Config()
        config.keys = []
        config.segments = []
        var assembledSentence: [Homa.GramInPath] = []
        
        Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertTrue(assembledSentence.isEmpty)
    }

    func testSingleNodeGraphCorrectBacktracking() {
        var config = Homa.Config()
        config.keys = [.singleKey("A")]
        
        let gram = Homa.Gram(keyArray: ["A"], current: "ValueA", probability: 1.0)
        let node = Homa.Node(keyArray: ["A"], grams: [gram])
        config.segments = [[1: node]]
        
        var assembledSentence: [Homa.GramInPath] = []
        Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertEqual(assembledSentence.count, 1)
        XCTAssertEqual(assembledSentence.first?.gram.current, "ValueA")
    }

    func testMultiBranchPathSelectingHighestScore() {
        var config = Homa.Config()
        config.keys = [.singleKey("A"), .singleKey("B")]
        
        // Path 1: 1-length node A + 1-length node B
        let gramA = Homa.Gram(keyArray: ["A"], current: "ValA", probability: 1.0)
        let nodeA = Homa.Node(keyArray: ["A"], grams: [gramA])
        
        let gramB = Homa.Gram(keyArray: ["B"], current: "ValB", probability: 2.0)
        let nodeB = Homa.Node(keyArray: ["B"], grams: [gramB])
        
        // Path 2: 2-length node AB
        let gramAB = Homa.Gram(keyArray: ["A", "B"], current: "ValAB", probability: 5.0)
        let nodeAB = Homa.Node(keyArray: ["A", "B"], grams: [gramAB])
        
        config.segments = [
            [1: nodeA, 2: nodeAB], // Position 0
            [1: nodeB]             // Position 1
        ]
        
        var assembledSentence: [Homa.GramInPath] = []
        Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        // Because 5.0 (Path 2) > 1.0 + 2.0 (Path 1), Path 2 should be selected.
        XCTAssertEqual(assembledSentence.count, 1)
        XCTAssertEqual(assembledSentence.first?.gram.current, "ValAB")
    }

    func testUnreachableStateCorrectlySkipped() {
        var config = Homa.Config()
        config.keys = [.singleKey("A"), .singleKey("B"), .singleKey("C")]
        
        // Path starting at pos 0 only reaches pos 1.
        let gramA = Homa.Gram(keyArray: ["A"], current: "ValA", probability: 1.0)
        let nodeA = Homa.Node(keyArray: ["A"], grams: [gramA])
        
        // Pos 1 is empty, so pos 2 is unreachable from pos 1.
        // Pos 2 has a node, but it shouldn't be processed because dp[2] is Int32.min.
        let gramC = Homa.Gram(keyArray: ["C"], current: "ValC", probability: 1.0)
        let nodeC = Homa.Node(keyArray: ["C"], grams: [gramC])
        
        config.segments = [
            [1: nodeA], // Pos 0
            [:],        // Pos 1 (broken path)
            [1: nodeC]  // Pos 2
        ]
        
        var assembledSentence: [Homa.GramInPath] = []
        Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        // Since the path cannot reach the end (pos 3), backtracking from currentPos=3 will stop immediately.
        XCTAssertTrue(assembledSentence.isEmpty)
    }

    func testCorrectHandlingOfNilParent() {
        var config = Homa.Config()
        config.keys = [.singleKey("A"), .singleKey("B")]
        
        // Provide a graph where the end (pos 2) is unreachable
        let gramA = Homa.Gram(keyArray: ["A"], current: "ValA", probability: 1.0)
        let nodeA = Homa.Node(keyArray: ["A"], grams: [gramA])
        
        config.segments = [
            [1: nodeA], // Pos 0
            [:]         // Pos 1 (no node to reach pos 2)
        ]
        
        var assembledSentence: [Homa.GramInPath] = []
        Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        // parent[2] will be nil. The backtracking while loop `guard let parentInfo = parent[currentPos] else { break }` should handle this and result in an empty array or partial depending on implementation.
        // Based on implementation, resultReversed will be empty, so assembledSentence remains empty.
        XCTAssertTrue(assembledSentence.isEmpty)
    }
}
