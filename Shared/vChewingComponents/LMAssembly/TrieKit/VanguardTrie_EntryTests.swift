// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import XCTest

final class VanguardTrieEntryTests: XCTestCase {

  // MARK: - Helpers

  private func encodeToRawString(_ entry: VanguardTrie.Trie.Entry) throws -> String {
    let encoder = JSONEncoder()
    let data = try encoder.encode(entry)
    return try JSONDecoder().decode(String.self, from: data)
  }

  private func decodeFromRawString(_ raw: String) throws -> VanguardTrie.Trie.Entry {
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(raw)
    let decoder = JSONDecoder()
    return try decoder.decode(VanguardTrie.Trie.Entry.self, from: jsonData)
  }

  // MARK: - 合法三字段编码（无 previous）的编解码往返

  func testRoundtripThreeFieldsNoPrevious() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "你好",
      typeID: .langNeutral,
      probability: 0.75,
      previous: nil
    )

    let raw = try encodeToRawString(original)

    let components = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(components.count, 3, "三字段编码应产生恰好 3 个 \t 分隔的字段")
    XCTAssertEqual(components[0], "你好")
    XCTAssertEqual(components[1], String(VanguardTrie.Trie.EntryType.langNeutral.rawValue))
    XCTAssertEqual(Double(components[2]), 0.75)

    let decoded = try decodeFromRawString(raw)
    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, original.probability, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  // MARK: - 合法四字段编码（含 previous）的编解码往返

  func testRoundtripFourFieldsWithPrevious() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "世界",
      typeID: .langNeutral,
      probability: 0.42,
      previous: "前綴"
    )

    let raw = try encodeToRawString(original)

    let components = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(components.count, 4, "四字段编码应产生恰好 4 个 \t 分隔的字段")
    XCTAssertEqual(components[0], "世界")
    XCTAssertEqual(components[1], String(VanguardTrie.Trie.EntryType.langNeutral.rawValue))
    XCTAssertEqual(Double(components[2]), 0.42)
    XCTAssertEqual(components[3], "前綴")

    let decoded = try decodeFromRawString(raw)
    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, original.probability, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, original.previous)
  }

  // MARK: - value 本身包含 \t 字符的边界情况

  func testRoundtripValueContainingTabCharacter() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "he\tllo\tworld",
      typeID: .langNeutral,
      probability: 0.99,
      previous: nil
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, original.probability, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testRoundtripValueContainingTabWithPrevious() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "a\tb\tc",
      typeID: .langNeutral,
      probability: 0.5,
      previous: "prev"
    )

    let raw = try encodeToRawString(original)

    let components = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(components.count, 6)

    let decoded = try decodeFromRawString(raw)
    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, original.probability, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, original.previous)
  }

  func testDecodeFailsWhenPreviousContainsTabs() {
    let original = VanguardTrie.Trie.Entry(
      value: "val\twith\ttab",
      typeID: .langNeutral,
      probability: 0.123,
      previous: "prev\twith\ttab"
    )

    let raw = try! encodeToRawString(original)

    XCTAssertThrowsError(try decodeFromRawString(raw)) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testRoundtripValueEmpty() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "",
      typeID: .langNeutral,
      probability: 1.0,
      previous: nil
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, "")
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, 1.0, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testRoundtripValueEmptyPreviousEmpty() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "",
      typeID: .langNeutral,
      probability: 0.0,
      previous: ""
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, "")
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, 0.0, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, "")
  }

  // MARK: - 非法编码字符串的错误处理

  func testDecodeFailsWithInsufficientFieldsOneComponent() {
    XCTAssertThrowsError(try decodeFromRawString("hello")) { error in
      guard case DecodingError.dataCorrupted(let context) = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
      XCTAssertTrue(context.debugDescription.contains("Can't parse"),
                    "错误信息应包含 'Can't parse'")
    }
  }

  func testDecodeFailsWithInsufficientFieldsTwoComponents() {
    XCTAssertThrowsError(try decodeFromRawString("hello\t1")) { error in
      guard case DecodingError.dataCorrupted(let context) = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
      XCTAssertTrue(context.debugDescription.contains("Can't parse"),
                    "错误信息应包含 'Can't parse'")
    }
  }

  func testDecodeFailsWithNonNumericTypeID() {
    XCTAssertThrowsError(try decodeFromRawString("hello\tnotanumber\t0.5")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testDecodeFailsWithNonNumericProbabilityInThreeFieldString() {
    XCTAssertThrowsError(try decodeFromRawString("1\thello\tabc")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testDecodeFailsWithNonNumericProbabilityInFourFieldString() {
    XCTAssertThrowsError(try decodeFromRawString("hello\t1\tabc\tdef")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testDecodeFailsWithPreviousLikeValueButNoValidProbability() {
    XCTAssertThrowsError(try decodeFromRawString("hello\t1\tnotprob\talsonotprob")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testDecodeFailsWithEmptyString() {
    XCTAssertThrowsError(try decodeFromRawString("")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testDecodeFailsWithJustTabs() {
    XCTAssertThrowsError(try decodeFromRawString("\t\t")) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testRoundtripProbabilityIsWholeNumber() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "測試",
      typeID: .langNeutral,
      probability: 3.0,
      previous: nil
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.probability, 3.0, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testRoundtripProbabilityIsNegative() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "負數",
      typeID: .langNeutral,
      probability: -7.25,
      previous: nil
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.probability, -7.25, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testRoundtripProbabilityInScientificNotation() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "科學記號",
      typeID: .langNeutral,
      probability: 1.5e-3,
      previous: nil
    )

    let raw = try encodeToRawString(original)

    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.probability, 0.0015, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  // MARK: - previous 字段可被解析为数值的边界情况

  func testDecodeFailsWhenPreviousLooksLikeNumber() {
    let original = VanguardTrie.Trie.Entry(
      value: "key",
      typeID: .langNeutral,
      probability: 0.5,
      previous: "123"
    )

    let raw = try! encodeToRawString(original)

    let components = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(components.count, 4)
    XCTAssertEqual(components[3], "123")

    XCTAssertThrowsError(try decodeFromRawString(raw)) { error in
      guard case DecodingError.dataCorrupted = error else {
        XCTFail("预期 DecodingError.dataCorrupted，得到 \(error)")
        return
      }
    }
  }

  func testRoundtripPreviousIsNonNumericString() throws {
    let original = VanguardTrie.Trie.Entry(
      value: "key",
      typeID: .langNeutral,
      probability: 0.5,
      previous: "hello"
    )

    let raw = try encodeToRawString(original)
    let decoded = try decodeFromRawString(raw)

    XCTAssertEqual(decoded.value, original.value)
    XCTAssertEqual(decoded.typeID, original.typeID)
    XCTAssertEqual(decoded.probability, original.probability, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, original.previous)
  }

  // MARK: - TNode 的 Hashable 一致性（hashValue 相等与 == 一致）

  func testTNodeHashableConsistencyEquals() {
    let entry = VanguardTrie.Trie.Entry(
      value: "test",
      typeID: .langNeutral,
      probability: 1.0,
      previous: nil
    )

    let nodeA = VanguardTrie.Trie.TNode(
      id: 42,
      entries: [entry],
      readingKey: "ㄘㄜˋㄕˋ"
    )
    var nodeB = VanguardTrie.Trie.TNode(
      id: 42,
      entries: [entry],
      readingKey: "ㄘㄜˋㄕˋ"
    )

    nodeA.children = ["key1": 100, "key2": 200]
    nodeB.children = ["key1": 100, "key2": 200]

    XCTAssertEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertEqual(nodeA, nodeB)
  }

  func testTNodeHashableConsistencyDifferByID() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 2, entries: [], readingKey: "key")

    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashableConsistencyDifferByEntries() {
    let entryA = VanguardTrie.Trie.Entry(
      value: "A", typeID: .langNeutral, probability: 1.0, previous: nil
    )
    let entryB = VanguardTrie.Trie.Entry(
      value: "B", typeID: .langNeutral, probability: 1.0, previous: nil
    )

    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [entryA], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [entryB], readingKey: "key")

    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashableConsistencyDifferByReadingKey() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyA")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyB")

    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashableConsistencyDifferByChildren() {
    var nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    var nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")

    nodeA.children = ["a": 10]
    nodeB.children = ["b": 20]

    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashableConsistencySetUsage() {
    let entry = VanguardTrie.Trie.Entry(
      value: "dup", typeID: .langNeutral, probability: 0.5, previous: nil
    )

    var node1 = VanguardTrie.Trie.TNode(id: 5, entries: [entry], readingKey: "dup")
    node1.children = ["c": 1]

    var node2 = VanguardTrie.Trie.TNode(id: 5, entries: [entry], readingKey: "dup")
    node2.children = ["c": 1]

    var node3 = VanguardTrie.Trie.TNode(id: 99, entries: [], readingKey: "other")

    let set = Set([node1, node2, node3])

    XCTAssertEqual(set.count, 2, "Set 应去重相等的节点，保留两个不同节点")
    XCTAssertTrue(set.contains(node1))
    XCTAssertTrue(set.contains(node2))
    XCTAssertTrue(set.contains(node3))
  }

  // MARK: - Entry 的 Hashable 一致性

  func testEntryHashableConsistencyEquals() {
    let entryA = VanguardTrie.Trie.Entry(
      value: "same", typeID: .langNeutral, probability: 0.5, previous: nil
    )
    let entryB = VanguardTrie.Trie.Entry(
      value: "same", typeID: .langNeutral, probability: 0.5, previous: nil
    )

    XCTAssertEqual(entryA.hashValue, entryB.hashValue)
    XCTAssertEqual(entryA, entryB)
  }

  func testEntryHashableConsistencyDiffers() {
    let entryA = VanguardTrie.Trie.Entry(
      value: "A", typeID: .langNeutral, probability: 0.5, previous: nil
    )
    let entryB = VanguardTrie.Trie.Entry(
      value: "B", typeID: .langNeutral, probability: 0.5, previous: nil
    )

    XCTAssertNotEqual(entryA.hashValue, entryB.hashValue)
    XCTAssertNotEqual(entryA, entryB)
  }
}