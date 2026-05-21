import Foundation
import XCTest

final class VanguardTrieEntryTests: XCTestCase {
  typealias Entry = VanguardTrie.Trie.Entry
  typealias TNode = VanguardTrie.Trie.TNode

  func testRoundTripEncodingWithoutPrevious() throws {
    let entry = Entry(
      value: "候選詞",
      typeID: .langNeutral,
      probability: -6.5,
      previous: nil
    )

    let rawValue = try serialize(entry)
    XCTAssertEqual(rawValue, "候選詞\t1\t-6.5")

    let decoded = try deserialize(rawValue)
    XCTAssertEqual(decoded, entry)
  }

  func testRoundTripEncodingWithPrevious() throws {
    let entry = Entry(
      value: "候選詞",
      typeID: .langNeutral,
      probability: 0.125,
      previous: "前文"
    )

    let rawValue = try serialize(entry)
    XCTAssertEqual(rawValue, "候選詞\t1\t0.125\t前文")

    let decoded = try deserialize(rawValue)
    XCTAssertEqual(decoded, entry)
  }

  func testRoundTripEncodingWhenValueContainsTabs() throws {
    let entry = Entry(
      value: "候\t選\t詞",
      typeID: .langNeutral,
      probability: 3.75,
      previous: nil
    )

    let rawValue = try serialize(entry)
    XCTAssertEqual(rawValue, "候\t選\t詞\t1\t3.75")

    let decoded = try deserialize(rawValue)
    XCTAssertEqual(decoded, entry)
  }

  func testDecodingRejectsEntriesWithTooFewFields() {
    XCTAssertThrowsError(try deserialize("候選詞\t1")) { error in
      self.assertDataCorrupted(error, contains: "候選詞\t1")
    }
  }

  func testDecodingRejectsEntriesWithNonNumericProbability() {
    XCTAssertThrowsError(try deserialize("候選詞\t1\t不是數字\t前文")) { error in
      self.assertDataCorrupted(error, contains: "候選詞\t1\t不是數字\t前文")
    }
  }

  func testTNodeHashValueMatchesEqualityForEquivalentNodes() {
    let entries: [Entry] = [
      .init(value: "候選詞", typeID: .langNeutral, probability: 1.5, previous: "前文")
    ]

    let lhs = TNode(id: 7, entries: entries, readingKey: "ㄏㄡˋ-ㄒㄩㄢˇ-ㄘˊ")
    lhs.children["ㄏㄡˋ"] = 8
    lhs.children["ㄒㄩㄢˇ"] = 9

    let rhs = TNode(id: 7, entries: entries, readingKey: "ㄏㄡˋ-ㄒㄩㄢˇ-ㄘˊ")
    rhs.children["ㄏㄡˋ"] = 8
    rhs.children["ㄒㄩㄢˇ"] = 9

    XCTAssertEqual(lhs.hashValue, rhs.hashValue)
    XCTAssertEqual(lhs, rhs)
    XCTAssertEqual(Set([lhs, rhs]).count, 1)
  }

  private func serialize(_ entry: Entry) throws -> String {
    let data = try JSONEncoder().encode(entry)
    return try JSONDecoder().decode(String.self, from: data)
  }

  private func deserialize(_ rawValue: String) throws -> Entry {
    let data = try JSONEncoder().encode(rawValue)
    return try JSONDecoder().decode(Entry.self, from: data)
  }

  private func assertDataCorrupted(_ error: Error, contains rawValue: String) {
    guard case let DecodingError.dataCorrupted(context) = error else {
      XCTFail("預期為 dataCorrupted，但得到：\(error)")
      return
    }

    XCTAssertTrue(context.debugDescription.contains(rawValue))
  }
}

extension VanguardTrieEntryTests {
  static let allTests = [
    ("testRoundTripEncodingWithoutPrevious", testRoundTripEncodingWithoutPrevious),
    ("testRoundTripEncodingWithPrevious", testRoundTripEncodingWithPrevious),
    ("testRoundTripEncodingWhenValueContainsTabs", testRoundTripEncodingWhenValueContainsTabs),
    ("testDecodingRejectsEntriesWithTooFewFields", testDecodingRejectsEntriesWithTooFewFields),
    ("testDecodingRejectsEntriesWithNonNumericProbability", testDecodingRejectsEntriesWithNonNumericProbability),
    ("testTNodeHashValueMatchesEqualityForEquivalentNodes", testTNodeHashValueMatchesEqualityForEquivalentNodes),
  ]
}

XCTMain([
  testCase(VanguardTrieEntryTests.allTests),
])
