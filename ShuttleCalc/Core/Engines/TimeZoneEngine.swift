//
//  TimeZoneEngine.swift
//  ShuttleCalc
//
//  时区转换引擎
//

import Foundation

/// 时区转换引擎
/// 支持 now、HH:mm、h:mm AM/PM 格式的时间转换
final class TimeZoneEngine: Engine, Sendable {
    let kind: ResultKind = .timezone

    // MARK: - 正则模式

    /// 匹配 "now to <timezone>"
    private static let nowToPattern = #"^now\s+to\s+(.+)$"#

    /// 匹配单独的 "now"
    private static let nowOnlyPattern = #"^now$"#

    /// 匹配 "HH:mm to <timezone>" (24小时制)
    private static let time24ToPattern = #"^(\d{1,2}):(\d{2})\s+to\s+(.+)$"#

    /// 匹配单独的 "HH:mm" (24小时制)
    private static let time24OnlyPattern = #"^(\d{1,2}):(\d{2})$"#

    /// 匹配 "h:mm AM/PM to <timezone>" (12小时制)
    private static let time12ToPattern = #"^(\d{1,2}):(\d{2})\s*(am|pm)\s+to\s+(.+)$"#

    /// 匹配单独的 "h:mm AM/PM" (12小时制)
    private static let time12OnlyPattern = #"^(\d{1,2}):(\d{2})\s*(am|pm)$"#

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // === 优先处理简化格式（无 "to"） ===

        // 尝试匹配单独的 "now"
        if let result = try? parseNowOnly(normalized) {
            return result
        }

        // 尝试匹配单独的 "HH:mm"
        if let result = try? parseTime24Only(normalized) {
            return result
        }

        // 尝试匹配单独的 "h:mm AM/PM"
        if let result = try? parseTime12Only(normalized) {
            return result
        }

        // === 处理完整格式（带 "to"） ===

        // 必须包含 "to" 才继续
        guard normalized.contains(" to ") else {
            return nil
        }

        // 尝试匹配 "now to <timezone>"
        if let result = try? parseNowTo(normalized) {
            return result
        }

        // 尝试匹配 "HH:mm to <timezone>"
        if let result = try? parseTime24To(normalized) {
            return result
        }

        // 尝试匹配 "h:mm AM/PM to <timezone>"
        if let result = try? parseTime12To(normalized) {
            return result
        }

        return nil
    }

    // MARK: - 简化格式解析方法

    /// 解析单独的 "now" - 显示当前时间
    private func parseNowOnly(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.nowOnlyPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard regex.firstMatch(in: input, range: range) != nil else {
            return nil
        }

        let now = Date()
        let localTZ = TimeZone.current

        return createLocalTimeResult(
            time: now,
            timeZone: localTZ,
            sourceLabel: "Current Time",
        )
    }

    /// 解析单独的 "HH:mm" - 显示时间信息
    private func parseTime24Only(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.time24OnlyPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let hourRange = Range(match.range(at: 1), in: input),
              let minuteRange = Range(match.range(at: 2), in: input)
        else {
            return nil
        }

        guard let hour = Int(input[hourRange]),
              let minute = Int(input[minuteRange]),
              hour >= 0, hour < 24,
              minute >= 0, minute < 60
        else {
            return nil
        }

        let localTZ = TimeZone.current
        var calendar = Calendar.current
        calendar.timeZone = localTZ

        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let time = calendar.date(from: components) else {
            return nil
        }

        let sourceLabel = String(format: "%02d:%02d", hour, minute)

        return createLocalTimeResult(
            time: time,
            timeZone: localTZ,
            sourceLabel: sourceLabel,
        )
    }

    /// 解析单独的 "h:mm AM/PM" - 显示时间信息
    private func parseTime12Only(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.time12OnlyPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let hourRange = Range(match.range(at: 1), in: input),
              let minuteRange = Range(match.range(at: 2), in: input),
              let ampmRange = Range(match.range(at: 3), in: input)
        else {
            return nil
        }

        guard var hour = Int(input[hourRange]),
              let minute = Int(input[minuteRange]),
              hour >= 1, hour <= 12,
              minute >= 0, minute < 60
        else {
            return nil
        }

        let ampm = String(input[ampmRange]).lowercased()

        // 转换为 24 小时制
        if ampm == "am" {
            if hour == 12 { hour = 0 }
        } else {
            if hour != 12 { hour += 12 }
        }

        let localTZ = TimeZone.current
        var calendar = Calendar.current
        calendar.timeZone = localTZ

        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let time = calendar.date(from: components) else {
            return nil
        }

        let sourceLabel = "\(input[hourRange]):\(input[minuteRange]) \(ampm.uppercased())"

        return createLocalTimeResult(
            time: time,
            timeZone: localTZ,
            sourceLabel: sourceLabel,
        )
    }

    /// 创建本地时间显示结果（简化格式）
    private func createLocalTimeResult(
        time: Date,
        timeZone: TimeZone,
        sourceLabel: String,
    ) -> CandidateResult {
        let timeFormatter = DateFormatter()
        timeFormatter.timeZone = timeZone
        timeFormatter.dateFormat = "HH:mm"
        let time24 = timeFormatter.string(from: time)

        timeFormatter.dateFormat = "h:mm a"
        let time12 = timeFormatter.string(from: time)

        let zoneName = TimeZoneMappings.displayName(for: timeZone)

        return .timezone(
            result: time24,
            sourceTime: sourceLabel,
            sourceZone: zoneName,
            targetZone: zoneName,
            dateInfo: time12,
            confidence: 0.85,
        )
    }

    // MARK: - 解析方法

    /// 解析 "now to <timezone>"
    private func parseNowTo(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.nowToPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let tzRange = Range(match.range(at: 1), in: input)
        else {
            return nil
        }

        let tzInput = String(input[tzRange])
        guard let targetTZ = TimeZoneMappings.findTimeZone(tzInput) else {
            return .error(
                kind: .timezone,
                message: "未知时区: \(tzInput)",
                suggestion: "支持的格式: UTC, JST, Asia/Tokyo, 东京 等",
            )
        }

        let now = Date()
        let sourceTZ = TimeZone.current

        return createResult(
            sourceTime: now,
            sourceTZ: sourceTZ,
            targetTZ: targetTZ,
            sourceLabel: Formatters.time12Formatter.string(from: now),
        )
    }

    /// 解析 "HH:mm to <timezone>"
    private func parseTime24To(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.time24ToPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let hourRange = Range(match.range(at: 1), in: input),
              let minuteRange = Range(match.range(at: 2), in: input),
              let tzRange = Range(match.range(at: 3), in: input)
        else {
            return nil
        }

        guard let hour = Int(input[hourRange]),
              let minute = Int(input[minuteRange]),
              hour >= 0, hour < 24,
              minute >= 0, minute < 60
        else {
            return nil
        }

        let tzInput = String(input[tzRange])
        guard let targetTZ = TimeZoneMappings.findTimeZone(tzInput) else {
            return .error(
                kind: .timezone,
                message: "未知时区: \(tzInput)",
                suggestion: "支持的格式: UTC, JST, Asia/Tokyo, 东京 等",
            )
        }

        // 构建今天的时间
        let sourceTZ = TimeZone.current
        var calendar = Calendar.current
        calendar.timeZone = sourceTZ

        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let sourceTime = calendar.date(from: components) else {
            return nil
        }

        let sourceLabel = String(format: "%02d:%02d", hour, minute)

        return createResult(
            sourceTime: sourceTime,
            sourceTZ: sourceTZ,
            targetTZ: targetTZ,
            sourceLabel: sourceLabel,
        )
    }

    /// 解析 "h:mm AM/PM to <timezone>"
    private func parseTime12To(_ input: String) throws -> CandidateResult? {
        guard let regex = try? NSRegularExpression(pattern: Self.time12ToPattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(input.startIndex..., in: input)
        guard let match = regex.firstMatch(in: input, range: range),
              let hourRange = Range(match.range(at: 1), in: input),
              let minuteRange = Range(match.range(at: 2), in: input),
              let ampmRange = Range(match.range(at: 3), in: input),
              let tzRange = Range(match.range(at: 4), in: input)
        else {
            return nil
        }

        guard var hour = Int(input[hourRange]),
              let minute = Int(input[minuteRange]),
              hour >= 1, hour <= 12,
              minute >= 0, minute < 60
        else {
            return nil
        }

        let ampm = String(input[ampmRange]).lowercased()

        // 转换为 24 小时制
        if ampm == "am" {
            if hour == 12 { hour = 0 }
        } else {
            if hour != 12 { hour += 12 }
        }

        let tzInput = String(input[tzRange])
        guard let targetTZ = TimeZoneMappings.findTimeZone(tzInput) else {
            return .error(
                kind: .timezone,
                message: "未知时区: \(tzInput)",
                suggestion: "支持的格式: UTC, JST, Asia/Tokyo, 东京 等",
            )
        }

        // 构建今天的时间
        let sourceTZ = TimeZone.current
        var calendar = Calendar.current
        calendar.timeZone = sourceTZ

        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let sourceTime = calendar.date(from: components) else {
            return nil
        }

        let sourceLabel = "\(input[hourRange]):\(input[minuteRange]) \(ampm.uppercased())"

        return createResult(
            sourceTime: sourceTime,
            sourceTZ: sourceTZ,
            targetTZ: targetTZ,
            sourceLabel: sourceLabel,
        )
    }

    // MARK: - 辅助方法

    /// 创建转换结果
    private func createResult(
        sourceTime: Date,
        sourceTZ: TimeZone,
        targetTZ: TimeZone,
        sourceLabel: String,
    ) -> CandidateResult {
        let (targetTimeStr, crossDay, dateInfo) = Formatters.formatTime(
            sourceTime,
            in: targetTZ,
            referenceDate: sourceTime,
        )

        let sourceZoneName = TimeZoneMappings.displayName(for: sourceTZ)
        let targetZoneName = TimeZoneMappings.displayName(for: targetTZ)

        return .timezone(
            result: targetTimeStr,
            sourceTime: sourceLabel,
            sourceZone: sourceZoneName,
            targetZone: targetZoneName,
            dateInfo: crossDay ? dateInfo : nil,
            confidence: 0.95,
        )
    }
}
