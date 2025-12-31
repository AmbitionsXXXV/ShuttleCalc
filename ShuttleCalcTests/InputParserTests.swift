//
//  InputParserTests.swift
//  ShuttleCalcTests
//
//  输入解析器单元测试
//

@testable import ShuttleCalc
import XCTest

final class InputParserTests: XCTestCase {
    var parser: InputParser!

    override func setUp() {
        super.setUp()
        let engines: [any Engine] = [
            MathEngine(),
            TimeZoneEngine(),
            CurrencyEngine(),
        ]
        parser = InputParser(engines: engines)
    }

    override func tearDown() {
        parser = nil
        super.tearDown()
    }

    // MARK: - 空输入

    func testEmptyInput() async {
        let result = await parser.parse("")
        XCTAssertEqual(result.kind, .unknown)
        // 空输入返回 placeholder 状态
        XCTAssertTrue(result.title.contains("Enter") || result.title.isEmpty)
    }

    func testWhitespaceInput() async {
        let result = await parser.parse("   ")
        XCTAssertEqual(result.kind, .unknown)
    }

    // MARK: - 数学表达式识别

    func testMathRecognition() async {
        let result = await parser.parse("1+2")
        XCTAssertEqual(result.kind, .math)
        XCTAssertEqual(result.title, "3")
    }

    func testComplexMathRecognition() async {
        let result = await parser.parse("(1+2)*3")
        XCTAssertEqual(result.kind, .math)
        XCTAssertEqual(result.title, "9")
    }

    // MARK: - 时区识别

    func testTimezoneRecognition() async {
        let result = await parser.parse("now to UTC")
        XCTAssertEqual(result.kind, .timezone)
    }

    func testTimezone24Recognition() async {
        let result = await parser.parse("14:00 to JST")
        XCTAssertEqual(result.kind, .timezone)
    }

    // MARK: - 汇率识别

    func testCurrencySymbolRecognition() async {
        let result = await parser.parse("$100")
        XCTAssertEqual(result.kind, .currency)
    }

    func testCurrencyCodeRecognition() async {
        let result = await parser.parse("100 USD to CNY")
        XCTAssertEqual(result.kind, .currency)
    }

    // MARK: - 未识别输入

    func testUnrecognizedInput() async {
        let result = await parser.parse("hello world")
        XCTAssertEqual(result.kind, .unknown)
        // 未识别输入返回 unrecognized 状态
        XCTAssertTrue(result.title.contains("Unrecognized"))
    }

    // MARK: - 置信度竞争

    func testHighestConfidenceWins() async {
        // 时区引擎置信度 0.95 > 数学引擎 0.9
        // "now to UTC" 应该被识别为时区而非其他
        let result = await parser.parse("now to UTC")
        XCTAssertEqual(result.kind, .timezone)
    }
}
