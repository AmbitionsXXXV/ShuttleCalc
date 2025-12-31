//
//  MathEngineTests.swift
//  ShuttleCalcTests
//
//  数学引擎单元测试
//

@testable import ShuttleCalc
import XCTest

final class MathEngineTests: XCTestCase {
    var engine: MathEngine!

    override func setUp() {
        super.setUp()
        engine = MathEngine()
    }

    override func tearDown() {
        engine = nil
        super.tearDown()
    }

    // MARK: - 基础四则运算

    func testAddition() async {
        let result = await engine.evaluate("1+2")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "3")
    }

    func testSubtraction() async {
        let result = await engine.evaluate("5-3")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "2")
    }

    func testMultiplication() async {
        let result = await engine.evaluate("4*5")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "20")
    }

    func testDivision() async {
        let result = await engine.evaluate("10/2")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "5")
    }

    // MARK: - 括号

    func testParentheses() async {
        let result = await engine.evaluate("(1+2)*3")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "9")
    }

    func testNestedParentheses() async {
        let result = await engine.evaluate("((2+3)*4)")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "20")
    }

    // MARK: - 幂运算

    func testPower() async {
        let result = await engine.evaluate("2^10")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "1024")
    }

    func testPowerWithDecimal() async {
        let result = await engine.evaluate("4^0.5")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "2")
    }

    // MARK: - 百分号

    func testPercentageAddition() async {
        let result = await engine.evaluate("100+10%")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "110")
    }

    func testPercentageSubtraction() async {
        let result = await engine.evaluate("100-10%")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "90")
    }

    func testSinglePercentage() async {
        let result = await engine.evaluate("50%")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "0.5")
    }

    // MARK: - 复杂表达式

    func testComplexExpression() async {
        let result = await engine.evaluate("2+3*4")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "14")
    }

    func testExpressionWithSpaces() async {
        let result = await engine.evaluate("1 + 2 * 3")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "7")
    }

    // MARK: - 小数

    func testDecimalNumbers() async {
        let result = await engine.evaluate("1.5+2.5")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.viewState.title, "4")
    }

    // MARK: - 无效输入

    func testInvalidInput() async {
        let result = await engine.evaluate("hello")
        XCTAssertNil(result)
    }

    func testEmptyInput() async {
        let result = await engine.evaluate("")
        XCTAssertNil(result)
    }

    // MARK: - 置信度

    func testConfidence() async {
        let result = await engine.evaluate("1+1")
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.confidence, 0.9)
        XCTAssertEqual(result?.kind, .math)
    }
}
