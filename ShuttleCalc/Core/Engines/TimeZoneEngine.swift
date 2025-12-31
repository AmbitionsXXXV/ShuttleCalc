//
//  TimeZoneEngine.swift
//  ShuttleCalc
//
//  时区转换引擎
//  支持 now、HH:mm、h:mm AM/PM、h AM/PM 格式的时间转换
//

import Foundation

// MARK: - 操作符类型

private enum TimeOp {
    case to
    case `in`
}

// MARK: - 时间 Token 解析结果

private struct ParsedTime {
    let hour: Int
    let minute: Int
    let label: String
}

// MARK: - TimeZoneEngine

/// 时区转换引擎
/// 支持 now、HH:mm、h:mm AM/PM、h AM/PM 格式的时间转换
final class TimeZoneEngine: Engine, Sendable {
    let kind: ResultKind = .timezone

    // MARK: - Swift 原生 Regex（静态常量，只编译一次）

    /// 24小时制: "HH:mm" 或 "H:mm"
    private static let time24Regex = /^(\d{1,2}):(\d{2})$/

    /// 12小时制完整（无空格）: "h:mmam/pm"
    private static let time12NoSpaceRegex = /^(\d{1,2}):(\d{2})(am|pm)$/

    /// 12小时制完整（带空格）: "h:mm am/pm"
    private static let time12WithSpaceRegex = /^(\d{1,2}):(\d{2})\s+(am|pm)$/

    /// 12小时制简化（无空格）: "ham/pm"
    private static let time12SimpleNoSpaceRegex = /^(\d{1,2})(am|pm)$/

    /// 12小时制简化（带空格）: "h am/pm"
    private static let time12SimpleWithSpaceRegex = /^(\d{1,2})\s+(am|pm)$/

    // MARK: - 主入口

    func evaluate(_ input: String) async -> CandidateResult? {
        // 保留原始大小写（用于 IANA 时区识别）
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        // 合并多余空格
        let collapsed = raw.replacing(/\s+/, with: " ")
        // 小写版本（用于关键字匹配）
        let folded = collapsed.lowercased()

        // 1. 切分操作符 (to/in)
        let (lhs, op, rhs) = splitOp(collapsed, folded: folded)

        // 2. 先解析左侧 (lhs) - 必须是有效的时间格式才继续
        let lhsTrimmed = lhs.trimmingCharacters(in: .whitespaces)
        let lhsFolded = lhsTrimmed.lowercased()

        // 2.1 检查是否是 "now" 或 "time" 关键字
        let isNowOrTime = (lhsFolded == "now" || lhsFolded == "time")

        // 2.2 尝试解析时间 token + 可选源时区
        let (parsedTime, sourceTZFromInput) = parseTimeWithOptionalTZ(lhsTrimmed)

        // 2.3 如果既不是 now/time，也不是有效时间格式，直接返回 nil
        // 让其他引擎（如 DateEngine）处理
        if !isNowOrTime && parsedTime == nil {
            return nil
        }

        // 3. 现在确认是时间相关查询，再解析目标时区（如果有操作符）
        var targetTZ: TimeZone? = nil
        if op != nil {
            let rhsTrimmed = rhs.trimmingCharacters(in: .whitespaces)
            if rhsTrimmed.isEmpty {
                return .error(
                    kind: .timezone,
                    message: "请指定目标时区",
                    suggestion: "例如: 5pm ldn in sf, now to tokyo",
                )
            }

            // 使用原始输入的 rhs 部分来查找时区（保留大小写）
            if let tz = TimeZoneMappings.findTimeZonePreservingCase(rhsTrimmed) {
                targetTZ = tz
            } else {
                return .error(
                    kind: .timezone,
                    message: "未知目标时区: \(rhsTrimmed)",
                    suggestion: "例如: Asia/Tokyo, UTC, JST, tokyo, 东京",
                )
            }
        }

        // 4. 处理 "now" 或 "time" 关键字
        if isNowOrTime {
            let now = Date()
            let sourceTZ = TimeZone.current

            if let targetTZ {
                // "now to <tz>" 或 "time in <tz>"
                return createConversionResult(
                    sourceTime: now,
                    sourceTZ: sourceTZ,
                    targetTZ: targetTZ,
                    sourceLabel: formatTime12(now, in: sourceTZ),
                )
            } else {
                // 单独的 "now" - 显示当前时间
                return createLocalTimeResult(
                    time: now,
                    timeZone: sourceTZ,
                    sourceLabel: "Current Time",
                )
            }
        }

        // 5. 处理时间 token
        guard let time = parsedTime else {
            // 这里理论上不会到达，因为前面已经检查过
            return nil
        }

        // 确定源时区
        let sourceTZ = sourceTZFromInput ?? TimeZone.current
        let effectiveTargetTZ = targetTZ ?? TimeZone.current

        // 构建源时间
        guard let sourceDate = buildDate(hour: time.hour, minute: time.minute, in: sourceTZ) else {
            return nil
        }

        // 如果有目标时区或源时区（需要转换）
        if targetTZ != nil || sourceTZFromInput != nil {
            let tzLabel = sourceTZFromInput != nil
                ? "\(time.label) \(TimeZoneMappings.displayName(for: sourceTZ))"
                : time.label

            return createConversionResult(
                sourceTime: sourceDate,
                sourceTZ: sourceTZ,
                targetTZ: effectiveTargetTZ,
                sourceLabel: tzLabel,
            )
        } else {
            // 只是时间格式，显示本地时间信息
            return createLocalTimeResult(
                time: sourceDate,
                timeZone: sourceTZ,
                sourceLabel: time.label,
            )
        }
    }

    // MARK: - 操作符分割

    /// 分割输入为 (左侧, 操作符, 右侧)
    /// 使用最后一次出现的 " to " 或 " in "，避免时区名中含 to/in 的问题
    /// 也支持字符串末尾的 " to" 或 " in"（无尾部内容）
    private func splitOp(_ raw: String, folded: String) -> (lhs: String, op: TimeOp?, rhs: String) {
        // 优先检查 " in "（因为更常用于时区查询）
        if let range = folded.range(of: " in ", options: .backwards) {
            let lhsEnd = raw.index(raw.startIndex, offsetBy: folded.distance(from: folded.startIndex, to: range.lowerBound))
            let rhsStart = raw.index(raw.startIndex, offsetBy: folded.distance(from: folded.startIndex, to: range.upperBound))
            return (String(raw[..<lhsEnd]), .in, String(raw[rhsStart...]))
        }

        // 检查 " to "
        if let range = folded.range(of: " to ", options: .backwards) {
            let lhsEnd = raw.index(raw.startIndex, offsetBy: folded.distance(from: folded.startIndex, to: range.lowerBound))
            let rhsStart = raw.index(raw.startIndex, offsetBy: folded.distance(from: folded.startIndex, to: range.upperBound))
            return (String(raw[..<lhsEnd]), .to, String(raw[rhsStart...]))
        }

        // 检查字符串末尾的 " in"（无尾部内容）
        if folded.hasSuffix(" in") {
            let lhs = String(raw.dropLast(3))
            return (lhs, .in, "")
        }

        // 检查字符串末尾的 " to"（无尾部内容）
        if folded.hasSuffix(" to") {
            let lhs = String(raw.dropLast(3))
            return (lhs, .to, "")
        }

        return (raw, nil, "")
    }

    // MARK: - 时间解析

    /// 解析时间 token 和可选的源时区
    /// 输入格式: "<time>" 或 "<time> <tz>"
    /// 支持带空格的 12 小时制: "9:30 AM", "2:02 PM", "5 PM"
    private func parseTimeWithOptionalTZ(_ input: String) -> (time: ParsedTime?, sourceTZ: TimeZone?) {
        // 策略：先尝试解析整个输入作为时间（支持带空格的 am/pm）
        // 如果失败，再尝试按空格分割，分别解析时间和时区

        // 1. 尝试解析整个输入作为时间（无时区）
        if let time = parseTimeToken(input) {
            return (time, nil)
        }

        // 2. 尝试按空格分割：可能是 "<time> <tz>" 或 "h:mm am/pm <tz>"
        let parts = input.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard !parts.isEmpty else { return (nil, nil) }

        // 2.1 先尝试前两部分作为时间（支持 "9:30 AM" 格式）
        if parts.count >= 2 {
            let potentialTime = "\(parts[0]) \(parts[1])"
            if let time = parseTimeToken(potentialTime) {
                // 剩余部分作为时区
                if parts.count > 2 {
                    let tzStr = parts[2...].joined(separator: " ")
                    if let tz = TimeZoneMappings.findTimeZonePreservingCase(tzStr) {
                        return (time, tz)
                    } else {
                        // 时区无效，返回 nil 让其他引擎处理
                        return (nil, nil)
                    }
                }
                return (time, nil)
            }
        }

        // 2.2 尝试第一部分作为时间（无空格的 am/pm 格式如 "5pm"）
        if let time = parseTimeToken(parts[0]) {
            // 剩余部分作为时区
            if parts.count > 1 {
                let tzStr = parts[1...].joined(separator: " ")
                if let tz = TimeZoneMappings.findTimeZonePreservingCase(tzStr) {
                    return (time, tz)
                } else {
                    // 时区无效，返回 nil 让其他引擎处理
                    return (nil, nil)
                }
            }
            return (time, nil)
        }

        return (nil, nil)
    }

    /// 解析单个时间 token
    /// 支持格式: "HH:mm", "h:mm am/pm", "h:mmam/pm", "h am/pm", "ham/pm"
    private func parseTimeToken(_ token: String) -> ParsedTime? {
        let lower = token.lowercased()

        // 1. 尝试 24 小时制: HH:mm
        if let match = try? Self.time24Regex.wholeMatch(in: token) {
            guard let hour = Int(match.1), let minute = Int(match.2),
                  hour >= 0, hour < 24, minute >= 0, minute < 60
            else {
                return nil
            }
            let label = String(format: "%02d:%02d", hour, minute)
            return ParsedTime(hour: hour, minute: minute, label: label)
        }

        // 2. 尝试 12 小时制完整（带空格）: "h:mm am/pm"
        if let match = try? Self.time12WithSpaceRegex.wholeMatch(in: lower) {
            return parse12HourTime(hourStr: String(match.1), minuteStr: String(match.2), ampm: String(match.3))
        }

        // 3. 尝试 12 小时制完整（无空格）: "h:mmam/pm"
        if let match = try? Self.time12NoSpaceRegex.wholeMatch(in: lower) {
            return parse12HourTime(hourStr: String(match.1), minuteStr: String(match.2), ampm: String(match.3))
        }

        // 4. 尝试 12 小时制简化（带空格）: "h am/pm"
        if let match = try? Self.time12SimpleWithSpaceRegex.wholeMatch(in: lower) {
            return parse12HourTimeSimple(hourStr: String(match.1), ampm: String(match.2))
        }

        // 5. 尝试 12 小时制简化（无空格）: "ham/pm"
        if let match = try? Self.time12SimpleNoSpaceRegex.wholeMatch(in: lower) {
            return parse12HourTimeSimple(hourStr: String(match.1), ampm: String(match.2))
        }

        return nil
    }

    /// 解析 12 小时制完整格式的辅助方法
    private func parse12HourTime(hourStr: String, minuteStr: String, ampm: String) -> ParsedTime? {
        guard var hour = Int(hourStr), let minute = Int(minuteStr),
              hour >= 1, hour <= 12, minute >= 0, minute < 60
        else {
            return nil
        }
        let originalHour = hour

        // 转换为 24 小时制
        if ampm == "am" {
            if hour == 12 { hour = 0 }
        } else {
            if hour != 12 { hour += 12 }
        }

        let label = "\(originalHour):\(String(format: "%02d", minute)) \(ampm.uppercased())"
        return ParsedTime(hour: hour, minute: minute, label: label)
    }

    /// 解析 12 小时制简化格式的辅助方法
    private func parse12HourTimeSimple(hourStr: String, ampm: String) -> ParsedTime? {
        guard var hour = Int(hourStr), hour >= 1, hour <= 12 else {
            return nil
        }
        let originalHour = hour

        // 转换为 24 小时制
        if ampm == "am" {
            if hour == 12 { hour = 0 }
        } else {
            if hour != 12 { hour += 12 }
        }

        let label = "\(originalHour)\(ampm.uppercased())"
        return ParsedTime(hour: hour, minute: 0, label: label)
    }

    // MARK: - 日期构建

    /// 构建今天指定时间的 Date
    private func buildDate(hour: Int, minute: Int, in timeZone: TimeZone) -> Date? {
        var calendar = Calendar.current
        calendar.timeZone = timeZone

        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0

        return calendar.date(from: components)
    }

    // MARK: - 结果创建

    /// 创建时区转换结果
    private func createConversionResult(
        sourceTime: Date,
        sourceTZ: TimeZone,
        targetTZ: TimeZone,
        sourceLabel: String,
    ) -> CandidateResult {
        let targetTimeStr = formatTime24(sourceTime, in: targetTZ)
        let crossDayInfo = checkCrossDay(sourceTime, sourceTZ: sourceTZ, targetTZ: targetTZ)

        let sourceZoneName = TimeZoneMappings.displayName(for: sourceTZ)
        let targetZoneName = TimeZoneMappings.displayName(for: targetTZ)

        return .timezone(
            result: targetTimeStr,
            sourceTime: sourceLabel,
            sourceZone: sourceZoneName,
            targetZone: targetZoneName,
            dateInfo: crossDayInfo,
            confidence: 0.95,
        )
    }

    /// 创建本地时间显示结果
    private func createLocalTimeResult(
        time: Date,
        timeZone: TimeZone,
        sourceLabel: String,
    ) -> CandidateResult {
        let time24 = formatTime24(time, in: timeZone)
        let time12 = formatTime12(time, in: timeZone)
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

    // MARK: - 格式化（委托给 Formatters 工具类）

    /// 格式化为 24 小时制 (HH:mm)
    private func formatTime24(_ date: Date, in timeZone: TimeZone) -> String {
        Formatters.formatTime24(date, in: timeZone)
    }

    /// 格式化为 12 小时制 (h:mm a)
    private func formatTime12(_ date: Date, in timeZone: TimeZone) -> String {
        Formatters.formatTime12(date, in: timeZone)
    }

    /// 检查跨天情况
    private func checkCrossDay(_ date: Date, sourceTZ: TimeZone, targetTZ: TimeZone) -> String? {
        let (_, crossDay, dateInfo) = Formatters.formatTime(date, in: targetTZ, referenceDate: date)

        // 如果日期不同，需要重新计算（因为 Formatters.formatTime 基于源时区计算）
        var sourceCalendar = Calendar.current
        sourceCalendar.timeZone = sourceTZ

        var targetCalendar = Calendar.current
        targetCalendar.timeZone = targetTZ

        let sourceDay = sourceCalendar.component(.day, from: date)
        let targetDay = targetCalendar.component(.day, from: date)

        if sourceDay != targetDay {
            return Formatters.formatShortDateEN(date, in: targetTZ)
        }
        return nil
    }
}
