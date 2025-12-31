//
//  TimeZoneEngineTests.swift
//  ShuttleCalcTests
//
//  时区引擎单元测试
//

@testable import ShuttleCalc
import XCTest

final class TimeZoneEngineTests: XCTestCase {
    var engine: TimeZoneEngine!

    override func setUp() {
        super.setUp()
        engine = TimeZoneEngine()
    }

    override func tearDown() {
        engine = nil
        super.tearDown()
    }

    // MARK: - now to <timezone>

    func testNowToUTC() async {
        let result = await engine.evaluate("now to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
        XCTAssertNotNil(result?.viewState.title)
        XCTAssertTrue(result?.viewState.targetLabel?.contains("UTC") ?? false || result?.viewState.targetLabel?.contains("GMT") ?? false)
    }

    func testNowToJST() async {
        let result = await engine.evaluate("now to JST")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testNowToIANA() async {
        let result = await engine.evaluate("now to Asia/Tokyo")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testNowToChinese() async {
        let result = await engine.evaluate("now to 东京")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - HH:mm to <timezone>

    func testTime24ToUTC() async {
        let result = await engine.evaluate("14:02 to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
        // 结果应该是有效的时间格式
        XCTAssertTrue(result?.viewState.title.contains(":") ?? false)
    }

    func testTime24ToJST() async {
        let result = await engine.evaluate("09:30 to JST")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - h:mm AM/PM to <timezone>

    func testTime12AMToUTC() async {
        let result = await engine.evaluate("2:02 PM to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testTime12PMToJST() async {
        let result = await engine.evaluate("9:30 AM to JST")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - 无效输入

    func testInvalidTimezone() async {
        let result = await engine.evaluate("now to INVALID")
        XCTAssertNotNil(result)
        // 应该返回错误结果
        XCTAssertTrue(result?.viewState.title.contains("未知时区") ?? false)
    }

    func testMissingTo() async {
        let result = await engine.evaluate("now UTC")
        XCTAssertNil(result)
    }

    func testInvalidTimeFormat() async {
        let result = await engine.evaluate("25:00 to UTC")
        XCTAssertNil(result)
    }

    // MARK: - 置信度

    func testConfidence() async {
        let result = await engine.evaluate("now to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.95)
        XCTAssertEqual(result?.kind, .timezone)
    }
}
