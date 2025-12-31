//
//  ExchangeRateService.swift
//  ShuttleCalc
//
//  汇率服务（整合 API 和缓存）
//

import Foundation

/// 汇率查询结果
struct ExchangeRateResult {
    let rate: Double
    let isFromCache: Bool
    let fetchedAt: Date
}

/// 汇率服务
final class ExchangeRateService: Sendable {
    static let shared = ExchangeRateService()

    private let apiClient = ExchangeRateAPIClient.shared
    private let cacheStore = RateCacheStore.shared

    private init() {}

    /// 获取汇率（优先使用缓存，缓存过期或不存在时请求 API）
    /// - Parameters:
    ///   - base: 源货币代码
    ///   - quote: 目标货币代码
    /// - Returns: 汇率结果
    func getRate(base: String, quote: String) async -> Result<ExchangeRateResult, Error> {
        let normalizedBase = base.uppercased()
        let normalizedQuote = quote.uppercased()

        // 相同货币直接返回 1
        if normalizedBase == normalizedQuote {
            return .success(ExchangeRateResult(
                rate: 1.0,
                isFromCache: false,
                fetchedAt: Date(),
            ))
        }

        // 检查缓存
        if let cached = cacheStore.getRate(base: normalizedBase, quote: normalizedQuote),
           !cached.isExpired
        {
            return .success(ExchangeRateResult(
                rate: cached.rate,
                isFromCache: true,
                fetchedAt: cached.fetchedAt,
            ))
        }

        // 请求 API
        do {
            let rate = try await apiClient.fetchRate(base: normalizedBase, quote: normalizedQuote)

            // 保存到缓存
            cacheStore.saveRate(rate, base: normalizedBase, quote: normalizedQuote)

            return .success(ExchangeRateResult(
                rate: rate,
                isFromCache: false,
                fetchedAt: Date(),
            ))
        } catch {
            // 网络失败时尝试使用过期缓存
            if let cached = cacheStore.getRate(base: normalizedBase, quote: normalizedQuote) {
                return .success(ExchangeRateResult(
                    rate: cached.rate,
                    isFromCache: true,
                    fetchedAt: cached.fetchedAt,
                ))
            }

            // 无缓存可用，返回错误
            return .failure(error)
        }
    }
}
