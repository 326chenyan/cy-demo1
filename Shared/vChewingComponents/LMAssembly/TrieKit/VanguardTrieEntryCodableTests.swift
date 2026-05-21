// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import XCTest
@testable import vChewing

final class VanguardTrieEntryCodableTests: XCTestCase {

  // MARK: - Helpers

  private struct EntryHolder: Codable {
    let entry: VanguardTrie.Trie.Entry
  }

  private struct StringHolder: Codable {
    let entry: String
  }

  private func roundTrip(
    entry: VanguardTrie.Trie.Entry,
    file: StaticString = #file,
    line: UInt = #line
  ) throws -> VanguardTrie.Trie.Entry {
    let holder = EntryHolder(entry: entry)
    let data = try JSONEncoder().encode(holder)
    let decoded = try JSONDecoder().decode(EntryHolder.self, from: data)
    return decoded.entry
  }

  private func decodeFromRawString(
    _ raw: String,
    file: StaticString = #file,
    line: UInt = #line
  ) throws -> VanguardTrie.Trie.Entry {
    let stringHolder = StringHolder(entry: raw)
    let data = try JSONEncoder().encode(stringHolder)
    let entryHolder = try JSONDecoder().decode(EntryHolder.self, from: data)
    return entryHolder.entry
  }

  private func encodeToRawString(
    _ entry: VanguardTrie.Trie.Entry,
    file: StaticString = #file,
    line: UInt = #line
  ) throws -> String {
    let entryHolder = EntryHolder(entry: entry)
    let data = try JSONEncoder().encode(entryHolder)
    let stringHolder = try JSONDecoder().decode(StringHolder.self, from: data)
    return stringHolder.entry
  }

  private func makeEntry(
    value: String,
    typeID: Int32,
    probability: Double,
    previous: String? = nil
  ) -> VanguardTrie.Trie.Entry {
    VanguardTrie.Trie.Entry(
      value: value,
      typeID: .init(rawValue: typeID),
      probability: probability,
      previous: previous
    )
  }

  // MARK: - 合法三字段编码（无 previous）的编解码往返

  func testEntryThreeFieldRoundTrip() throws {
    let entry = makeEntry(value: "測試", typeID: 1, probability: 0.8)
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "測試")
    XCTAssertEqual(decoded.typeID.rawValue, 1)
    XCTAssertEqual(decoded.probability, 0.8, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testEntryThreeFieldRoundTrip_integerProbability() throws {
    let entry = makeEntry(value: "hello", typeID: 2, probability: 1.0)
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "hello")
    XCTAssertEqual(decoded.typeID.rawValue, 2)
    XCTAssertEqual(decoded.probability, 1.0, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testEntryThreeFieldRoundTrip_zeroProbability() throws {
    let entry = makeEntry(value: "abc", typeID: 5, probability: 0.0)
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "abc")
    XCTAssertEqual(decoded.typeID.rawValue, 5)
    XCTAssertEqual(decoded.probability, 0.0, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testEntryThreeFieldRawStringFormat() throws {
    let entry = makeEntry(value: "測試", typeID: 1, probability: 0.8)
    let raw = try encodeToRawString(entry)
    let fields = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(fields.count, 3)
    XCTAssertEqual(fields[0], "測試")
    XCTAssertEqual(fields[1], "1")
    XCTAssertEqual(Double(fields[1])!, 1.0, accuracy: 1e-9)
    XCTAssertEqual(Double(fields[2])!, 0.8, accuracy: 1e-9)
  }

  func testEntryThreeFieldDecodeFromRawString() throws {
    let raw = "測試\t1\t0.8"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "測試")
    XCTAssertEqual(entry.typeID.rawValue, 1)
    XCTAssertEqual(entry.probability, 0.8, accuracy: 1e-9)
    XCTAssertNil(entry.previous)
  }

  // MARK: - 合法四字段编码（含 previous）的编解码往返

  func testEntryFourFieldRoundTrip() throws {
    let entry = makeEntry(value: "測試", typeID: 1, probability: 0.5, previous: "前詞")
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "測試")
    XCTAssertEqual(decoded.typeID.rawValue, 1)
    XCTAssertEqual(decoded.probability, 0.5, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, "前詞")
  }

  func testEntryFourFieldRoundTrip_englishPrevious() throws {
    let entry = makeEntry(value: "word", typeID: 2, probability: 0.3, previous: "prev")
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "word")
    XCTAssertEqual(decoded.typeID.rawValue, 2)
    XCTAssertEqual(decoded.probability, 0.3, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, "prev")
  }

  func testEntryFourFieldRawStringFormat() throws {
    let entry = makeEntry(value: "測試", typeID: 1, probability: 0.5, previous: "前詞")
    let raw = try encodeToRawString(entry)
    let fields = raw.split(separator: "\t", omittingEmptySubsequences: false)
    XCTAssertEqual(fields.count, 4)
    XCTAssertEqual(fields[0], "測試")
    XCTAssertEqual(fields[1], "1")
    XCTAssertEqual(Double(fields[2])!, 0.5, accuracy: 1e-9)
    XCTAssertEqual(fields[3], "前詞")
  }

  func testEntryFourFieldDecodeFromRawString() throws {
    let raw = "測試\t1\t0.5\t前詞"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "測試")
    XCTAssertEqual(entry.typeID.rawValue, 1)
    XCTAssertEqual(entry.probability, 0.5, accuracy: 1e-9)
    XCTAssertEqual(entry.previous, "前詞")
  }

  func testEntryFourFieldDecode_previousIsNonNumeric() throws {
    let raw = "value\t2\t0.9\tprevWord"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "value")
    XCTAssertEqual(entry.typeID.rawValue, 2)
    XCTAssertEqual(entry.probability, 0.9, accuracy: 1e-9)
    XCTAssertEqual(entry.previous, "prevWord")
  }

  // MARK: - value 本身包含 \t 字符的边界情况

  func testEntryValueContainsTab_roundTrip() throws {
    let entry = makeEntry(value: "a\tb", typeID: 1, probability: 0.9)
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "a\tb")
    XCTAssertEqual(decoded.typeID.rawValue, 1)
    XCTAssertEqual(decoded.probability, 0.9, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testEntryValueContainsTabWithPrevious_roundTrip() throws {
    let entry = makeEntry(value: "a\tb", typeID: 1, probability: 0.7, previous: "prev")
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "a\tb")
    XCTAssertEqual(decoded.typeID.rawValue, 1)
    XCTAssertEqual(decoded.probability, 0.7, accuracy: 1e-9)
    XCTAssertEqual(decoded.previous, "prev")
  }

  func testEntryValueContainsMultipleTabs_roundTrip() throws {
    let entry = makeEntry(value: "x\ty\tz", typeID: 3, probability: 0.25)
    let decoded = try roundTrip(entry: entry)
    XCTAssertEqual(decoded.value, "x\ty\tz")
    XCTAssertEqual(decoded.typeID.rawValue, 3)
    XCTAssertEqual(decoded.probability, 0.25, accuracy: 1e-9)
    XCTAssertNil(decoded.previous)
  }

  func testEntryValueContainsTab_decodeFromRawString() throws {
    let raw = "a\tb\t1\t0.9"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "a\tb")
    XCTAssertEqual(entry.typeID.rawValue, 1)
    XCTAssertEqual(entry.probability, 0.9, accuracy: 1e-9)
    XCTAssertNil(entry.previous)
  }

  func testEntryValueContainsTabWithPrevious_decodeFromRawString() throws {
    let raw = "a\tb\t1\t0.7\tprev"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "a\tb")
    XCTAssertEqual(entry.typeID.rawValue, 1)
    XCTAssertEqual(entry.probability, 0.7, accuracy: 1e-9)
    XCTAssertEqual(entry.previous, "prev")
  }

  func testEntryValueContainsMultipleTabs_decodeFromRawString() throws {
    let raw = "x\ty\tz\t3\t0.25"
    let entry = try decodeFromRawString(raw)
    XCTAssertEqual(entry.value, "x\ty\tz")
    XCTAssertEqual(entry.typeID.rawValue, 3)
    XCTAssertEqual(entry.probability, 0.25, accuracy: 1e-9)
    XCTAssertNil(entry.previous)
  }

  // MARK: - 非法编码字符串的错误处理

  func testEntryDecodeError_insufficientFields_twoFields() {
    XCTAssertThrowsError(try decodeFromRawString("測試\t1")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_insufficientFields_oneField() {
    XCTAssertThrowsError(try decodeFromRawString("測試")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_emptyString() {
    XCTAssertThrowsError(try decodeFromRawString("")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_nonNumericTypeID() {
    XCTAssertThrowsError(try decodeFromRawString("測試\txyz\t0.5")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_nonNumericProbability_noPrevious() {
    XCTAssertThrowsError(try decodeFromRawString("測試\t1\tabc")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_nonNumericProbabilityAndNonNumericPrevious() {
    XCTAssertThrowsError(try decodeFromRawString("測試\t1\tabc\tdef")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_typeIDExceedsInt32Range() {
    XCTAssertThrowsError(try decodeFromRawString("測試\t9999999999\t0.5")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  func testEntryDecodeError_previousIsNumericCausesMisparse() {
    XCTAssertThrowsError(try decodeFromRawString("測試\t1\t0.5\t3.14")) { error in
      XCTAssert(error is DecodingError)
    }
  }

  // MARK: - TNode Hashable 一致性

  func testTNodeHashable_equalNodesHaveEqualHashValues() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    XCTAssertEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertEqual(nodeA, nodeB)
  }

  func testTNodeHashable_differentNodesDifferentHashValues() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyA")
    let nodeB = VanguardTrie.Trie.TNode(id: 2, entries: [], readingKey: "keyB")
    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashable_sameIDDifferentEntries() {
    let entry1 = makeEntry(value: "A", typeID: 1, probability: 0.5)
    let entry2 = makeEntry(value: "B", typeID: 1, probability: 0.5)
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [entry1], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [entry2], readingKey: "key")
    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashable_sameIDDifferentReadingKey() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyA")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyB")
    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashable_sameIDDifferentChildren() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    nodeA.children = ["a": 2]
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    nodeB.children = ["b": 3]
    XCTAssertNotEqual(nodeA.hashValue, nodeB.hashValue)
    XCTAssertNotEqual(nodeA, nodeB)
  }

  func testTNodeHashable_consistencyAcrossMultipleCalls() {
    let node = VanguardTrie.Trie.TNode(id: 42, entries: [
      makeEntry(value: "測", typeID: 1, probability: 0.9),
    ], readingKey: "key")
    let hash1 = node.hashValue
    let hash2 = node.hashValue
    XCTAssertEqual(hash1, hash2)
  }

  func testTNodeHashable_equalOperatorUsesHashValue() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    XCTAssertTrue(nodeA == nodeB)
    XCTAssertTrue(nodeA.hashValue == nodeB.hashValue)
  }

  func testTNodeHashable_setDeduplication() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    let nodeB = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "key")
    let set: Set<VanguardTrie.Trie.TNode> = [nodeA, nodeB]
    XCTAssertEqual(set.count, 1)
  }

  func testTNodeHashable_setDeduplication_differentNodes() {
    let nodeA = VanguardTrie.Trie.TNode(id: 1, entries: [], readingKey: "keyA")
    let nodeB = VanguardTrie.Trie.TNode(id: 2, entries: [], readingKey: "keyB")
    let set: Set<VanguardTrie.Trie.TNode> = [nodeA, nodeB]
    XCTAssertEqual(set.count, 2)
  }

  // MARK: - Entry Hashable

  func testEntryHashable_equalEntriesHaveEqualHashValues() {
    let entry1 = makeEntry(value: "測試", typeID: 1, probability: 0.5, previous: "前")
    let entry2 = makeEntry(value: "測試", typeID: 1, probability: 0.5, previous: "前")
    XCTAssertEqual(entry1.hashValue, entry2.hashValue)
    XCTAssertEqual(entry1, entry2)
  }

  func testEntryHashable_differentEntriesDifferentHashValues() {
    let entry1 = makeEntry(value: "A", typeID: 1, probability: 0.5)
    let entry2 = makeEntry(value: "B", typeID: 1, probability: 0.5)
    XCTAssertNotEqual(entry1.hashValue, entry2.hashValue)
    XCTAssertNotEqual(entry1, entry2)
  }

  func testEntryHashable_setDeduplication() {
    let entry1 = makeEntry(value: "測試", typeID: 1, probability: 0.5)
    let entry2 = makeEntry(value: "測試", typeID: 1, probability: 0.5)
    let set: Set<VanguardTrie.Trie.Entry> = [entry1, entry2]
    XCTAssertEqual(set.count, 1)
  }
}
