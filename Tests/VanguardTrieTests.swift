// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import XCTest
@testable import vChewing

final class VanguardTrieTests: XCTestCase {
    typealias TNode = VanguardTrie.Trie.TNode
    typealias Entry = VanguardTrie.Trie.Entry
    typealias EntryType = VanguardTrie.Trie.EntryType
    
    // MARK: - Entry 编解码往返测试（三字段无 previous）
    
    func testEntryCodingRoundTripWithoutPrevious() throws {
        let entry = Entry(
            value: "測試值",
            typeID: .langNeutral,
            probability: 0.876,
            previous: nil
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        let decoder = JSONDecoder()
        let decodedEntry = try decoder.decode(Entry.self, from: data)
        
        XCTAssertEqual(decodedEntry.value, entry.value)
        XCTAssertEqual(decodedEntry.typeID, entry.typeID)
        XCTAssertEqual(decodedEntry.probability, entry.probability, accuracy: 0.0001)
        XCTAssertNil(decodedEntry.previous)
    }
    
    // MARK: - Entry 编解码往返测试（四字段含 previous）
    
    func testEntryCodingRoundTripWithPrevious() throws {
        let entry = Entry(
            value: "測試值",
            typeID: .langNeutral,
            probability: 0.987,
            previous: "前一個值"
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        let decoder = JSONDecoder()
        let decodedEntry = try decoder.decode(Entry.self, from: data)
        
        XCTAssertEqual(decodedEntry.value, entry.value)
        XCTAssertEqual(decodedEntry.typeID, entry.typeID)
        XCTAssertEqual(decodedEntry.probability, entry.probability, accuracy: 0.0001)
        XCTAssertEqual(decodedEntry.previous, entry.previous)
    }
    
    // MARK: - value 含 \t 字符的边界情况测试
    
    func testEntryWithTabInValue() throws {
        let valueWithTab = "值\t中間有\t製表符"
        let entry = Entry(
            value: valueWithTab,
            typeID: .langNeutral,
            probability: 0.654,
            previous: "previous\twith\ttabs"
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(entry)
        let decoder = JSONDecoder()
        let decodedEntry = try decoder.decode(Entry.self, from: data)
        
        XCTAssertEqual(decodedEntry.value, valueWithTab)
        XCTAssertEqual(decodedEntry.typeID, entry.typeID)
        XCTAssertEqual(decodedEntry.probability, entry.probability, accuracy: 0.0001)
        XCTAssertEqual(decodedEntry.previous, entry.previous)
    }
    
    // MARK: - 非法编码字符串的错误处理测试
    
    func testEntryDecodingWithInsufficientFields() {
        let invalidJSON = "\"只有兩個字段\t0\""
        let data = invalidJSON.data(using: .utf8)!
        let decoder = JSONDecoder()
        
        XCTAssertThrowsError(try decoder.decode(Entry.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
    
    func testEntryDecodingWithNonNumericProbability() {
        let invalidJSON = "\"值\t1\t不是數字\""
        let data = invalidJSON.data(using: .utf8)!
        let decoder = JSONDecoder()
        
        XCTAssertThrowsError(try decoder.decode(Entry.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
    
    func testEntryDecodingWithNonNumericTypeID() {
        let invalidJSON = "\"值\t不是數字\t0.5\""
        let data = invalidJSON.data(using: .utf8)!
        let decoder = JSONDecoder()
        
        XCTAssertThrowsError(try decoder.decode(Entry.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
    
    func testEntryDecodingWithPreviousButNoProbability() {
        let invalidJSON = "\"值\t1\tprevious但沒有機率\""
        let data = invalidJSON.data(using: .utf8)!
        let decoder = JSONDecoder()
        
        XCTAssertThrowsError(try decoder.decode(Entry.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
    
    // MARK: - TNode 的 Hashable 一致性测试
    
    func testTNodeHashableConsistency() {
        let node1 = TNode(id: 1, entries: [
            Entry(value: "值1", typeID: .langNeutral, probability: 0.1, previous: nil)
        ], readingKey: "key1")
        
        let node2 = TNode(id: 1, entries: [
            Entry(value: "值1", typeID: .langNeutral, probability: 0.1, previous: nil)
        ], readingKey: "key1")
        
        let node3 = TNode(id: 2, entries: [
            Entry(value: "值2", typeID: .langNeutral, probability: 0.2, previous: nil)
        ], readingKey: "key2")
        
        // Test == consistency
        XCTAssertEqual(node1, node2)
        XCTAssertNotEqual(node1, node3)
        
        // Test hashValue consistency
        XCTAssertEqual(node1.hashValue, node2.hashValue)
        XCTAssertNotEqual(node1.hashValue, node3.hashValue)
        
        // Test that hash(into:) produces consistent results
        var hasher1 = Hasher()
        node1.hash(into: &hasher1)
        var hasher2 = Hasher()
        node2.hash(into: &hasher2)
        var hasher3 = Hasher()
        node3.hash(into: &hasher3)
        
        XCTAssertEqual(hasher1.finalize(), hasher2.finalize())
        XCTAssertNotEqual(hasher1.finalize(), hasher3.finalize())
    }
    
    func testTNodeInSet() {
        let node1 = TNode(id: 1, entries: [
            Entry(value: "值1", typeID: .langNeutral, probability: 0.1, previous: nil)
        ], readingKey: "key1")
        
        let node2 = TNode(id: 1, entries: [
            Entry(value: "值1", typeID: .langNeutral, probability: 0.1, previous: nil)
        ], readingKey: "key1")
        
        let node3 = TNode(id: 2, entries: [
            Entry(value: "值2", typeID: .langNeutral, probability: 0.2, previous: nil)
        ], readingKey: "key2")
        
        var set = Set<TNode>()
        set.insert(node1)
        XCTAssertTrue(set.contains(node2))
        XCTAssertFalse(set.contains(node3))
        
        set.insert(node2)
        XCTAssertEqual(set.count, 1)
        
        set.insert(node3)
        XCTAssertEqual(set.count, 2)
    }
}
