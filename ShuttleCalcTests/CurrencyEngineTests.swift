//
//  CurrencyEngineTests.swift
//  ShuttleCalcTests
//
//  汇率引擎单元测试
//

@testable import ShuttleCalc
import XCTest

final class CurrencyEngineTests: XCTestCase {
    var engine: CurrencyEngine!

    override func setUp() {
        super.setUp()
        engine = CurrencyEngine()
    }

    override func tearDown() {
        engine = nil
        super.tearDown()
    }

    // MARK: - 符号格式

    func testDollarToCNY() async {
        let result = await engine.evaluate("$100")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "CNY")
    }

    func testDollarToEUR() async {
        let result = await engine.evaluate("$100 to EUR")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "EUR")
    }

    func testEuroToCNY() async {
        let result = await engine.evaluate("€50")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "EUR")
    }

    func testPoundToCNY() async {
        let result = await engine.evaluate("£200")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "GBP")
    }

    // MARK: - 符号后置格式

    func testDollarSuffixToCNY() async {
        let result = await engine.evaluate("100$")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "CNY")
    }

    func testDollarSuffixToJPY() async {
        let result = await engine.evaluate("100$ to JPY")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "JPY")
    }

    func testEuroSuffixToUSD() async {
        let result = await engine.evaluate("50€ to USD")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "EUR")
        XCTAssertEqual(result?.viewState.targetLabel, "USD")
    }

    func testDecimalAmountSuffix() async {
        let result = await engine.evaluate("99.99$ to EUR")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "EUR")
    }

    // MARK: - 代码格式

    func testUSDToCNY() async {
        let result = await engine.evaluate("100 USD")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "CNY")
    }

    func testUSDToJPY() async {
        let result = await engine.evaluate("100 USD to JPY")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "USD")
        XCTAssertEqual(result?.viewState.targetLabel, "JPY")
    }

    func testCNYToUSD() async {
        let result = await engine.evaluate("1000 CNY to USD")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
        XCTAssertEqual(result?.viewState.sourceLabel, "CNY")
        XCTAssertEqual(result?.viewState.targetLabel, "USD")
    }

    // MARK: - 小数金额

    func testDecimalAmount() async {
        let result = await engine.evaluate("$99.99")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
    }

    // MARK: - 无效输入

    func testInvalidCurrency() async {
        let result = await engine.evaluate("100 XYZ")
        XCTAssertNil(result)
    }

    func testNoAmount() async {
        let result = await engine.evaluate("USD to CNY")
        XCTAssertNil(result)
    }

    // MARK: - 大小写

    func testLowercaseCurrency() async {
        let result = await engine.evaluate("100 usd to cny")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.kind, .currency)
    }

    // MARK: - 置信度

    func testConfidence() async {
        let result = await engine.evaluate("$100")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.9)
        XCTAssertEqual(result?.kind, .currency)
    }
}
