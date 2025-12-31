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

    func testNowInTimezone() async {
        let result = await engine.evaluate("now in tokyo")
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

    func testTime24SingleDigitHour() async {
        let result = await engine.evaluate("9:30 to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - h:mm AM/PM to <timezone> (带空格)

    func testTime12WithSpaceAMToUTC() async {
        let result = await engine.evaluate("2:02 PM to UTC")
        XCTAssertNotNil(result, "应该能解析 '2:02 PM to UTC'")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testTime12WithSpacePMToJST() async {
        let result = await engine.evaluate("9:30 AM to JST")
        XCTAssertNotNil(result, "应该能解析 '9:30 AM to JST'")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testTime12WithSpaceLowercase() async {
        let result = await engine.evaluate("5:00 pm to tokyo")
        XCTAssertNotNil(result, "应该能解析小写 am/pm")
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - h:mmAM/PM to <timezone> (无空格)

    func testTime12NoSpacePM() async {
        let result = await engine.evaluate("5pm to UTC")
        XCTAssertNotNil(result, "应该能解析 '5pm to UTC'")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testTime12NoSpaceWithMinutes() async {
        let result = await engine.evaluate("5:30pm to tokyo")
        XCTAssertNotNil(result, "应该能解析 '5:30pm to tokyo'")
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - 时间 + 源时区 + 目标时区

    func testTimeWithSourceAndTargetTimezone() async {
        let result = await engine.evaluate("5pm ldn in sf")
        XCTAssertNotNil(result, "应该能解析 '5pm ldn in sf'")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testTime12WithSpaceAndSourceTimezone() async {
        let result = await engine.evaluate("9:30 AM tokyo to UTC")
        XCTAssertNotNil(result, "应该能解析带空格的 12 小时制 + 源时区")
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - 城市别名

    func testCityAliases() async {
        let cities = ["sf", "nyc", "ldn", "tokyo", "beijing", "singapore"]
        for city in cities {
            let result = await engine.evaluate("now to \(city)")
            XCTAssertNotNil(result, "应该能识别城市别名: \(city)")
            XCTAssertEqual(result?.kind, .timezone)
        }
    }

    // MARK: - IANA 大小写容错

    func testIANACaseInsensitive() async {
        let result = await engine.evaluate("now to asia/tokyo")
        XCTAssertNotNil(result, "应该能识别小写 IANA 标识符")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testIANAMixedCase() async {
        let result = await engine.evaluate("now to ASIA/TOKYO")
        XCTAssertNotNil(result, "应该能识别大写 IANA 标识符")
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - UTC 偏移格式

    func testUTCOffset() async {
        let result = await engine.evaluate("now to utc+8")
        XCTAssertNotNil(result, "应该能识别 utc+8 格式")
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testGMTOffset() async {
        let result = await engine.evaluate("now to gmt-5")
        XCTAssertNotNil(result, "应该能识别 gmt-5 格式")
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - 无效输入

    func testInvalidTimezone() async {
        let result = await engine.evaluate("now to INVALID")
        XCTAssertNotNil(result)
        // 应该返回错误结果，错误信息包含 "未知目标时区"
        XCTAssertTrue(result?.viewState.title.contains("未知目标时区") ?? false)
    }

    func testMissingOperator() async {
        let result = await engine.evaluate("now UTC")
        XCTAssertNil(result, "缺少 to/in 操作符应该返回 nil")
    }

    func testInvalidTimeFormat() async {
        let result = await engine.evaluate("25:00 to UTC")
        XCTAssertNil(result, "无效时间格式应该返回 nil")
    }

    func testInvalidMinutes() async {
        let result = await engine.evaluate("12:60 to UTC")
        XCTAssertNil(result, "无效分钟数应该返回 nil")
    }

    func testEmptyTargetTimezone() async {
        // "now to" 后面没有时区应该返回错误
        let result = await engine.evaluate("now to")
        XCTAssertNotNil(result)
        XCTAssertTrue(result?.viewState.title.contains("请指定目标时区") ?? false, "应该提示指定目标时区")
    }

    // MARK: - 边界情况

    func testMidnight12AM() async {
        let result = await engine.evaluate("12:00 AM to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testNoon12PM() async {
        let result = await engine.evaluate("12:00 PM to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testSimple12AM() async {
        let result = await engine.evaluate("12am to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testSimple12PM() async {
        let result = await engine.evaluate("12pm to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .timezone)
    }

    // MARK: - 置信度

    func testConversionConfidence() async {
        let result = await engine.evaluate("now to UTC")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.95)
        XCTAssertEqual(result?.kind, .timezone)
    }

    func testLocalTimeConfidence() async {
        let result = await engine.evaluate("14:00")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.85, "本地时间显示置信度应该是 0.85")
        XCTAssertEqual(result?.kind, .timezone)
    }
}
