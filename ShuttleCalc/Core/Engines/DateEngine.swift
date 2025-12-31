//
//  DateEngine.swift
//  ShuttleCalc
//
//  自然语言日期解析引擎 - 优化版
//  支持 today, tomorrow, yesterday, next/last week/month/year
//  支持 weekday (monday, sunday), weekday in X weeks
//  支持 本周周一, 下周五 等中文格式
//

import Foundation

/// 自然语言日期查询引擎
/// 支持常见的日期表达方式
final class DateEngine: Engine, Sendable {
    let kind: ResultKind = .date

    // MARK: - 星期映射

    /// 英文星期名到 weekday 值的映射 (Sunday = 1, Saturday = 7)
    private static let weekdayMap: [String: Int] = [
        "sunday": 1, "sun": 1,
        "monday": 2, "mon": 2,
        "tuesday": 3, "tue": 3, "tues": 3,
        "wednesday": 4, "wed": 4,
        "thursday": 5, "thu": 5, "thur": 5, "thurs": 5,
        "friday": 6, "fri": 6,
        "saturday": 7, "sat": 7,
    ]

    /// 中文星期名到 weekday 值的映射
    /// 包含完整格式（周一、星期一）和简写格式（一、二、三...）
    private static let weekdayCNMap: [String: Int] = [
        // 完整格式
        "周日": 1, "周天": 1, "星期日": 1, "星期天": 1,
        "周一": 2, "星期一": 2,
        "周二": 3, "星期二": 3,
        "周三": 4, "星期三": 4,
        "周四": 5, "星期四": 5,
        "周五": 6, "星期五": 6,
        "周六": 7, "星期六": 7,
        // 简写格式（用于 "下周一" -> "下周" + "一" 的场景）
        "日": 1, "天": 1,
        "一": 2,
        "二": 3,
        "三": 4,
        "四": 5,
        "五": 6,
        "六": 7,
    ]

    // MARK: - 日期模式

    /// 支持的日期关键词
    private enum DatePattern: String, CaseIterable {
        // 基础
        case today
        case tomorrow
        case yesterday

        // Next 系列
        case nextWeek = "next week"
        case nextMonth = "next month"
        case nextYear = "next year"

        // Last 系列
        case lastWeek = "last week"
        case lastMonth = "last month"
        case lastYear = "last year"

        // This 系列
        case thisWeek = "this week"
        case thisMonth = "this month"
        case thisYear = "this year"

        // 中文支持
        case todayCN = "今天"
        case tomorrowCN = "明天"
        case yesterdayCN = "昨天"
        case nextWeekCN = "下周"
        case nextMonthCN = "下个月"
        case nextYearCN = "明年"
        case lastWeekCN = "上周"
        case lastMonthCN = "上个月"
        case lastYearCN = "去年"
        case thisWeekCN = "本周"
        case thisMonthCN = "这个月"
        case thisYearCN = "今年"

        // 后天/大后天
        case dayAfterTomorrow = "day after tomorrow"
        case dayAfterTomorrowCN = "后天"
        case twoDaysAfterTomorrowCN = "大后天"
        case dayBeforeYesterday = "day before yesterday"
        case dayBeforeYesterdayCN = "前天"
    }

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // 1. 尝试匹配所有日期模式
        for pattern in DatePattern.allCases {
            if normalized == pattern.rawValue.lowercased() {
                return createResult(for: pattern)
            }
        }

        // 2. 尝试匹配单独的星期名 (monday, sunday 等)
        if let result = parseWeekday(normalized) {
            return result
        }

        // 3. 尝试匹配 "<weekday> in X weeks" (monday in 3 weeks)
        if let result = parseWeekdayInWeeks(normalized) {
            return result
        }

        // 4. 尝试匹配中文周格式 (本周周一, 下周五, 上周三)
        if let result = parseChineseWeekday(input.trimmingCharacters(in: .whitespaces)) {
            return result
        }

        // 5. 尝试匹配 "next/this/last <weekday>"
        if let result = parseRelativeWeekday(normalized) {
            return result
        }

        // 6. 尝试匹配 "in X days" / "X days ago" / "X days later"
        if let result = parseRelativeDays(normalized) {
            return result
        }

        // 7. 尝试匹配 "in X weeks/months/years"
        if let result = parseRelativeUnits(normalized) {
            return result
        }

        return nil
    }

    // MARK: - 星期解析

    /// 解析单独的星期名 (monday, sunday 等) - 返回本周的那一天或下周（如果已过）
    private func parseWeekday(_ input: String) -> CandidateResult? {
        guard let targetWeekday = Self.weekdayMap[input] else {
            return nil
        }

        let calendar = Calendar.current
        let now = Date()
        let currentWeekday = calendar.component(.weekday, from: now)

        // 计算到目标星期几的天数差
        var daysToAdd = targetWeekday - currentWeekday
        if daysToAdd <= 0 {
            // 如果今天已经是或过了那天，跳到下周
            daysToAdd += 7
        }

        guard let targetDate = calendar.date(byAdding: .day, value: daysToAdd, to: now) else {
            return nil
        }

        let resultText = formatDate(targetDate, style: .medium)
        let fullDate = formatFullDate(targetDate)

        return .date(
            result: resultText,
            dateDescription: input.capitalized,
            fullDate: fullDate,
            confidence: 0.9,
        )
    }

    /// 解析 "monday in 3 weeks" 格式
    private func parseWeekdayInWeeks(_ input: String) -> CandidateResult? {
        // Pattern: <weekday> in X week(s)
        let pattern = /^(\w+)\s+in\s+(\d+)\s*weeks?$/

        guard let match = try? pattern.wholeMatch(in: input) else {
            return nil
        }

        let weekdayStr = String(match.1)
        guard let weeksCount = Int(match.2),
              let targetWeekday = Self.weekdayMap[weekdayStr]
        else {
            return nil
        }

        let calendar = Calendar.current
        let now = Date()

        // 先移动到 X 周后
        guard let futureDate = calendar.date(byAdding: .weekOfYear, value: weeksCount, to: now) else {
            return nil
        }

        // 找到那周的目标星期几
        let futureWeekday = calendar.component(.weekday, from: futureDate)
        let daysToAdd = targetWeekday - futureWeekday

        guard let targetDate = calendar.date(byAdding: .day, value: daysToAdd, to: futureDate) else {
            return nil
        }

        let resultText = formatDate(targetDate, style: .medium)
        let fullDate = formatFullDate(targetDate)
        let weekdayName = weekdayStr.capitalized

        return .date(
            result: resultText,
            dateDescription: "\(weekdayName) in \(weeksCount) weeks",
            fullDate: fullDate,
            confidence: 0.9,
        )
    }

    /// 解析中文周格式: 本周周一, 下周五, 上周三, 下下周一, 本周一, 下周一
    /// 支持格式：
    /// - "下下周X" / "上上周X" (两周后/前)
    /// - "下周X" / "上周X" (一周后/前)
    /// - "本周X" / "这周X" (本周)
    /// - "下X" / "上X" / "本X" / "这X" (简写)
    private func parseChineseWeekday(_ input: String) -> CandidateResult? {
        var remaining = input
        var weeksOffset = 0
        var prefix = ""

        // 定义周偏移前缀，按长度从长到短排列（优先匹配更长的）
        let weekPrefixes: [(pattern: String, offset: Int)] = [
            ("下下周", 2),
            ("上上周", -2),
            ("下周", 1),
            ("上周", -1),
            ("本周", 0),
            ("这周", 0),
            ("下下", 2), // 简写：下下周一 -> 下下 + 周一
            ("上上", -2),
            ("下", 1),
            ("上", -1),
            ("本", 0),
            ("这", 0),
        ]

        // 检查周偏移前缀
        for (pattern, offset) in weekPrefixes {
            if remaining.hasPrefix(pattern) {
                weeksOffset = offset
                remaining = String(remaining.dropFirst(pattern.count))
                prefix = pattern
                break
            }
        }

        // 尝试匹配星期名
        var targetWeekday: Int?
        var weekdayName = ""

        for (name, weekday) in Self.weekdayCNMap {
            if remaining == name {
                targetWeekday = weekday
                weekdayName = name
                break
            }
        }

        guard let targetWeekday else {
            return nil
        }

        let calendar = Calendar.current
        let now = Date()

        // 移动到目标周
        guard let weekDate = calendar.date(byAdding: .weekOfYear, value: weeksOffset, to: now) else {
            return nil
        }

        // 找到那周的目标星期几
        let currentWeekday = calendar.component(.weekday, from: weekDate)
        let daysToAdd = targetWeekday - currentWeekday

        guard let targetDate = calendar.date(byAdding: .day, value: daysToAdd, to: weekDate) else {
            return nil
        }

        let resultText = formatDate(targetDate, style: .medium)
        let fullDate = formatFullDate(targetDate)

        return .date(
            result: resultText,
            dateDescription: "\(prefix)\(weekdayName)",
            fullDate: fullDate,
            confidence: 0.95,
        )
    }

    /// 解析 "next/this/last <weekday>" 格式
    /// 语义说明：
    /// - "next monday": 下一个周一（如果今天是周一则指下周一）
    /// - "this monday": 本周周一（可能是过去的日期）
    /// - "last monday": 上一个周一（如果今天是周一则指上周一）
    private func parseRelativeWeekday(_ input: String) -> CandidateResult? {
        // Pattern: next/this/last <weekday>
        let pattern = /^(next|this|last)\s+(\w+)$/

        guard let match = try? pattern.wholeMatch(in: input) else {
            return nil
        }

        let modifier = String(match.1)
        let weekdayStr = String(match.2)

        guard let targetWeekday = Self.weekdayMap[weekdayStr] else {
            return nil
        }

        let calendar = Calendar.current
        let now = Date()
        let currentWeekday = calendar.component(.weekday, from: now)

        // 计算目标星期几与当前星期几的差值
        let diff = targetWeekday - currentWeekday
        var daysToAdd: Int

        switch modifier {
        case "next":
            // "next <weekday>": 下一个该星期几
            // 如果 diff > 0，说明本周还没到，取本周的（距离最近的下一个）
            // 如果 diff <= 0，说明本周已过或就是今天，取下周的
            if diff > 0 {
                daysToAdd = diff
            } else {
                daysToAdd = diff + 7
            }

        case "this":
            // "this <weekday>": 本周的该星期几（可能是过去的日期）
            daysToAdd = diff

        case "last":
            // "last <weekday>": 上一个该星期几
            // 如果 diff < 0，说明本周已过，取本周的（距离最近的上一个）
            // 如果 diff >= 0，说明本周还没到或就是今天，取上周的
            if diff < 0 {
                daysToAdd = diff
            } else {
                daysToAdd = diff - 7
            }

        default:
            return nil
        }

        guard let targetDate = calendar.date(byAdding: .day, value: daysToAdd, to: now) else {
            return nil
        }

        let resultText = formatDate(targetDate, style: .medium)
        let fullDate = formatFullDate(targetDate)
        let weekdayName = weekdayStr.capitalized

        return .date(
            result: resultText,
            dateDescription: "\(modifier) \(weekdayName)",
            fullDate: fullDate,
            confidence: 0.9,
        )
    }

    // MARK: - 日期计算

    private func createResult(for pattern: DatePattern) -> CandidateResult {
        let calendar = Calendar.current
        let now = Date()

        var targetDate: Date
        var resultText: String

        switch pattern {
        // 基础日期
        case .today, .todayCN:
            targetDate = now
            resultText = formatDate(now, style: .full)

        case .tomorrow, .tomorrowCN:
            targetDate = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            resultText = formatDate(targetDate, style: .full)

        case .yesterday, .yesterdayCN:
            targetDate = calendar.date(byAdding: .day, value: -1, to: now) ?? now
            resultText = formatDate(targetDate, style: .full)

        case .dayAfterTomorrow, .dayAfterTomorrowCN:
            targetDate = calendar.date(byAdding: .day, value: 2, to: now) ?? now
            resultText = formatDate(targetDate, style: .full)

        case .twoDaysAfterTomorrowCN:
            targetDate = calendar.date(byAdding: .day, value: 3, to: now) ?? now
            resultText = formatDate(targetDate, style: .full)

        case .dayBeforeYesterday, .dayBeforeYesterdayCN:
            targetDate = calendar.date(byAdding: .day, value: -2, to: now) ?? now
            resultText = formatDate(targetDate, style: .full)

        // Next 系列
        case .nextWeek, .nextWeekCN:
            targetDate = calendar.date(byAdding: .weekOfYear, value: 1, to: now) ?? now
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: targetDate)) ?? targetDate
            resultText = formatWeekRange(weekStart)

        case .nextMonth, .nextMonthCN:
            targetDate = calendar.date(byAdding: .month, value: 1, to: now) ?? now
            let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: targetDate)) ?? targetDate
            resultText = formatMonthYear(firstOfMonth)
            targetDate = firstOfMonth

        case .nextYear, .nextYearCN:
            targetDate = calendar.date(byAdding: .year, value: 1, to: now) ?? now
            let firstOfYear = calendar.date(from: calendar.dateComponents([.year], from: targetDate)) ?? targetDate
            resultText = formatYear(firstOfYear)
            targetDate = firstOfYear

        // Last 系列
        case .lastWeek, .lastWeekCN:
            targetDate = calendar.date(byAdding: .weekOfYear, value: -1, to: now) ?? now
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: targetDate)) ?? targetDate
            resultText = formatWeekRange(weekStart)

        case .lastMonth, .lastMonthCN:
            targetDate = calendar.date(byAdding: .month, value: -1, to: now) ?? now
            let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: targetDate)) ?? targetDate
            resultText = formatMonthYear(firstOfMonth)
            targetDate = firstOfMonth

        case .lastYear, .lastYearCN:
            targetDate = calendar.date(byAdding: .year, value: -1, to: now) ?? now
            let firstOfYear = calendar.date(from: calendar.dateComponents([.year], from: targetDate)) ?? targetDate
            resultText = formatYear(firstOfYear)
            targetDate = firstOfYear

        // This 系列
        case .thisWeek, .thisWeekCN:
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) ?? now
            targetDate = weekStart
            resultText = formatWeekRange(weekStart)

        case .thisMonth, .thisMonthCN:
            let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
            targetDate = firstOfMonth
            resultText = formatMonthYear(firstOfMonth)

        case .thisYear, .thisYearCN:
            let firstOfYear = calendar.date(from: calendar.dateComponents([.year], from: now)) ?? now
            targetDate = firstOfYear
            resultText = formatYear(firstOfYear)
        }

        let fullDate = formatFullDate(targetDate)

        return .date(
            result: resultText,
            dateDescription: pattern.rawValue,
            fullDate: fullDate,
            confidence: 0.95,
        )
    }

    // MARK: - 相对日期解析

    /// 解析 "in X days" / "X days ago" / "X days later"
    private func parseRelativeDays(_ input: String) -> CandidateResult? {
        // Pattern: "X days ago" or "X days later" or "in X days"
        let patterns = [
            #"^(\d+)\s*days?\s+ago$"#,
            #"^(\d+)\s*days?\s+later$"#,
            #"^in\s+(\d+)\s*days?$"#,
        ]

        for (index, pattern) in patterns.enumerated() {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let numRange = Range(match.range(at: 1), in: input),
                  let days = Int(input[numRange])
            else {
                continue
            }

            let calendar = Calendar.current
            let now = Date()

            // index 0 = ago (negative), index 1 or 2 = later/in (positive)
            let direction = index == 0 ? -1 : 1

            guard let targetDate = calendar.date(byAdding: .day, value: days * direction, to: now) else {
                continue
            }

            let resultText = formatDate(targetDate, style: .full)
            let fullDate = formatFullDate(targetDate)

            return .date(
                result: resultText,
                dateDescription: input,
                fullDate: fullDate,
                confidence: 0.9,
            )
        }

        return nil
    }

    /// 解析 "in X weeks/months/years" / "X weeks/months/years ago"
    private func parseRelativeUnits(_ input: String) -> CandidateResult? {
        let patterns: [(String, Calendar.Component)] = [
            (#"^(\d+)\s*weeks?\s+ago$"#, .weekOfYear),
            (#"^(\d+)\s*months?\s+ago$"#, .month),
            (#"^(\d+)\s*years?\s+ago$"#, .year),
            (#"^in\s+(\d+)\s*weeks?$"#, .weekOfYear),
            (#"^in\s+(\d+)\s*months?$"#, .month),
            (#"^in\s+(\d+)\s*years?$"#, .year),
            (#"^(\d+)\s*weeks?\s+later$"#, .weekOfYear),
            (#"^(\d+)\s*months?\s+later$"#, .month),
            (#"^(\d+)\s*years?\s+later$"#, .year),
        ]

        for (pattern, component) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(input.startIndex..., in: input)
            guard let match = regex.firstMatch(in: input, range: range),
                  let numRange = Range(match.range(at: 1), in: input),
                  let value = Int(input[numRange])
            else {
                continue
            }

            let calendar = Calendar.current
            let now = Date()

            // "ago" patterns are at indices 0, 1, 2
            let isAgo = pattern.contains("ago")
            let direction = isAgo ? -1 : 1

            guard let targetDate = calendar.date(byAdding: component, value: value * direction, to: now) else {
                continue
            }

            let resultText: String
            switch component {
            case .weekOfYear:
                let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: targetDate)) ?? targetDate
                resultText = formatWeekRange(weekStart)
            case .month:
                let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: targetDate)) ?? targetDate
                resultText = formatMonthYear(firstOfMonth)
            case .year:
                resultText = formatYear(targetDate)
            default:
                resultText = formatDate(targetDate, style: .full)
            }

            let fullDate = formatFullDate(targetDate)

            return .date(
                result: resultText,
                dateDescription: input,
                fullDate: fullDate,
                confidence: 0.85,
            )
        }

        return nil
    }

    // MARK: - 格式化方法

    private enum DateStyle {
        case full // "Tuesday, December 31, 2024"
        case medium // "Dec 31, 2024"
        case short // "12/31/24"
    }

    private func formatDate(_ date: Date, style: DateStyle) -> String {
        let formatter = DateFormatter()
        switch style {
        case .full:
            formatter.dateStyle = .full
        case .medium:
            formatter.dateStyle = .medium
        case .short:
            formatter.dateStyle = .short
        }
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    private func formatFullDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM, yyyy"
        return formatter.string(from: date)
    }

    private func formatMonthYear(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func formatYear(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }

    private func formatWeekRange(_ weekStart: Date) -> String {
        let calendar = Calendar.current
        guard let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) else {
            return formatDate(weekStart, style: .medium)
        }

        let startFormatter = DateFormatter()
        let endFormatter = DateFormatter()

        // 检查是否跨月
        let startMonth = calendar.component(.month, from: weekStart)
        let endMonth = calendar.component(.month, from: weekEnd)

        if startMonth == endMonth {
            startFormatter.dateFormat = "MMM d"
            endFormatter.dateFormat = "d, yyyy"
        } else {
            startFormatter.dateFormat = "MMM d"
            endFormatter.dateFormat = "MMM d, yyyy"
        }

        return "\(startFormatter.string(from: weekStart)) - \(endFormatter.string(from: weekEnd))"
    }
}
