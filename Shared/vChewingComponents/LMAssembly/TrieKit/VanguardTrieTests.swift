import XCTest
// If testing within the app target, you may need to adjust the import or remove it if the file is in the same module.
// @testable import vChewing

final class VanguardTrieTests: XCTestCase {

    func testValid3FieldEncoding() throws {
        // 合法三字段编码（无 previous ）的编解码往返
        let entry = VanguardTrie.Trie.Entry(
            value: "test",
            typeID: .langNeutral,
            probability: -4.5,
            previous: nil
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(VanguardTrie.Trie.Entry.self, from: data)
        
        XCTAssertEqual(decoded.value, "test")
        XCTAssertEqual(decoded.typeID, .langNeutral)
        XCTAssertEqual(decoded.probability, -4.5)
        XCTAssertNil(decoded.previous)
    }

    func testValid4FieldEncoding() throws {
        // 合法四字段编码（含 previous ）的编解码往返
        let entry = VanguardTrie.Trie.Entry(
            value: "test",
            typeID: .langNeutral,
            probability: -4.5,
            previous: "prev"
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(VanguardTrie.Trie.Entry.self, from: data)
        
        XCTAssertEqual(decoded.value, "test")
        XCTAssertEqual(decoded.typeID, .langNeutral)
        XCTAssertEqual(decoded.probability, -4.5)
        XCTAssertEqual(decoded.previous, "prev")
    }

    func testValueContainingTab() throws {
        // value 本身包含 \t 字符的边界情况
        let entry = VanguardTrie.Trie.Entry(
            value: "test\tvalue\twith\ttabs",
            typeID: .langNeutral,
            probability: -4.5,
            previous: "prev"
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(VanguardTrie.Trie.Entry.self, from: data)
        
        XCTAssertEqual(decoded.value, "test\tvalue\twith\ttabs")
        XCTAssertEqual(decoded.typeID, .langNeutral)
        XCTAssertEqual(decoded.probability, -4.5)
        XCTAssertEqual(decoded.previous, "prev")
    }

    func testInvalidEncodingMissingFields() throws {
        // 非法编码字符串的错误处理：字段不足（少于 3 个字段）
        let invalidString = "value\t1"
        let data = try JSONEncoder().encode(invalidString)
        
        XCTAssertThrowsError(try JSONDecoder().decode(VanguardTrie.Trie.Entry.self, from: data)) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                XCTFail("Expected dataCorrupted error, got \(error)")
                return
            }
            XCTAssertTrue(context.debugDescription.contains("Can't parse the following contents into an Entry"))
        }
    }

    func testInvalidEncodingProbabilityNotNumber() throws {
        // 非法编码字符串的错误处理：概率值非数字
        // 为了触发概率值非数字的错误，必须提供 4 个字段（让解析器认为倒数第二个是 probability，倒数第一个是 previous）
        // 比如 "value\t1\tnotANumber\tprev"
        // 解析时：
        // popLast() -> "prev" (无法解析为 Double，被当作 previous)
        // 再次 popLast() -> "notANumber" (无法解析为 Double，触发 throw decodingError)
        let invalidString = "value\t1\tnotANumber\tprev"
        let data = try JSONEncoder().encode(invalidString)
        
        XCTAssertThrowsError(try JSONDecoder().decode(VanguardTrie.Trie.Entry.self, from: data)) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                XCTFail("Expected dataCorrupted error, got \(error)")
                return
            }
            XCTAssertTrue(context.debugDescription.contains("Can't parse the following contents into an Entry"))
        }
    }
    
    func testInvalidEncodingTypeIDNotNumber() throws {
        // 非法编码字符串的错误处理：TypeID 无法解析为数字
        // 比如 "value\tnotInt\t-4.5"
        // 解析时：
        // popLast() -> "-4.5" (解析为 Double probability)
        // 再次 popLast() -> "notInt" (无法解析为 Int32 TypeID)
        let invalidString = "value\tnotInt\t-4.5"
        let data = try JSONEncoder().encode(invalidString)
        
        XCTAssertThrowsError(try JSONDecoder().decode(VanguardTrie.Trie.Entry.self, from: data)) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                XCTFail("Expected dataCorrupted error, got \(error)")
                return
            }
            XCTAssertTrue(context.debugDescription.contains("Can't parse the following contents into an Entry"))
        }
    }

    func testTNodeHashableConsistency() {
        // TNode 的 Hashable 一致性（ hashValue 相等与 == 一致）
        let entry1 = VanguardTrie.Trie.Entry(
            value: "test",
            typeID: .langNeutral,
            probability: -1.0,
            previous: nil
        )
        let node1 = VanguardTrie.Trie.TNode(id: 1, entries: [entry1], readingKey: "key1")
        node1.children = ["a": 2]
        
        let entry2 = VanguardTrie.Trie.Entry(
            value: "test",
            typeID: .langNeutral,
            probability: -1.0,
            previous: nil
        )
        let node2 = VanguardTrie.Trie.TNode(id: 1, entries: [entry2], readingKey: "key1")
        node2.children = ["a": 2]
        
        // 验证 ==
        XCTAssertTrue(node1 == node2)
        // 验证 hashValue 相等
        XCTAssertEqual(node1.hashValue, node2.hashValue)
        
        // 验证 Set 去重行为
        var nodeSet = Set<VanguardTrie.Trie.TNode>()
        nodeSet.insert(node1)
        
        let (inserted, _) = nodeSet.insert(node2)
        XCTAssertFalse(inserted, "Node should not be inserted again because it is equal to an existing node")
        XCTAssertEqual(nodeSet.count, 1)
        
        // 验证改变内容后 hashValue 和 == 不再一致（或者说不再相等）
        let node3 = VanguardTrie.Trie.TNode(id: 2, entries: [entry1], readingKey: "key1")
        XCTAssertNotEqual(node1, node3)
        // 一般情况下 hashValue 也会不同（尽管可能碰撞，但在测试中 id 不同大概率不同）
        XCTAssertNotEqual(node1.hashValue, node3.hashValue)
    }
}
