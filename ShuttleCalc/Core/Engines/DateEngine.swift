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

        // 8. 尝试匹配时间单位转换 (e.g., "145 mins to timespan", "90 minutes")
        if let result = parseTimespan(normalized) {
            return result
        }

        // 9. 尝试匹配 "days until <date>" (e.g., "days until 31 Mar", "days to March 31")
        if let result = parseDaysUntil(normalized) {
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

    // MARK: - 时间跨度解析

    /// 解析时间单位到可读时间跨度
    /// 支持格式：
    /// - "145 mins" / "145 minutes" / "145 min"
    /// - "145 mins to timespan" / "145 mins as timespan"
    /// - "90 hours" / "7200 seconds" / "2 days"
    /// - "1.5 hours" (支持小数)
    private func parseTimespan(_ input: String) -> CandidateResult? {
        // 匹配模式: <number> <unit> [to/as timespan]
        let pattern = /^(\d+(?:\.\d+)?)\s*(seconds?|secs?|s|minutes?|mins?|m|hours?|hrs?|h|days?|d)(?:\s+(?:to|as|in)\s+timespan)?$/

        guard let match = try? pattern.wholeMatch(in: input) else {
            return nil
        }

        guard let value = Double(match.1) else {
            return nil
        }

        let unitStr = String(match.2).lowercased()

        // 将所有单位转换为秒
        let totalSeconds: Double
        let sourceUnit: String

        switch unitStr {
        case "seconds", "second", "secs", "sec", "s":
            totalSeconds = value
            sourceUnit = value == 1 ? "second" : "seconds"
        case "minutes", "minute", "mins", "min", "m":
            totalSeconds = value * 60
            sourceUnit = value == 1 ? "minute" : "minutes"
        case "hours", "hour", "hrs", "hr", "h":
            totalSeconds = value * 3600
            sourceUnit = value == 1 ? "hour" : "hours"
        case "days", "day", "d":
            totalSeconds = value * 86400
            sourceUnit = value == 1 ? "day" : "days"
        default:
            return nil
        }

        // 格式化时间跨度
        let result = formatTimespan(totalSeconds)
        let inputDescription = formatNumber(value) + " " + sourceUnit

        return .date(
            result: result,
            dateDescription: inputDescription,
            fullDate: "Duration: \(result)",
            confidence: 0.85,
        )
    }

    /// 将秒数格式化为人类可读的时间跨度
    private func formatTimespan(_ totalSeconds: Double) -> String {
        let absSeconds = abs(totalSeconds)

        if absSeconds < 60 {
            // 小于 1 分钟：显示秒
            let secs = Int(absSeconds)
            return "\(secs)s"
        } else if absSeconds < 3600 {
            // 小于 1 小时：显示分钟和秒
            let mins = Int(absSeconds) / 60
            let secs = Int(absSeconds) % 60
            if secs == 0 {
                return "\(mins)m"
            }
            return "\(mins)m \(secs)s"
        } else if absSeconds < 86400 {
            // 小于 1 天：显示小时和分钟
            let hours = Int(absSeconds) / 3600
            let mins = (Int(absSeconds) % 3600) / 60
            if mins == 0 {
                return "\(hours)h"
            }
            return "\(hours)h \(mins)m"
        } else {
            // 1 天或更多：显示天、小时和分钟
            let days = Int(absSeconds) / 86400
            let hours = (Int(absSeconds) % 86400) / 3600
            let mins = (Int(absSeconds) % 3600) / 60
            var result = "\(days)d"
            if hours > 0 {
                result += " \(hours)h"
            }
            if mins > 0 {
                result += " \(mins)m"
            }
            return result
        }
    }

    /// 格式化数字：整数去掉小数点，小数保留精度
    private func formatNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.2g", value)
    }

    // MARK: - 日期差计算

    /// 月份名称到数字的映射
    private static let monthMap: [String: Int] = [
        // Full names
        "january": 1, "february": 2, "march": 3, "april": 4,
        "may": 5, "june": 6, "july": 7, "august": 8,
        "september": 9, "october": 10, "november": 11, "december": 12,
        // Abbreviated names
        "jan": 1, "feb": 2, "mar": 3, "apr": 4,
        "jun": 6, "jul": 7, "aug": 8,
        "sep": 9, "sept": 9, "oct": 10, "nov": 11, "dec": 12,
        // 中文月份
        "一月": 1, "二月": 2, "三月": 3, "四月": 4,
        "五月": 5, "六月": 6, "七月": 7, "八月": 8,
        "九月": 9, "十月": 10, "十一月": 11, "十二月": 12,
    ]

    /// 解析 "days until <date>" 格式
    /// 支持格式：
    /// - "days until 31 Mar" / "days until 31 March"
    /// - "days to March 31" / "days to mar 31"
    /// - "days until 31/3" / "days until 3/31"
    /// - "days left until 31 Mar"
    /// - "X天后是几号" 变体支持
    private func parseDaysUntil(_ input: String) -> CandidateResult? {
        // 尝试多种模式

        // Pattern 1: "days until/to <day> <month>" (e.g., "days until 31 Mar")
        let pattern1 = /^days?\s+(?:left\s+)?(?:until|to|till)\s+(\d{1,2})(?:st|nd|rd|th)?\s+([a-z]+)$/

        // Pattern 2: "days until/to <month> <day>" (e.g., "days to March 31")
        let pattern2 = /^days?\s+(?:left\s+)?(?:until|to|till)\s+([a-z]+)\s+(\d{1,2})(?:st|nd|rd|th)?$/

        // Pattern 3: "days until/to <day>/<month>" or "<month>/<day>" (e.g., "days until 31/3" or "3/31")
        let pattern3 = /^days?\s+(?:left\s+)?(?:until|to|till)\s+(\d{1,2})\/(\d{1,2})$/

        var day: Int?
        var month: Int?

        // Try pattern 1: "31 Mar"
        if let match = try? pattern1.wholeMatch(in: input) {
            day = Int(match.1)
            month = Self.monthMap[String(match.2)]
        }

        // Try pattern 2: "March 31"
        if day == nil, let match = try? pattern2.wholeMatch(in: input) {
            month = Self.monthMap[String(match.1)]
            day = Int(match.2)
        }

        // Try pattern 3: "31/3" or "3/31"
        if day == nil, let match = try? pattern3.wholeMatch(in: input) {
            let num1 = Int(match.1) ?? 0
            let num2 = Int(match.2) ?? 0

            // Heuristic: if first number > 12, it's the day; otherwise use day/month format
            if num1 > 12 {
                day = num1
                month = num2
            } else if num2 > 12 {
                month = num1
                day = num2
            } else {
                // Assume day/month format (European style)
                day = num1
                month = num2
            }
        }

        // Validate day and month
        guard let validDay = day, let validMonth = month,
              validDay >= 1, validDay <= 31,
              validMonth >= 1, validMonth <= 12
        else {
            return nil
        }

        // Calculate the target date
        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)

        // Try this year first, then next year if the date has passed
        var components = DateComponents()
        components.year = currentYear
        components.month = validMonth
        components.day = validDay

        guard var targetDate = calendar.date(from: components) else {
            return nil
        }

        // If the date is in the past, use next year
        if targetDate < now {
            components.year = currentYear + 1
            guard let nextYearDate = calendar.date(from: components) else {
                return nil
            }
            targetDate = nextYearDate
        }

        // Calculate days difference
        let startOfToday = calendar.startOfDay(for: now)
        let startOfTarget = calendar.startOfDay(for: targetDate)

        guard let daysDiff = calendar.dateComponents([.day], from: startOfToday, to: startOfTarget).day else {
            return nil
        }

        // Format result
        let daysText = daysDiff == 1 ? "1 day" : "\(daysDiff) days"
        let targetDateFormatted = formatDate(targetDate, style: .medium)
        let fullDateFormatted = formatFullDate(targetDate)

        return .date(
            result: daysText,
            dateDescription: "until \(targetDateFormatted)",
            fullDate: fullDateFormatted,
            confidence: 0.9,
        )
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
