//
//  RateCacheStore.swift
//  ShuttleCalc
//
//  汇率缓存存储
//

import Foundation

/// 缓存的汇率数据
struct CachedRate: Codable {
    let rate: Double
    let fetchedAt: Date

    /// 缓存是否过期（TTL: 12小时）
    var isExpired: Bool {
        Date().timeIntervalSince(fetchedAt) > 12 * 60 * 60
    }
}

/// 汇率缓存存储
final class RateCacheStore: Sendable {
    static let shared = RateCacheStore()

    private let userDefaults = UserDefaults.standard
    private let keyPrefix = "rate_"

    private init() {}

    /// 生成缓存键
    private func cacheKey(base: String, quote: String) -> String {
        "\(keyPrefix)\(base.uppercased())_\(quote.uppercased())"
    }

    /// 获取缓存的汇率
    /// - Parameters:
    ///   - base: 源货币代码
    ///   - quote: 目标货币代码
    /// - Returns: 缓存的汇率数据，如果不存在则返回 nil
    func getRate(base: String, quote: String) -> CachedRate? {
        let key = cacheKey(base: base, quote: quote)

        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }

        do {
            let cached = try JSONDecoder().decode(CachedRate.self, from: data)
            return cached
        } catch {
            return nil
        }
    }

    /// 保存汇率到缓存
    /// - Parameters:
    ///   - rate: 汇率
    ///   - base: 源货币代码
    ///   - quote: 目标货币代码
    func saveRate(_ rate: Double, base: String, quote: String) {
        let key = cacheKey(base: base, quote: quote)
        let cached = CachedRate(rate: rate, fetchedAt: Date())

        do {
            let data = try JSONEncoder().encode(cached)
            userDefaults.set(data, forKey: key)
        } catch {
            // 忽略编码错误
        }
    }

    /// 清除所有缓存
    func clearAll() {
        let keys = userDefaults.dictionaryRepresentation().keys.filter { $0.hasPrefix(keyPrefix) }
        keys.forEach { userDefaults.removeObject(forKey: $0) }
    }
}
