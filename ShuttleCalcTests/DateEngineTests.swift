//
//  DateEngineTests.swift
//  ShuttleCalcTests
//
//  日期引擎单元测试
//

@testable import ShuttleCalc
import XCTest

final class DateEngineTests: XCTestCase {
    var engine: DateEngine!

    override func setUp() {
        super.setUp()
        engine = DateEngine()
    }

    override func tearDown() {
        engine = nil
        super.tearDown()
    }

    // MARK: - 基础日期关键词

    func testToday() async {
        let result = await engine.evaluate("today")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testTodayCN() async {
        let result = await engine.evaluate("今天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testTomorrow() async {
        let result = await engine.evaluate("tomorrow")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testTomorrowCN() async {
        let result = await engine.evaluate("明天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testYesterday() async {
        let result = await engine.evaluate("yesterday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testYesterdayCN() async {
        let result = await engine.evaluate("昨天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 后天/前天

    func testDayAfterTomorrow() async {
        let result = await engine.evaluate("day after tomorrow")
        XCTAssertNotNil(result, "应该能解析 'day after tomorrow'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testDayAfterTomorrowCN() async {
        let result = await engine.evaluate("后天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testTwoDaysAfterTomorrowCN() async {
        let result = await engine.evaluate("大后天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testDayBeforeYesterday() async {
        let result = await engine.evaluate("day before yesterday")
        XCTAssertNotNil(result, "应该能解析 'day before yesterday'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testDayBeforeYesterdayCN() async {
        let result = await engine.evaluate("前天")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - Next 系列

    func testNextWeek() async {
        let result = await engine.evaluate("next week")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextWeekCN() async {
        let result = await engine.evaluate("下周")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextMonth() async {
        let result = await engine.evaluate("next month")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextMonthCN() async {
        let result = await engine.evaluate("下个月")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextYear() async {
        let result = await engine.evaluate("next year")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextYearCN() async {
        let result = await engine.evaluate("明年")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - Last 系列

    func testLastWeek() async {
        let result = await engine.evaluate("last week")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastWeekCN() async {
        let result = await engine.evaluate("上周")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastMonth() async {
        let result = await engine.evaluate("last month")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastMonthCN() async {
        let result = await engine.evaluate("上个月")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastYear() async {
        let result = await engine.evaluate("last year")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastYearCN() async {
        let result = await engine.evaluate("去年")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - This 系列

    func testThisWeek() async {
        let result = await engine.evaluate("this week")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisWeekCN() async {
        let result = await engine.evaluate("本周")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisMonth() async {
        let result = await engine.evaluate("this month")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisMonthCN() async {
        let result = await engine.evaluate("这个月")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisYear() async {
        let result = await engine.evaluate("this year")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisYearCN() async {
        let result = await engine.evaluate("今年")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 单独星期名

    func testWeekdayMonday() async {
        let result = await engine.evaluate("monday")
        XCTAssertNotNil(result, "应该能解析 'monday'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testWeekdayFriday() async {
        let result = await engine.evaluate("friday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testWeekdaySunday() async {
        let result = await engine.evaluate("sunday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testWeekdayAbbreviation() async {
        let abbreviations = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
        for abbr in abbreviations {
            let result = await engine.evaluate(abbr)
            XCTAssertNotNil(result, "应该能解析星期缩写: \(abbr)")
            XCTAssertEqual(result?.kind, .date)
        }
    }

    // MARK: - next/this/last <weekday>

    func testNextMonday() async {
        let result = await engine.evaluate("next monday")
        XCTAssertNotNil(result, "应该能解析 'next monday'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testNextFriday() async {
        let result = await engine.evaluate("next friday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testThisMonday() async {
        let result = await engine.evaluate("this monday")
        XCTAssertNotNil(result, "应该能解析 'this monday'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastFriday() async {
        let result = await engine.evaluate("last friday")
        XCTAssertNotNil(result, "应该能解析 'last friday'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testLastSunday() async {
        let result = await engine.evaluate("last sunday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - <weekday> in X weeks

    func testMondayIn3Weeks() async {
        let result = await engine.evaluate("monday in 3 weeks")
        XCTAssertNotNil(result, "应该能解析 'monday in 3 weeks'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testFridayIn2Weeks() async {
        let result = await engine.evaluate("friday in 2 weeks")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testSundayIn1Week() async {
        let result = await engine.evaluate("sunday in 1 week")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 中文周格式

    func testChineseThisWeekMonday() async {
        let result = await engine.evaluate("本周周一")
        XCTAssertNotNil(result, "应该能解析 '本周周一'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseNextWeekFriday() async {
        let result = await engine.evaluate("下周周五")
        XCTAssertNotNil(result, "应该能解析 '下周周五'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseLastWeekWednesday() async {
        let result = await engine.evaluate("上周周三")
        XCTAssertNotNil(result, "应该能解析 '上周周三'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseNextNextWeekMonday() async {
        let result = await engine.evaluate("下下周周一")
        XCTAssertNotNil(result, "应该能解析 '下下周周一'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseSimpleNextMonday() async {
        let result = await engine.evaluate("下周一")
        XCTAssertNotNil(result, "应该能解析 '下周一'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseSimpleLastFriday() async {
        let result = await engine.evaluate("上周五")
        XCTAssertNotNil(result, "应该能解析 '上周五'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testChineseXingqiFormat() async {
        let result = await engine.evaluate("下周星期一")
        XCTAssertNotNil(result, "应该能解析 '下周星期一'")
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 相对天数

    func testInXDays() async {
        let result = await engine.evaluate("in 5 days")
        XCTAssertNotNil(result, "应该能解析 'in 5 days'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testXDaysAgo() async {
        let result = await engine.evaluate("3 days ago")
        XCTAssertNotNil(result, "应该能解析 '3 days ago'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testXDaysLater() async {
        let result = await engine.evaluate("7 days later")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 相对周/月/年

    func testInXWeeks() async {
        let result = await engine.evaluate("in 2 weeks")
        XCTAssertNotNil(result, "应该能解析 'in 2 weeks'")
        XCTAssertEqual(result?.kind, .date)
    }

    func testXWeeksAgo() async {
        let result = await engine.evaluate("2 weeks ago")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testInXMonths() async {
        let result = await engine.evaluate("in 3 months")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testXMonthsAgo() async {
        let result = await engine.evaluate("6 months ago")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testInXYears() async {
        let result = await engine.evaluate("in 1 year")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    func testXYearsAgo() async {
        let result = await engine.evaluate("2 years ago")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .date)
    }

    // MARK: - 大小写不敏感

    func testCaseInsensitive() async {
        let inputs = ["TODAY", "Tomorrow", "NEXT WEEK", "Last Month"]
        for input in inputs {
            let result = await engine.evaluate(input)
            XCTAssertNotNil(result, "应该能识别大小写不敏感的输入: \(input)")
            XCTAssertEqual(result?.kind, .date)
        }
    }

    // MARK: - 无效输入

    func testInvalidInput() async {
        let result = await engine.evaluate("hello world")
        XCTAssertNil(result, "无效输入应该返回 nil")
    }

    func testEmptyInput() async {
        let result = await engine.evaluate("")
        XCTAssertNil(result, "空输入应该返回 nil")
    }

    func testPartialMatch() async {
        let result = await engine.evaluate("next")
        XCTAssertNil(result, "不完整的关键词应该返回 nil")
    }

    // MARK: - 置信度

    func testBasicDateConfidence() async {
        let result = await engine.evaluate("today")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.95, "基础日期关键词置信度应该是 0.95")
    }

    func testWeekdayConfidence() async {
        let result = await engine.evaluate("monday")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.9, "单独星期名置信度应该是 0.9")
    }

    func testChineseWeekdayConfidence() async {
        let result = await engine.evaluate("本周周一")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.95, "中文周格式置信度应该是 0.95")
    }

    func testRelativeDaysConfidence() async {
        let result = await engine.evaluate("in 5 days")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.9, "相对天数置信度应该是 0.9")
    }
}
