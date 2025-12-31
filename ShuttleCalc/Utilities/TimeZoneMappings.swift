//
//  TimeZoneMappings.swift
//  ShuttleCalc
//
//  时区别名映射
//  支持缩写、城市名、中文别名、IANA 标识符（大小写容错）
//  使用 NSLock 实现线程安全的缓存
//

import Foundation

/// 时区映射工具
enum TimeZoneMappings {
    // MARK: - 时区缩写映射

    /// 时区缩写到 IANA 标识符的映射（全大写 key）
    static let abbreviationToIdentifier: [String: String] = [
        // 常用缩写
        "UTC": "UTC",
        "GMT": "GMT",
        "JST": "Asia/Tokyo",
        "CST": "Asia/Shanghai", // 中国标准时间
        "PST": "America/Los_Angeles",
        "PDT": "America/Los_Angeles",
        "EST": "America/New_York",
        "EDT": "America/New_York",
        "MST": "America/Denver",
        "MDT": "America/Denver",
        "HST": "Pacific/Honolulu",
        "AKST": "America/Anchorage",
        "AKDT": "America/Anchorage",
        "AST": "America/Halifax",
        "ADT": "America/Halifax",
        "NST": "America/St_Johns",
        "NDT": "America/St_Johns",
        "BST": "Europe/London", // 英国夏令时
        "CET": "Europe/Paris",
        "CEST": "Europe/Paris",
        "EET": "Europe/Helsinki",
        "EEST": "Europe/Helsinki",
        "IST": "Asia/Kolkata", // 印度标准时间
        "KST": "Asia/Seoul",
        "HKT": "Asia/Hong_Kong",
        "SGT": "Asia/Singapore",
        "AEST": "Australia/Sydney",
        "AEDT": "Australia/Sydney",
        "AWST": "Australia/Perth",
        "NZST": "Pacific/Auckland",
        "NZDT": "Pacific/Auckland",
    ]

    // MARK: - 城市别名映射

    /// 英文城市别名/简称到 IANA 标识符的映射（全小写 key）
    static let cityAliasToIdentifier: [String: String] = [
        // 美国
        "sf": "America/Los_Angeles",
        "sanfrancisco": "America/Los_Angeles",
        "san francisco": "America/Los_Angeles",
        "la": "America/Los_Angeles",
        "losangeles": "America/Los_Angeles",
        "los angeles": "America/Los_Angeles",
        "nyc": "America/New_York",
        "ny": "America/New_York",
        "newyork": "America/New_York",
        "new york": "America/New_York",
        "chicago": "America/Chicago",
        "seattle": "America/Los_Angeles", // 修复：Seattle 使用 LA 时区
        "boston": "America/New_York",
        "miami": "America/New_York",
        "denver": "America/Denver",
        "austin": "America/Chicago",
        "dallas": "America/Chicago",
        "houston": "America/Chicago",
        "phoenix": "America/Phoenix",
        "vegas": "America/Los_Angeles",
        "lasvegas": "America/Los_Angeles",
        "las vegas": "America/Los_Angeles",
        // 欧洲
        "ldn": "Europe/London",
        "london": "Europe/London",
        "paris": "Europe/Paris",
        "berlin": "Europe/Berlin",
        "amsterdam": "Europe/Amsterdam",
        "madrid": "Europe/Madrid",
        "rome": "Europe/Rome",
        "milan": "Europe/Rome",
        "vienna": "Europe/Vienna",
        "moscow": "Europe/Moscow",
        "dublin": "Europe/Dublin",
        "zurich": "Europe/Zurich",
        "stockholm": "Europe/Stockholm",
        "oslo": "Europe/Oslo",
        "copenhagen": "Europe/Copenhagen",
        "helsinki": "Europe/Helsinki",
        "prague": "Europe/Prague",
        "warsaw": "Europe/Warsaw",
        "lisbon": "Europe/Lisbon",
        "barcelona": "Europe/Madrid",
        // 亚太
        "tokyo": "Asia/Tokyo",
        "tyo": "Asia/Tokyo",
        "osaka": "Asia/Tokyo",
        "seoul": "Asia/Seoul",
        "beijing": "Asia/Shanghai",
        "shanghai": "Asia/Shanghai",
        "hongkong": "Asia/Hong_Kong",
        "hong kong": "Asia/Hong_Kong",
        "hk": "Asia/Hong_Kong",
        "singapore": "Asia/Singapore",
        "sg": "Asia/Singapore",
        "taipei": "Asia/Taipei",
        "mumbai": "Asia/Kolkata",
        "delhi": "Asia/Kolkata",
        "bangalore": "Asia/Kolkata",
        "dubai": "Asia/Dubai",
        "bangkok": "Asia/Bangkok",
        "jakarta": "Asia/Jakarta",
        "manila": "Asia/Manila",
        "sydney": "Australia/Sydney",
        "syd": "Australia/Sydney",
        "melbourne": "Australia/Melbourne",
        "auckland": "Pacific/Auckland",
    ]

    // MARK: - 中文别名映射

    /// 中文别名到 IANA 标识符的映射
    static let chineseToIdentifier: [String: String] = [
        "北京": "Asia/Shanghai",
        "上海": "Asia/Shanghai",
        "香港": "Asia/Hong_Kong",
        "台北": "Asia/Taipei",
        "东京": "Asia/Tokyo",
        "首尔": "Asia/Seoul",
        "新加坡": "Asia/Singapore",
        "纽约": "America/New_York",
        "洛杉矶": "America/Los_Angeles",
        "旧金山": "America/Los_Angeles",
        "芝加哥": "America/Chicago",
        "伦敦": "Europe/London",
        "巴黎": "Europe/Paris",
        "柏林": "Europe/Berlin",
        "莫斯科": "Europe/Moscow",
        "悉尼": "Australia/Sydney",
        "墨尔本": "Australia/Melbourne",
        "奥克兰": "Pacific/Auckland",
        "迪拜": "Asia/Dubai",
        "孟买": "Asia/Kolkata",
        "曼谷": "Asia/Bangkok",
    ]

    // MARK: - IANA 标识符大小写容错索引

    /// 小写 IANA 标识符到正确大小写的映射（延迟初始化）
    private static let ianaLookup: [String: String] = {
        var lookup: [String: String] = [:]
        for identifier in TimeZone.knownTimeZoneIdentifiers {
            lookup[identifier.lowercased()] = identifier
        }
        return lookup
    }()

    // MARK: - 缓存

    /// 线程安全的时区缓存
    private static let cache = TimeZoneCache()

    /// 时区缓存类（NSLock 保证线程安全）
    private final class TimeZoneCache: @unchecked Sendable {
        private var storage: [String: TimeZone] = [:]
        private let lock = NSLock()

        func get(_ key: String) -> TimeZone? {
            lock.lock()
            defer { lock.unlock() }
            return storage[key]
        }

        func set(_ key: String, value: TimeZone) {
            lock.lock()
            defer { lock.unlock() }
            storage[key] = value
        }
    }

    // MARK: - 公共 API

    /// 根据输入查找时区（保留大小写，支持 IANA 标识符大小写容错）
    /// - Parameter input: 时区缩写、IANA 标识符或别名
    /// - Returns: Foundation TimeZone 对象，如果找不到则返回 nil
    static func findTimeZonePreservingCase(_ input: String) -> TimeZone? {
        let normalized = input.trimmingCharacters(in: .whitespaces)

        // 检查缓存
        if let cached = cache.get(normalized) {
            return cached
        }

        // 查找时区
        if let tz = lookupTimeZone(normalized) {
            cache.set(normalized, value: tz)
            return tz
        }

        return nil
    }

    /// 向后兼容的查找方法
    static func findTimeZone(_ input: String) -> TimeZone? {
        findTimeZonePreservingCase(input)
    }

    // MARK: - 内部查找逻辑

    private static func lookupTimeZone(_ input: String) -> TimeZone? {
        // 1. 尝试直接作为 IANA 标识符（原始大小写）
        if let tz = TimeZone(identifier: input) {
            return tz
        }

        // 2. 尝试 IANA 标识符大小写容错
        // 用户输入 "asia/tokyo" 也能匹配到 "Asia/Tokyo"
        let lowercased = input.lowercased()
        if let correctIdentifier = ianaLookup[lowercased],
           let tz = TimeZone(identifier: correctIdentifier)
        {
            return tz
        }

        // 3. 尝试缩写映射（大写）
        let uppercased = input.uppercased()
        if let identifier = abbreviationToIdentifier[uppercased],
           let tz = TimeZone(identifier: identifier)
        {
            return tz
        }

        // 4. 尝试英文城市别名（小写）
        if let identifier = cityAliasToIdentifier[lowercased],
           let tz = TimeZone(identifier: identifier)
        {
            return tz
        }

        // 5. 尝试中文别名（原始输入）
        if let identifier = chineseToIdentifier[input],
           let tz = TimeZone(identifier: identifier)
        {
            return tz
        }

        // 6. 尝试系统缩写
        if let tz = TimeZone(abbreviation: uppercased) {
            return tz
        }

        // 7. 尝试 UTC 偏移格式：utc+8, utc-5, gmt+8 等
        if let tz = parseUTCOffset(input) {
            return tz
        }

        return nil
    }

    /// 解析 UTC/GMT 偏移格式
    private static func parseUTCOffset(_ input: String) -> TimeZone? {
        let lower = input.lowercased()

        // 匹配 utc+8, utc-5, gmt+8, gmt-5:30 等格式
        let pattern = /^(utc|gmt)([+-])(\d{1,2})(?::(\d{2}))?$/

        guard let match = try? pattern.wholeMatch(in: lower) else {
            return nil
        }

        let sign = match.2 == "+" ? 1 : -1
        guard let hours = Int(match.3) else { return nil }
        let minutes = match.4.map { Int($0) ?? 0 } ?? 0

        let totalSeconds = sign * (hours * 3600 + minutes * 60)
        return TimeZone(secondsFromGMT: totalSeconds)
    }

    // MARK: - 显示名称

    /// 获取时区的显示名称
    /// - Parameter timeZone: 时区对象
    /// - Returns: 简短的显示名称
    static func displayName(for timeZone: TimeZone) -> String {
        // 优先使用缩写
        if let abbr = timeZone.abbreviation() {
            return abbr
        }

        // 否则使用标识符的最后部分
        let identifier = timeZone.identifier
        if let lastPart = identifier.split(separator: "/").last {
            return String(lastPart).replacingOccurrences(of: "_", with: " ")
        }

        return identifier
    }
}
