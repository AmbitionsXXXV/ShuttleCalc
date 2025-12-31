//
//  TimeZoneMappings.swift
//  ShuttleCalc
//
//  时区别名映射
//

import Foundation

/// 时区映射工具
enum TimeZoneMappings {
    /// 时区缩写到 IANA 标识符的映射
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

    /// 根据输入查找时区
    /// - Parameter input: 时区缩写、IANA 标识符或中文别名
    /// - Returns: Foundation TimeZone 对象，如果找不到则返回 nil
    static func findTimeZone(_ input: String) -> TimeZone? {
        let normalized = input.trimmingCharacters(in: .whitespaces)

        // 1. 尝试直接作为 IANA 标识符
        if let tz = TimeZone(identifier: normalized) {
            return tz
        }

        // 2. 尝试缩写映射（大写）
        let uppercased = normalized.uppercased()
        if let identifier = abbreviationToIdentifier[uppercased],
           let tz = TimeZone(identifier: identifier)
        {
            return tz
        }

        // 3. 尝试中文别名
        if let identifier = chineseToIdentifier[normalized],
           let tz = TimeZone(identifier: identifier)
        {
            return tz
        }

        // 4. 尝试系统缩写
        if let tz = TimeZone(abbreviation: uppercased) {
            return tz
        }

        return nil
    }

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
