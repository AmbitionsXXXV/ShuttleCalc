//
//  MathEngine.swift
//  ShuttleCalc
//
//  数学计算引擎
//

import Foundation

/// 数学计算引擎
/// 支持四则运算、括号、幂运算、百分号和自然语言表达式
final class MathEngine: Engine, Sendable {
    let kind: ResultKind = .math

    /// 允许的字符集（数字、运算符、括号、空格、字母用于函数名）
    private static let allowedMathCharacters = CharacterSet(charactersIn: "0123456789.+-*/^%() ")

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // === 优先处理自然语言数学表达式 ===

        // 尝试匹配 "X% of Y" (例如: 52% of 900)
        if let result = try? parsePercentOf(normalized) {
            return result
        }

        // 尝试匹配 "X% off Y" (例如: 20% off 100)
        if let result = try? parsePercentOff(normalized) {
            return result
        }

        // 尝试匹配 "square root of X" 或 "sqrt X"
        if let result = try? parseSquareRoot(normalized) {
            return result
        }

        // 尝试匹配 "cube root of X" 或 "cbrt X"
        if let result = try? parseCubeRoot(normalized) {
            return result
        }

        // 尝试匹配 "X power Y" 或 "X to the power of Y"
        if let result = try? parsePowerOf(normalized) {
            return result
        }

        // 尝试匹配 "log X" 或 "log base Y of X"
        if let result = try? parseLogarithm(normalized) {
            return result
        }

        // 尝试匹配数学函数: sin, cos, tan, abs, floor, ceil, round, ln
        if let result = try? parseMathFunction(normalized) {
            return result
        }

        // 尝试匹配阶乘: "X!" 或 "X factorial"
        if let result = try? parseFactorial(normalized) {
            return result
        }

        // === 标准数学表达式处理 ===

        // 检查是否只包含允许的数学字符
        guard input.unicodeScalars.allSatisfy({ Self.allowedMathCharacters.contains($0) }) else {
            return nil
        }

        // 至少包含一个数字
        guard input.contains(where: \.isNumber) else {
            return nil
        }

        // 尝试解析和计算
        do {
            let result = try calculate(input)
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: input,
                confidence: 0.9,
            )
        } catch {
            return nil
        }
    }

    // MARK: - 自然语言解析方法

    /// 解析 "X% of Y" - 计算 Y 的 X%
    private func parsePercentOf(_ input: String) throws -> CandidateResult? {
        // Pattern: "52% of 900" or "52 percent of 900"
        let patterns = [
            #"^(\d+\.?\d*)\s*%\s*of\s+(\d+\.?\d*)$"#,
            #"^(\d+\.?\d*)\s+percent\s+of\s+(\d+\.?\d*)$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let percentRange = Range(match.range(at: 1), in: input),
                  let valueRange = Range(match.range(at: 2), in: input),
                  let percent = Double(input[percentRange]),
                  let value = Double(input[valueRange])
            else {
                continue
            }

            let result = value * percent / 100
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: "\(percent)% of \(formatResult(value))",
                confidence: 0.95,
            )
        }

        return nil
    }

    /// 解析 "X% off Y" - 计算 Y 减去 X%
    private func parsePercentOff(_ input: String) throws -> CandidateResult? {
        let pattern = #"^(\d+\.?\d*)\s*%\s*off\s+(\d+\.?\d*)$"#

        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let percentRange = Range(match.range(at: 1), in: input),
              let valueRange = Range(match.range(at: 2), in: input),
              let percent = Double(input[percentRange]),
              let value = Double(input[valueRange])
        else {
            return nil
        }

        let discount = value * percent / 100
        let result = value - discount
        let formatted = formatResult(result)

        return .math(
            result: formatted,
            expression: "\(formatResult(value)) - \(percent)% = \(formatted)",
            confidence: 0.95,
        )
    }

    /// 解析 "square root of X" 或 "sqrt X"
    private func parseSquareRoot(_ input: String) throws -> CandidateResult? {
        let patterns = [
            #"^square\s+root\s+of\s+(\d+\.?\d*)$"#,
            #"^sqrt\s*\(?(\d+\.?\d*)\)?$"#,
            #"^√\s*(\d+\.?\d*)$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let valueRange = Range(match.range(at: 1), in: input),
                  let value = Double(input[valueRange])
            else {
                continue
            }

            guard value >= 0 else {
                return .error(kind: .math, message: "Cannot calculate square root of negative number")
            }

            let result = sqrt(value)
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: "√\(formatResult(value))",
                confidence: 0.95,
            )
        }

        return nil
    }

    /// 解析 "cube root of X" 或 "cbrt X"
    private func parseCubeRoot(_ input: String) throws -> CandidateResult? {
        let patterns = [
            #"^cube\s+root\s+of\s+(\-?\d+\.?\d*)$"#,
            #"^cbrt\s*\(?(\-?\d+\.?\d*)\)?$"#,
            #"^∛\s*(\-?\d+\.?\d*)$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let valueRange = Range(match.range(at: 1), in: input),
                  let value = Double(input[valueRange])
            else {
                continue
            }

            let result = cbrt(value)
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: "∛\(formatResult(value))",
                confidence: 0.95,
            )
        }

        return nil
    }

    /// 解析 "X power Y" 或 "X to the power of Y"
    private func parsePowerOf(_ input: String) throws -> CandidateResult? {
        let patterns = [
            #"^(\d+\.?\d*)\s+power\s+(\d+\.?\d*)$"#,
            #"^(\d+\.?\d*)\s+to\s+the\s+power\s+of\s+(\d+\.?\d*)$"#,
            #"^(\d+\.?\d*)\s*\*\*\s*(\d+\.?\d*)$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let baseRange = Range(match.range(at: 1), in: input),
                  let expRange = Range(match.range(at: 2), in: input),
                  let base = Double(input[baseRange]),
                  let exponent = Double(input[expRange])
            else {
                continue
            }

            let result = pow(base, exponent)
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: "\(formatResult(base))^\(formatResult(exponent))",
                confidence: 0.95,
            )
        }

        return nil
    }

    /// 解析 "log X" 或 "log base Y of X" 或 "ln X"
    private func parseLogarithm(_ input: String) throws -> CandidateResult? {
        // ln X (natural log)
        if let regex = try? NSRegularExpression(pattern: #"^ln\s*\(?(\d+\.?\d*)\)?$"#, options: .caseInsensitive) {
            let range = NSRange(input.startIndex..., in: input)
            if let match = regex.firstMatch(in: input, range: range),
               let valueRange = Range(match.range(at: 1), in: input),
               let value = Double(input[valueRange]), value > 0
            {
                let result = log(value)
                return .math(
                    result: formatResult(result),
                    expression: "ln(\(formatResult(value)))",
                    confidence: 0.95,
                )
            }
        }

        // log base Y of X
        if let regex = try? NSRegularExpression(pattern: #"^log\s+base\s+(\d+\.?\d*)\s+of\s+(\d+\.?\d*)$"#, options: .caseInsensitive) {
            let range = NSRange(input.startIndex..., in: input)
            if let match = regex.firstMatch(in: input, range: range),
               let baseRange = Range(match.range(at: 1), in: input),
               let valueRange = Range(match.range(at: 2), in: input),
               let base = Double(input[baseRange]),
               let value = Double(input[valueRange]),
               base > 0, base != 1, value > 0
            {
                let result = log(value) / log(base)
                return .math(
                    result: formatResult(result),
                    expression: "log\(formatResult(base))(\(formatResult(value)))",
                    confidence: 0.95,
                )
            }
        }

        // log X (log base 10)
        if let regex = try? NSRegularExpression(pattern: #"^log\s*\(?(\d+\.?\d*)\)?$"#, options: .caseInsensitive) {
            let range = NSRange(input.startIndex..., in: input)
            if let match = regex.firstMatch(in: input, range: range),
               let valueRange = Range(match.range(at: 1), in: input),
               let value = Double(input[valueRange]), value > 0
            {
                let result = log10(value)
                return .math(
                    result: formatResult(result),
                    expression: "log(\(formatResult(value)))",
                    confidence: 0.95,
                )
            }
        }

        return nil
    }

    /// 解析数学函数: sin, cos, tan, abs, floor, ceil, round
    private func parseMathFunction(_ input: String) throws -> CandidateResult? {
        let functions: [(String, (Double) -> Double, String)] = [
            ("sin", { sin($0 * .pi / 180) }, "sin"), // 使用角度制
            ("cos", { cos($0 * .pi / 180) }, "cos"),
            ("tan", { tan($0 * .pi / 180) }, "tan"),
            ("abs", abs, "abs"),
            ("floor", floor, "floor"),
            ("ceil", ceil, "ceil"),
            ("round", { round($0) }, "round"),
            ("exp", exp, "e^"),
        ]

        for (funcName, operation, displayName) in functions {
            let pattern = "^\(funcName)\\s*\\(?(-?\\d+\\.?\\d*)\\)?$"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let valueRange = Range(match.range(at: 1), in: input),
                  let value = Double(input[valueRange])
            else {
                continue
            }

            let result = operation(value)
            let formatted = formatResult(result)

            return .math(
                result: formatted,
                expression: "\(displayName)(\(formatResult(value)))",
                confidence: 0.95,
            )
        }

        return nil
    }

    /// 解析阶乘: "X!" 或 "X factorial"
    private func parseFactorial(_ input: String) throws -> CandidateResult? {
        let patterns = [
            #"^(\d+)\s*!$"#,
            #"^(\d+)\s+factorial$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let valueRange = Range(match.range(at: 1), in: input),
                  let value = Int(input[valueRange])
            else {
                continue
            }

            guard value >= 0, value <= 20 else {
                return .error(kind: .math, message: "Factorial only supports 0-20")
            }

            let result = factorial(value)
            let formatted = formatResult(Double(result))

            return .math(
                result: formatted,
                expression: "\(value)!",
                confidence: 0.95,
            )
        }

        return nil
    }

    private func factorial(_ n: Int) -> Int {
        if n <= 1 { return 1 }
        return n * factorial(n - 1)
    }

    // MARK: - 计算逻辑

    /// 计算表达式
    private func calculate(_ expression: String) throws -> Double {
        var expr = expression
            .replacingOccurrences(of: " ", with: "")

        // 预处理百分号
        expr = preprocessPercentage(expr)

        // 替换 ^ 为 ** 以便处理
        // 使用自定义解析器处理
        return try evaluate(expression: expr)
    }

    /// 预处理百分号
    /// - `A + B%` → `A + A * B / 100`
    /// - `A - B%` → `A - A * B / 100`
    /// - `B%` → `B / 100`
    private func preprocessPercentage(_ expr: String) -> String {
        var result = expr

        // 处理 A +/- B% 的情况
        // 使用正则匹配 number +/- number%
        let pattern = #"(\d+\.?\d*)\s*([+\-])\s*(\d+\.?\d*)%"#
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: range)

            // 从后往前替换，避免索引偏移
            for match in matches.reversed() {
                guard let aRange = Range(match.range(at: 1), in: result),
                      let opRange = Range(match.range(at: 2), in: result),
                      let bRange = Range(match.range(at: 3), in: result),
                      let fullRange = Range(match.range, in: result)
                else {
                    continue
                }

                let a = String(result[aRange])
                let op = String(result[opRange])
                let b = String(result[bRange])

                // A +/- B% → A +/- (A * B / 100)
                let replacement = "\(a)\(op)(\(a)*\(b)/100)"
                result.replaceSubrange(fullRange, with: replacement)
            }
        }

        // 处理单独的 B% 情况
        let singlePattern = #"(\d+\.?\d*)%"#
        if let regex = try? NSRegularExpression(pattern: singlePattern) {
            let range = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: range)

            for match in matches.reversed() {
                guard let numRange = Range(match.range(at: 1), in: result),
                      let fullRange = Range(match.range, in: result)
                else {
                    continue
                }

                let num = String(result[numRange])
                let replacement = "(\(num)/100)"
                result.replaceSubrange(fullRange, with: replacement)
            }
        }

        return result
    }

    /// 表达式求值（递归下降解析器）
    private func evaluate(expression: String) throws -> Double {
        var index = expression.startIndex
        return try parseExpression(expression, &index)
    }

    /// 解析表达式（处理加减）
    private func parseExpression(_ expr: String, _ index: inout String.Index) throws -> Double {
        var result = try parseTerm(expr, &index)

        while index < expr.endIndex {
            let char = expr[index]
            if char == "+" {
                index = expr.index(after: index)
                result += try parseTerm(expr, &index)
            } else if char == "-" {
                index = expr.index(after: index)
                result -= try parseTerm(expr, &index)
            } else {
                break
            }
        }

        return result
    }

    /// 解析项（处理乘除）
    private func parseTerm(_ expr: String, _ index: inout String.Index) throws -> Double {
        var result = try parsePower(expr, &index)

        while index < expr.endIndex {
            let char = expr[index]
            if char == "*" {
                index = expr.index(after: index)
                result *= try parsePower(expr, &index)
            } else if char == "/" {
                index = expr.index(after: index)
                let divisor = try parsePower(expr, &index)
                guard divisor != 0 else {
                    throw MathError.divisionByZero
                }
                result /= divisor
            } else {
                break
            }
        }

        return result
    }

    /// 解析幂运算
    private func parsePower(_ expr: String, _ index: inout String.Index) throws -> Double {
        let base = try parseFactor(expr, &index)

        if index < expr.endIndex, expr[index] == "^" {
            index = expr.index(after: index)
            let exponent = try parsePower(expr, &index) // 右结合
            return pow(base, exponent)
        }

        return base
    }

    /// 解析因子（数字或括号表达式）
    private func parseFactor(_ expr: String, _ index: inout String.Index) throws -> Double {
        // 跳过空格
        while index < expr.endIndex, expr[index] == " " {
            index = expr.index(after: index)
        }

        guard index < expr.endIndex else {
            throw MathError.unexpectedEnd
        }

        // 处理负号
        if expr[index] == "-" {
            index = expr.index(after: index)
            return try -parseFactor(expr, &index)
        }

        // 处理正号
        if expr[index] == "+" {
            index = expr.index(after: index)
            return try parseFactor(expr, &index)
        }

        // 处理括号
        if expr[index] == "(" {
            index = expr.index(after: index)
            let result = try parseExpression(expr, &index)

            guard index < expr.endIndex, expr[index] == ")" else {
                throw MathError.unmatchedParenthesis
            }
            index = expr.index(after: index)
            return result
        }

        // 解析数字
        return try parseNumber(expr, &index)
    }

    /// 解析数字
    private func parseNumber(_ expr: String, _ index: inout String.Index) throws -> Double {
        let startIndex = index
        var hasDecimal = false

        while index < expr.endIndex {
            let char = expr[index]
            if char.isNumber {
                index = expr.index(after: index)
            } else if char == ".", !hasDecimal {
                hasDecimal = true
                index = expr.index(after: index)
            } else {
                break
            }
        }

        let numberStr = String(expr[startIndex ..< index])
        guard let number = Double(numberStr) else {
            throw MathError.invalidNumber
        }

        return number
    }

    /// 格式化结果
    private func formatResult(_ value: Double) -> String {
        // 检查是否为整数
        if value.truncatingRemainder(dividingBy: 1) == 0, abs(value) < Double(Int.max) {
            return String(Int(value))
        }

        // 保留合理的小数位数（最多 8 位，去除尾部零）
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        formatter.minimumFractionDigits = 0
        formatter.usesGroupingSeparator = false

        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}

/// 数学计算错误
enum MathError: Error {
    case divisionByZero
    case unexpectedEnd
    case unmatchedParenthesis
    case invalidNumber
    case invalidExpression
}
