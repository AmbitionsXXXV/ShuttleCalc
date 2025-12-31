//
//  Formatters.swift
//  ShuttleCalc
//
//  格式化工具集
//  提供时间、日期、货币、数字的格式化方法
//

import Foundation

/// 格式化工具集
enum Formatters {
    // MARK: - 时间格式化

    /// 格式化时间为 24 小时制 (HH:mm)
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    /// - Returns: 格式化后的时间字符串
    static func formatTime24(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    /// 格式化时间为 12 小时制 (h:mm a)
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    /// - Returns: 格式化后的时间字符串
    static func formatTime12(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: date)
    }

    /// 格式化短日期 - 中文 (M月d日)
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    /// - Returns: 格式化后的日期字符串
    static func formatShortDate(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日"
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }

    /// 格式化短日期 - 英文 (MMM d)
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    /// - Returns: 格式化后的日期字符串
    static func formatShortDateEN(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: date)
    }

    /// 格式化完整日期时间
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    /// - Returns: 格式化后的日期时间字符串
    static func formatFullDateTime(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日 HH:mm"
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }

    // MARK: - 向后兼容的 DateFormatter（用于需要特定格式的场景）

    /// 时间格式化器（HH:mm）- 向后兼容
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    /// 时间格式化器（h:mm a）- 向后兼容
    static let time12Formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    /// 日期格式化器（M月d日）- 向后兼容
    static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter
    }()

    /// 完整日期时间格式化器 - 向后兼容
    static let fullDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日 HH:mm"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter
    }()

    /// 格式化时间（智能选择格式）
    /// - Parameters:
    ///   - date: 日期
    ///   - timeZone: 时区
    ///   - referenceDate: 参考日期（用于判断是否跨天）
    /// - Returns: 格式化后的时间字符串和是否跨天
    static func formatTime(
        _ date: Date,
        in timeZone: TimeZone,
        referenceDate: Date? = nil,
    ) -> (time: String, crossDay: Bool, dateInfo: String?) {
        let timeStr = formatTime24(date, in: timeZone)

        // 检查是否跨天
        var crossDay = false
        var dateInfo: String? = nil

        if let refDate = referenceDate {
            let refCalendar = Calendar.current
            let sourceDay = refCalendar.component(.day, from: refDate)

            var targetCalendar = Calendar.current
            targetCalendar.timeZone = timeZone
            let targetDay = targetCalendar.component(.day, from: date)

            if sourceDay != targetDay {
                crossDay = true
                dateInfo = formatShortDate(date, in: timeZone)
            }
        }

        return (timeStr, crossDay, dateInfo)
    }

    // MARK: - 货币格式化

    /// 货币符号映射
    static let currencySymbols: [String: String] = [
        "USD": "$",
        "CNY": "¥",
        "EUR": "€",
        "GBP": "£",
        "JPY": "¥",
    ]

    /// 格式化货币金额
    /// - Parameters:
    ///   - amount: 金额
    ///   - currency: 货币代码
    /// - Returns: 格式化后的金额字符串
    static func formatCurrency(_ amount: Double, currency: String) -> String {
        let code = currency.uppercased()
        let symbol = currencySymbols[code]

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal

        // 日元不显示小数
        if code == "JPY" {
            formatter.maximumFractionDigits = 0
            formatter.minimumFractionDigits = 0
        } else if abs(amount) < 0.000001 {
            // 极小值
            formatter.maximumFractionDigits = 8
            formatter.minimumFractionDigits = 2
        } else if abs(amount) < 0.01 {
            // 较小值
            formatter.maximumFractionDigits = 6
            formatter.minimumFractionDigits = 2
        } else {
            // 常规金额
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        }

        let formatted = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)

        if let symbol {
            return "\(symbol)\(formatted)"
        } else {
            return "\(formatted) \(code)"
        }
    }

    // MARK: - 数字格式化

    /// 格式化数字（智能处理小数位）
    static func formatNumber(_ value: Double, maxDecimals: Int = 8) -> String {
        // 检查是否为整数
        if value.truncatingRemainder(dividingBy: 1) == 0, abs(value) < Double(Int.max) {
            return String(Int(value))
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = maxDecimals
        formatter.minimumFractionDigits = 0
        formatter.usesGroupingSeparator = false

        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}
