import XCTest
@testable import Homa

final class Homa_PathFinderTests: XCTestCase {
    // MARK: - Helper Methods
    
    /// Helper to create a Gram with given properties
    private func makeGram(
        keyArray: [String] = ["a"],
        current: String = "A",
        probability: Double = 0.0
    ) -> Homa.Gram {
        return Homa.Gram(
            keyArray: keyArray,
            current: current,
            probability: probability
        )
    }
    
    /// Helper to create a Node with given properties
    private func makeNode(
        keyArray: [String] = ["a"],
        grams: [Homa.Gram],
        overridingScore: Double = 0.0
    ) -> Homa.Node {
        let node = Homa.Node(keyArray: keyArray, grams: grams)
        node.overridingScore = overridingScore
        return node
    }
    
    /// Helper to create a Config with given segments and keys
    private func makeConfig(
        keys: [Homa.PossibleKey] = [],
        segments: [Homa.Segment] = []
    ) -> Homa.Config {
        var config = Homa.Config()
        config.keys = keys
        config.segments = segments
        return config
    }
    
    // MARK: - Test Cases
    
    /// Test 1: Empty segments input returns empty assembledSentence
    func testEmptySegmentsReturnsEmptyAssembledSentence() {
        let config = makeConfig(segments: [])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertTrue(assembledSentence.isEmpty, "Empty segments should result in empty assembled sentence")
    }
    
    /// Test 2: Single node graph (straight path) correctly backtracked
    func testSingleNodeGraphCorrectlyBacktracked() {
        let gramA = makeGram(keyArray: ["a"], current: "A", probability: 1.0)
        let gramB = makeGram(keyArray: ["b"], current: "B", probability: 1.0)
        let node1 = makeNode(keyArray: ["a"], grams: [gramA])
        let node2 = makeNode(keyArray: ["b"], grams: [gramB])
        
        var segment1 = Homa.Segment()
        segment1[1] = node1
        
        var segment2 = Homa.Segment()
        segment2[1] = node2
        
        let keys: [Homa.PossibleKey] = [.singleKey("a"), .singleKey("b")]
        let config = makeConfig(keys: keys, segments: [segment1, segment2])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertEqual(assembledSentence.count, 2, "Should have 2 elements in assembled sentence")
        XCTAssertEqual(assembledSentence[0].value, "A", "First element should be 'A'")
        XCTAssertEqual(assembledSentence[1].value, "B", "Second element should be 'B'")
    }
    
    /// Test 3: Multi-branch path selects the highest score path
    func testMultiBranchPathSelectsHighestScore() {
        let gramA = makeGram(keyArray: ["a"], current: "A", probability: 0.1)
        let gramB = makeGram(keyArray: ["b"], current: "B", probability: 0.1)
        let gramAB = makeGram(keyArray: ["a", "b"], current: "AB", probability: 0.9)
        
        let nodeA = makeNode(keyArray: ["a"], grams: [gramA])
        let nodeB = makeNode(keyArray: ["b"], grams: [gramB])
        let nodeAB = makeNode(keyArray: ["a", "b"], grams: [gramAB])
        
        var segment1 = Homa.Segment()
        segment1[1] = nodeA
        segment1[2] = nodeAB
        
        var segment2 = Homa.Segment()
        segment2[1] = nodeB
        
        let keys: [Homa.PossibleKey] = [.singleKey("a"), .singleKey("b")]
        let config = makeConfig(keys: keys, segments: [segment1, segment2])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertEqual(assembledSentence.count, 1, "Should select the single AB path with higher score")
        XCTAssertEqual(assembledSentence[0].value, "AB", "Selected path should be 'AB'")
    }
    
    /// Test 4: dp[i] is unreachable (Double(Int32.min)) - correctly skipped
    func testUnreachableDPiCorrectlySkipped() {
        let gramA = makeGram(keyArray: ["a"], current: "A", probability: 1.0)
        let gramC = makeGram(keyArray: ["c"], current: "C", probability: 1.0)
        let gramD = makeGram(keyArray: ["d"], current: "D", probability: 1.0)
        
        let nodeA = makeNode(keyArray: ["a"], grams: [gramA])
        let nodeC = makeNode(keyArray: ["c"], grams: [gramC])
        let nodeD = makeNode(keyArray: ["d"], grams: [gramD])
        
        var segment1 = Homa.Segment()
        segment1[1] = nodeA
        
        var segment2 = Homa.Segment()
        // No node here - position 2 will be unreachable
        
        var segment3 = Homa.Segment()
        segment3[1] = nodeC
        
        var segment4 = Homa.Segment()
        segment4[1] = nodeD
        
        let keys: [Homa.PossibleKey] = [.singleKey("a"), .singleKey("b"), .singleKey("c"), .singleKey("d")]
        let config = makeConfig(keys: keys, segments: [segment1, segment2, segment3, segment4])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        // Since there's a gap at position 2, the path will only reach position 1
        XCTAssertEqual(assembledSentence.count, 1, "Should only have one element from the reachable part")
        XCTAssertEqual(assembledSentence[0].value, "A", "First element should be 'A'")
    }
    
    /// Test 5: Backtracking handles case where parent[currentPos] is nil
    func testBacktrackingHandlesNilParentAtCurrentPos() {
        let gramA = makeGram(keyArray: ["a"], current: "A", probability: 1.0)
        let gramB = makeGram(keyArray: ["b"], current: "B", probability: 1.0)
        
        let nodeA = makeNode(keyArray: ["a"], grams: [gramA])
        
        var segment1 = Homa.Segment()
        segment1[1] = nodeA
        
        var segment2 = Homa.Segment()
        // No node at segment 2, length 1 - so position 2 will have no parent
        
        let keys: [Homa.PossibleKey] = [.singleKey("a"), .singleKey("b")]
        let config = makeConfig(keys: keys, segments: [segment1, segment2])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        XCTAssertEqual(assembledSentence.count, 1, "Should have only one element")
        XCTAssertEqual(assembledSentence[0].value, "A", "Should have 'A' as the only element")
    }
    
    /// Test 6: More complex multi-branch scenario with various path options
    func testComplexMultiBranchScenario() {
        let gramA = makeGram(keyArray: ["a"], current: "A", probability: 0.2)
        let gramB = makeGram(keyArray: ["b"], current: "B", probability: 0.3)
        let gramC = makeGram(keyArray: ["c"], current: "C", probability: 0.1)
        let gramBC = makeGram(keyArray: ["b", "c"], current: "BC", probability: 0.8)
        let gramAB = makeGram(keyArray: ["a", "b"], current: "AB", probability: 0.5)
        
        let nodeA = makeNode(keyArray: ["a"], grams: [gramA])
        let nodeB = makeNode(keyArray: ["b"], grams: [gramB])
        let nodeC = makeNode(keyArray: ["c"], grams: [gramC])
        let nodeBC = makeNode(keyArray: ["b", "c"], grams: [gramBC])
        let nodeAB = makeNode(keyArray: ["a", "b"], grams: [gramAB])
        
        var segment1 = Homa.Segment()
        segment1[1] = nodeA
        segment1[2] = nodeAB
        
        var segment2 = Homa.Segment()
        segment2[1] = nodeB
        segment2[2] = nodeBC
        
        var segment3 = Homa.Segment()
        segment3[1] = nodeC
        
        let keys: [Homa.PossibleKey] = [.singleKey("a"), .singleKey("b"), .singleKey("c")]
        let config = makeConfig(keys: keys, segments: [segment1, segment2, segment3])
        var assembledSentence: [Homa.GramInPath] = []
        
        _ = Homa.PathFinder(config: config, assembledSentence: &assembledSentence)
        
        // The optimal path should be A -> BC (total score 0.2 + 0.8 = 1.0) 
        // or AB -> C (0.5 + 0.1 = 0.6), or A -> B -> C (0.2 + 0.3 + 0.1 = 0.6)
        // So the first option is the best
        XCTAssertEqual(assembledSentence.count, 2, "Should have 2 elements: A and BC")
        XCTAssertEqual(assembledSentence[0].value, "A", "First element should be 'A'")
        XCTAssertEqual(assembledSentence[1].value, "BC", "Second element should be 'BC'")
    }
}
