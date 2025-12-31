//
//  ExchangeRateAPIClient.swift
//  ShuttleCalc
//
//  汇率 API 客户端
//

import Foundation

/// 汇率 API 响应
struct ExchangeRateResponse: Decodable {
    let date: String
    // 由于 JSON 的结构是 {"date": "...", "usd": {...}}，其中 "usd" 是动态的键名
    // 我们需要自定义解码逻辑或使用字典来接收
    let rates: [String: [String: Double]]

    struct CodingKeys: CodingKey {
        var stringValue: String
        var intValue: Int?

        init?(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue _: Int) {
            nil
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // 解析日期
        if let dateKey = CodingKeys(stringValue: "date"),
           let dateStr = try? container.decode(String.self, forKey: dateKey)
        {
            date = dateStr
        } else {
            date = ""
        }

        // 解析所有其他键作为汇率字典
        var ratesDict: [String: [String: Double]] = [:]
        for key in container.allKeys {
            if key.stringValue != "date" {
                if let currencyRates = try? container.decode([String: Double].self, forKey: key) {
                    ratesDict[key.stringValue] = currencyRates
                }
            }
        }
        rates = ratesDict
    }

    /// 获取汇率
    func getRate(base: String, quote: String) -> Double? {
        // API 返回的键通常是小写的
        rates[base.lowercased()]?[quote.lowercased()]
    }
}

/// 汇率 API 错误
enum ExchangeRateError: Error {
    case invalidURL
    case networkError(Error)
    case invalidResponse
    case rateNotFound
}

/// 汇率 API 客户端
final class ExchangeRateAPIClient: Sendable {
    static let shared = ExchangeRateAPIClient()

    /// 使用 currency-api
    /// 包含法币和加密货币数据
    private let baseURL = "https://latest.currency-api.pages.dev/v1/currencies"

    private init() {}

    /// 获取汇率
    /// - Parameters:
    ///   - base: 源货币代码
    ///   - quote: 目标货币代码
    /// - Returns: 汇率
    func fetchRate(base: String, quote: String) async throws -> Double {
        // 构建 URL
        guard let url = URL(string: "\(baseURL)/\(base.lowercased()).json") else {
            throw ExchangeRateError.invalidURL
        }

        // 发起请求
        let (data, response) = try await URLSession.shared.data(from: url)

        // 检查响应状态
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else {
            throw ExchangeRateError.invalidResponse
        }

        // 解析响应
        let decoded = try JSONDecoder().decode(ExchangeRateResponse.self, from: data)

        // 获取目标货币汇率
        guard let rate = decoded.getRate(base: base, quote: quote) else {
            throw ExchangeRateError.rateNotFound
        }

        return rate
    }
}
