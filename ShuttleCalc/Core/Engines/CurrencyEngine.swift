//
//  CurrencyEngine.swift
//  ShuttleCalc
//
//  汇率换算引擎
//

import Foundation

/// 汇率换算引擎
/// 支持以下格式：
/// - 符号前置：$100、€50 to USD
/// - 符号后置：100$、100$ to JPY
/// - 代码格式：100 USD、100 USD to CNY
final class CurrencyEngine: Engine, Sendable {
    let kind: ResultKind = .currency

    /// 货币符号到代码的映射
    private static let symbolToCode: [Character: String] = [
        "$": "USD",
        "¥": "CNY",
        "€": "EUR",
        "£": "GBP",
    ]

    /// 支持的货币代码 (包括法币和加密货币)
    private static let supportedCodes = Set([
        // Fiat
        "USD", "CNY", "EUR", "GBP", "JPY", "HKD", "AUD", "CAD", "CHF", "SGD", "KRW",
        "INR", "RUB", "BRL", "ZAR", "MXN", "IDR", "TRY", "SAR", "THB",

        // Crypto
        "BTC", "ETH", "USDT", "BNB", "SOL", "USDC", "XRP", "ADA", "AVAX", "DOGE",
        "DOT", "TRX", "LINK", "MATIC", "LTC", "BCH", "UNI", "DAI", "ATOM", "ETC",
        "FIL", "XLM", "HBAR", "VET", "ICP", "NEAR", "AAVE", "QNT", "MKR",
    ])

    /// 默认目标货币
    private static let defaultTarget = "CNY"

    // MARK: - 正则模式

    /// 匹配符号前置格式：$100 或 $100 to CNY 或 $100 in CNY
    private static let symbolPrefixPattern = #"^([$¥€£])(\d+\.?\d*)\s*(?:(?:in|to)\s+([A-Za-z]{3,5}))?$"#

    /// 匹配符号后置格式：100$ 或 100$ to JPY 或 100$ in CNY
    private static let symbolSuffixPattern = #"^(\d+\.?\d*)([$¥€£])\s*(?:(?:in|to)\s+([A-Za-z]{3,5}))?$"#

    /// 匹配代码格式：100 USD 或 100 USD to CNY 或 5 btc in gbp
    private static let codePattern = #"^(\d+\.?\d*)\s*([A-Za-z]{3,5})\s*(?:(?:in|to)\s+([A-Za-z]{3,5}))?$"#

    private let service = ExchangeRateService.shared

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.trimmingCharacters(in: .whitespaces)

        // 尝试匹配符号前置格式：$100
        if let parsed = parseSymbolPrefixFormat(normalized) {
            return await convert(amount: parsed.amount, base: parsed.base, quote: parsed.quote)
        }

        // 尝试匹配符号后置格式：100$
        if let parsed = parseSymbolSuffixFormat(normalized) {
            return await convert(amount: parsed.amount, base: parsed.base, quote: parsed.quote)
        }

        // 尝试匹配代码格式：100 USD
        if let parsed = parseCodeFormat(normalized) {
            return await convert(amount: parsed.amount, base: parsed.base, quote: parsed.quote)
        }

        return nil
    }

    // MARK: - 解析方法

    /// 解析结果
    private struct ParsedCurrency {
        let amount: Double
        let base: String
        let quote: String
    }

    /// 解析符号前置格式：$100、$100 to CNY
    private func parseSymbolPrefixFormat(_ input: String) -> ParsedCurrency? {
        guard let regex = try? NSRegularExpression(pattern: Self.symbolPrefixPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let symbolRange = Range(match.range(at: 1), in: input),
              let amountRange = Range(match.range(at: 2), in: input)
        else {
            return nil
        }

        let symbol = input[symbolRange].first!
        guard let base = Self.symbolToCode[symbol],
              let amount = Double(input[amountRange])
        else {
            return nil
        }

        // 解析目标货币（可选）
        var quote = Self.defaultTarget
        if match.range(at: 3).location != NSNotFound,
           let quoteRange = Range(match.range(at: 3), in: input)
        {
            let quoteCode = String(input[quoteRange]).uppercased()
            if Self.supportedCodes.contains(quoteCode) {
                quote = quoteCode
            }
        }

        return ParsedCurrency(amount: amount, base: base, quote: quote)
    }

    /// 解析符号后置格式：100$、100$ to JPY
    private func parseSymbolSuffixFormat(_ input: String) -> ParsedCurrency? {
        guard let regex = try? NSRegularExpression(pattern: Self.symbolSuffixPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let amountRange = Range(match.range(at: 1), in: input),
              let symbolRange = Range(match.range(at: 2), in: input)
        else {
            return nil
        }

        let symbol = input[symbolRange].first!
        guard let base = Self.symbolToCode[symbol],
              let amount = Double(input[amountRange])
        else {
            return nil
        }

        // 解析目标货币（可选）
        var quote = Self.defaultTarget
        if match.range(at: 3).location != NSNotFound,
           let quoteRange = Range(match.range(at: 3), in: input)
        {
            let quoteCode = String(input[quoteRange]).uppercased()
            if Self.supportedCodes.contains(quoteCode) {
                quote = quoteCode
            }
        }

        return ParsedCurrency(amount: amount, base: base, quote: quote)
    }

    /// 解析代码格式：100 USD、100 USD to CNY
    private func parseCodeFormat(_ input: String) -> ParsedCurrency? {
        guard let regex = try? NSRegularExpression(pattern: Self.codePattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let amountRange = Range(match.range(at: 1), in: input),
              let baseRange = Range(match.range(at: 2), in: input)
        else {
            return nil
        }

        guard let amount = Double(input[amountRange]) else {
            return nil
        }

        let base = String(input[baseRange]).uppercased()
        guard Self.supportedCodes.contains(base) else {
            return nil
        }

        // 解析目标货币（可选）
        var quote = Self.defaultTarget
        if match.range(at: 3).location != NSNotFound,
           let quoteRange = Range(match.range(at: 3), in: input)
        {
            let quoteCode = String(input[quoteRange]).uppercased()
            if Self.supportedCodes.contains(quoteCode) {
                quote = quoteCode
            }
        }

        return ParsedCurrency(amount: amount, base: base, quote: quote)
    }

    // MARK: - 转换

    /// 执行货币转换
    private func convert(amount: Double, base: String, quote: String) async -> CandidateResult {
        let result = await service.getRate(base: base, quote: quote)

        switch result {
        case let .success(rateResult):
            let convertedAmount = amount * rateResult.rate
            let formatted = Formatters.formatCurrency(convertedAmount, currency: quote)

            return .currency(
                result: formatted,
                rate: rateResult.rate,
                sourceCurrency: base,
                targetCurrency: quote,
                isFromCache: rateResult.isFromCache,
                fetchedAt: rateResult.fetchedAt,
                confidence: 0.9,
            )

        case .failure:
            return .error(
                kind: .currency,
                message: "无法获取汇率",
                suggestion: "请检查网络连接后重试",
            )
        }
    }
}
