import XCTest

@main
struct HomaPathFinderTestsMain {
  static func main() {
    XCTMain([
      testCase(HomaPathFinderTests.allTests),
    ])
  }
}
