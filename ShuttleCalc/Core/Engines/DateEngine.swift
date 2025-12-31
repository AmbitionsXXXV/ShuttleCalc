//
//  DateEngine.swift
//  ShuttleCalc
//
//  自然语言日期解析引擎
//  支持 today, tomorrow, yesterday, next/last week/month/year 等格式
//

import Foundation

/// 自然语言日期查询引擎
/// 支持常见的日期表达方式
final class DateEngine: Engine, Sendable {
    let kind: ResultKind = .date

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
    }

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // 尝试匹配所有日期模式
        for pattern in DatePattern.allCases {
            if normalized == pattern.rawValue.lowercased() {
                return createResult(for: pattern)
            }
        }

        // 尝试匹配 "in X days" / "X days ago" / "X days later"
        if let result = parseRelativeDays(normalized) {
            return result
        }

        // 尝试匹配 "in X weeks/months/years"
        if let result = parseRelativeUnits(normalized) {
            return result
        }

        return nil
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
