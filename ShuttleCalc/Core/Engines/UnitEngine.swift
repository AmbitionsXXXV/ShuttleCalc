//
//  UnitEngine.swift
//  ShuttleCalc
//
//  单位转换引擎
//  支持长度、重量、温度、面积、体积、速度、数据存储等单位转换
//

import Foundation

/// 单位转换引擎
/// 支持 "10ft in m", "5kg to lbs", "100°F to °C" 等格式
final class UnitEngine: Engine, Sendable {
    let kind: ResultKind = .unit

    // MARK: - 单位定义

    /// 单位类别
    private enum UnitCategory: String {
        case length
        case weight
        case temperature
        case area
        case volume
        case speed
        case data
        case time
    }

    /// 单位信息
    private struct UnitInfo {
        let category: UnitCategory
        let toBase: (Double) -> Double // 转换到基准单位
        let fromBase: (Double) -> Double // 从基准单位转换
        let symbol: String // 显示符号
    }

    /// 单位别名到标准名称的映射
    private static let unitAliases: [String: String] = [
        // 长度
        "m": "meter", "meters": "meter", "metre": "meter", "metres": "meter",
        "km": "kilometer", "kilometers": "kilometer", "kilometre": "kilometer",
        "cm": "centimeter", "centimeters": "centimeter",
        "mm": "millimeter", "millimeters": "millimeter",
        "mi": "mile", "miles": "mile",
        "yd": "yard", "yards": "yard",
        "ft": "foot", "feet": "foot",
        "in": "inch", "inches": "inch", "\"": "inch",
        "nm": "nautical_mile", "nmi": "nautical_mile",

        // 重量
        "kg": "kilogram", "kilograms": "kilogram", "kgs": "kilogram",
        "g": "gram", "grams": "gram",
        "mg": "milligram", "milligrams": "milligram",
        "lb": "pound", "lbs": "pound", "pounds": "pound",
        "oz": "ounce", "ounces": "ounce",
        "t": "ton", "tons": "ton", "tonne": "ton", "tonnes": "ton",
        "st": "stone", "stones": "stone",

        // 温度
        "c": "celsius", "°c": "celsius", "celsius": "celsius",
        "f": "fahrenheit", "°f": "fahrenheit", "fahrenheit": "fahrenheit",
        "k": "kelvin", "kelvin": "kelvin",

        // 面积
        "m2": "sqmeter", "m²": "sqmeter", "sqm": "sqmeter", "square meter": "sqmeter", "square meters": "sqmeter",
        "km2": "sqkilometer", "km²": "sqkilometer", "sqkm": "sqkilometer",
        "ft2": "sqfoot", "ft²": "sqfoot", "sqft": "sqfoot", "square foot": "sqfoot", "square feet": "sqfoot",
        "mi2": "sqmile", "mi²": "sqmile", "sqmi": "sqmile", "square mile": "sqmile", "square miles": "sqmile",
        "acre": "acre", "acres": "acre",
        "ha": "hectare", "hectares": "hectare",

        // 体积
        "l": "liter", "liters": "liter", "litre": "liter", "litres": "liter",
        "ml": "milliliter", "milliliters": "milliliter",
        "gal": "gallon", "gallons": "gallon",
        "qt": "quart", "quarts": "quart",
        "pt": "pint", "pints": "pint",
        "cup": "cup", "cups": "cup",
        "floz": "fluidounce", "fl oz": "fluidounce", "fluid ounce": "fluidounce", "fluid ounces": "fluidounce",
        "m3": "cubicmeter", "m³": "cubicmeter",

        // 速度
        "mph": "mph", "mi/h": "mph", "miles per hour": "mph",
        "kmh": "kmh", "km/h": "kmh", "kph": "kmh", "kilometers per hour": "kmh",
        "m/s": "ms", "mps": "ms", "meters per second": "ms",
        "knot": "knot", "knots": "knot", "kn": "knot",

        // 数据存储
        "b": "byte", "bytes": "byte",
        "kb": "kilobyte", "kilobytes": "kilobyte",
        "mb": "megabyte", "megabytes": "megabyte",
        "gb": "gigabyte", "gigabytes": "gigabyte",
        "tb": "terabyte", "terabytes": "terabyte",
        "pb": "petabyte", "petabytes": "petabyte",
        "kib": "kibibyte", "mib": "mebibyte", "gib": "gibibyte", "tib": "tebibyte",

        // 时间
        "s": "second", "sec": "second", "secs": "second", "seconds": "second",
        "min": "minute", "mins": "minute", "minutes": "minute",
        "h": "hour", "hr": "hour", "hrs": "hour", "hours": "hour",
        "d": "day", "days": "day",
        "wk": "week", "weeks": "week",
        "mo": "month", "months": "month",
        "yr": "year", "years": "year",
    ]

    /// 单位定义 (以每个类别的基准单位为参考)
    /// 长度: 米, 重量: 千克, 温度: 摄氏度, 面积: 平方米, 体积: 升, 速度: m/s, 数据: 字节, 时间: 秒
    private static let units: [String: UnitInfo] = [
        // 长度 (基准: 米)
        "meter": UnitInfo(category: .length, toBase: { $0 }, fromBase: { $0 }, symbol: "m"),
        "kilometer": UnitInfo(category: .length, toBase: { $0 * 1000 }, fromBase: { $0 / 1000 }, symbol: "km"),
        "centimeter": UnitInfo(category: .length, toBase: { $0 / 100 }, fromBase: { $0 * 100 }, symbol: "cm"),
        "millimeter": UnitInfo(category: .length, toBase: { $0 / 1000 }, fromBase: { $0 * 1000 }, symbol: "mm"),
        "mile": UnitInfo(category: .length, toBase: { $0 * 1609.344 }, fromBase: { $0 / 1609.344 }, symbol: "mi"),
        "yard": UnitInfo(category: .length, toBase: { $0 * 0.9144 }, fromBase: { $0 / 0.9144 }, symbol: "yd"),
        "foot": UnitInfo(category: .length, toBase: { $0 * 0.3048 }, fromBase: { $0 / 0.3048 }, symbol: "ft"),
        "inch": UnitInfo(category: .length, toBase: { $0 * 0.0254 }, fromBase: { $0 / 0.0254 }, symbol: "in"),
        "nautical_mile": UnitInfo(category: .length, toBase: { $0 * 1852 }, fromBase: { $0 / 1852 }, symbol: "nmi"),

        // 重量 (基准: 千克)
        "kilogram": UnitInfo(category: .weight, toBase: { $0 }, fromBase: { $0 }, symbol: "kg"),
        "gram": UnitInfo(category: .weight, toBase: { $0 / 1000 }, fromBase: { $0 * 1000 }, symbol: "g"),
        "milligram": UnitInfo(category: .weight, toBase: { $0 / 1_000_000 }, fromBase: { $0 * 1_000_000 }, symbol: "mg"),
        "pound": UnitInfo(category: .weight, toBase: { $0 * 0.453592 }, fromBase: { $0 / 0.453592 }, symbol: "lb"),
        "ounce": UnitInfo(category: .weight, toBase: { $0 * 0.0283495 }, fromBase: { $0 / 0.0283495 }, symbol: "oz"),
        "ton": UnitInfo(category: .weight, toBase: { $0 * 1000 }, fromBase: { $0 / 1000 }, symbol: "t"),
        "stone": UnitInfo(category: .weight, toBase: { $0 * 6.35029 }, fromBase: { $0 / 6.35029 }, symbol: "st"),

        // 温度 (特殊处理)
        "celsius": UnitInfo(category: .temperature, toBase: { $0 }, fromBase: { $0 }, symbol: "°C"),
        "fahrenheit": UnitInfo(category: .temperature, toBase: { ($0 - 32) * 5 / 9 }, fromBase: { $0 * 9 / 5 + 32 }, symbol: "°F"),
        "kelvin": UnitInfo(category: .temperature, toBase: { $0 - 273.15 }, fromBase: { $0 + 273.15 }, symbol: "K"),

        // 面积 (基准: 平方米)
        "sqmeter": UnitInfo(category: .area, toBase: { $0 }, fromBase: { $0 }, symbol: "m²"),
        "sqkilometer": UnitInfo(category: .area, toBase: { $0 * 1_000_000 }, fromBase: { $0 / 1_000_000 }, symbol: "km²"),
        "sqfoot": UnitInfo(category: .area, toBase: { $0 * 0.092903 }, fromBase: { $0 / 0.092903 }, symbol: "ft²"),
        "sqmile": UnitInfo(category: .area, toBase: { $0 * 2_589_988 }, fromBase: { $0 / 2_589_988 }, symbol: "mi²"),
        "acre": UnitInfo(category: .area, toBase: { $0 * 4046.86 }, fromBase: { $0 / 4046.86 }, symbol: "acre"),
        "hectare": UnitInfo(category: .area, toBase: { $0 * 10000 }, fromBase: { $0 / 10000 }, symbol: "ha"),

        // 体积 (基准: 升)
        "liter": UnitInfo(category: .volume, toBase: { $0 }, fromBase: { $0 }, symbol: "L"),
        "milliliter": UnitInfo(category: .volume, toBase: { $0 / 1000 }, fromBase: { $0 * 1000 }, symbol: "mL"),
        "gallon": UnitInfo(category: .volume, toBase: { $0 * 3.78541 }, fromBase: { $0 / 3.78541 }, symbol: "gal"),
        "quart": UnitInfo(category: .volume, toBase: { $0 * 0.946353 }, fromBase: { $0 / 0.946353 }, symbol: "qt"),
        "pint": UnitInfo(category: .volume, toBase: { $0 * 0.473176 }, fromBase: { $0 / 0.473176 }, symbol: "pt"),
        "cup": UnitInfo(category: .volume, toBase: { $0 * 0.236588 }, fromBase: { $0 / 0.236588 }, symbol: "cup"),
        "fluidounce": UnitInfo(category: .volume, toBase: { $0 * 0.0295735 }, fromBase: { $0 / 0.0295735 }, symbol: "fl oz"),
        "cubicmeter": UnitInfo(category: .volume, toBase: { $0 * 1000 }, fromBase: { $0 / 1000 }, symbol: "m³"),

        // 速度 (基准: m/s)
        "ms": UnitInfo(category: .speed, toBase: { $0 }, fromBase: { $0 }, symbol: "m/s"),
        "kmh": UnitInfo(category: .speed, toBase: { $0 / 3.6 }, fromBase: { $0 * 3.6 }, symbol: "km/h"),
        "mph": UnitInfo(category: .speed, toBase: { $0 * 0.44704 }, fromBase: { $0 / 0.44704 }, symbol: "mph"),
        "knot": UnitInfo(category: .speed, toBase: { $0 * 0.514444 }, fromBase: { $0 / 0.514444 }, symbol: "kn"),

        // 数据存储 (基准: 字节)
        "byte": UnitInfo(category: .data, toBase: { $0 }, fromBase: { $0 }, symbol: "B"),
        "kilobyte": UnitInfo(category: .data, toBase: { $0 * 1000 }, fromBase: { $0 / 1000 }, symbol: "KB"),
        "megabyte": UnitInfo(category: .data, toBase: { $0 * 1_000_000 }, fromBase: { $0 / 1_000_000 }, symbol: "MB"),
        "gigabyte": UnitInfo(category: .data, toBase: { $0 * 1_000_000_000 }, fromBase: { $0 / 1_000_000_000 }, symbol: "GB"),
        "terabyte": UnitInfo(category: .data, toBase: { $0 * 1_000_000_000_000 }, fromBase: { $0 / 1_000_000_000_000 }, symbol: "TB"),
        "petabyte": UnitInfo(category: .data, toBase: { $0 * 1_000_000_000_000_000 }, fromBase: { $0 / 1_000_000_000_000_000 }, symbol: "PB"),
        "kibibyte": UnitInfo(category: .data, toBase: { $0 * 1024 }, fromBase: { $0 / 1024 }, symbol: "KiB"),
        "mebibyte": UnitInfo(category: .data, toBase: { $0 * 1_048_576 }, fromBase: { $0 / 1_048_576 }, symbol: "MiB"),
        "gibibyte": UnitInfo(category: .data, toBase: { $0 * 1_073_741_824 }, fromBase: { $0 / 1_073_741_824 }, symbol: "GiB"),
        "tebibyte": UnitInfo(category: .data, toBase: { $0 * 1_099_511_627_776 }, fromBase: { $0 / 1_099_511_627_776 }, symbol: "TiB"),

        // 时间 (基准: 秒)
        "second": UnitInfo(category: .time, toBase: { $0 }, fromBase: { $0 }, symbol: "s"),
        "minute": UnitInfo(category: .time, toBase: { $0 * 60 }, fromBase: { $0 / 60 }, symbol: "min"),
        "hour": UnitInfo(category: .time, toBase: { $0 * 3600 }, fromBase: { $0 / 3600 }, symbol: "h"),
        "day": UnitInfo(category: .time, toBase: { $0 * 86400 }, fromBase: { $0 / 86400 }, symbol: "d"),
        "week": UnitInfo(category: .time, toBase: { $0 * 604_800 }, fromBase: { $0 / 604_800 }, symbol: "wk"),
        "month": UnitInfo(category: .time, toBase: { $0 * 2_592_000 }, fromBase: { $0 / 2_592_000 }, symbol: "mo"),
        "year": UnitInfo(category: .time, toBase: { $0 * 31_536_000 }, fromBase: { $0 / 31_536_000 }, symbol: "yr"),
    ]

    func evaluate(_ input: String) async -> CandidateResult? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // 匹配模式: "10 ft in m", "10ft to m", "10 feet to meters"
        // Pattern: <number> <unit> (in|to) <unit>
        let patterns = [
            #"^(-?\d+\.?\d*)\s*([a-z²³/\s]+?)\s+(?:in|to)\s+([a-z²³/\s]+)$"#,
            #"^(-?\d+\.?\d*)\s*([°]?[a-z]+)\s+(?:in|to)\s+([°]?[a-z]+)$"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
                continue
            }

            let range = NSRange(normalized.startIndex..., in: normalized)
            guard let match = regex.firstMatch(in: normalized, range: range),
                  let valueRange = Range(match.range(at: 1), in: normalized),
                  let sourceUnitRange = Range(match.range(at: 2), in: normalized),
                  let targetUnitRange = Range(match.range(at: 3), in: normalized),
                  let value = Double(normalized[valueRange])
            else {
                continue
            }

            let sourceUnitStr = String(normalized[sourceUnitRange]).trimmingCharacters(in: .whitespaces)
            let targetUnitStr = String(normalized[targetUnitRange]).trimmingCharacters(in: .whitespaces)

            // 解析单位
            guard let sourceUnit = resolveUnit(sourceUnitStr),
                  let targetUnit = resolveUnit(targetUnitStr)
            else {
                continue
            }

            // 检查单位类别是否相同
            guard sourceUnit.category == targetUnit.category else {
                return .error(
                    kind: .unit,
                    message: "Cannot convert between different unit types",
                    suggestion: "Try converting units of the same type (e.g., length to length)",
                )
            }

            // 执行转换
            let baseValue = sourceUnit.toBase(value)
            let result = targetUnit.fromBase(baseValue)

            let formatted = formatResult(result)
            let resultStr = "\(formatted) \(targetUnit.symbol)"
            let sourceValueStr = "\(formatResult(value)) \(sourceUnit.symbol)"

            return .unit(
                result: resultStr,
                sourceValue: sourceValueStr,
                sourceUnit: sourceUnit.symbol,
                targetUnit: targetUnit.symbol,
                confidence: 0.95,
            )
        }

        return nil
    }

    // MARK: - 辅助方法

    /// 解析单位字符串到 UnitInfo
    private func resolveUnit(_ input: String) -> UnitInfo? {
        let normalized = input.lowercased().trimmingCharacters(in: .whitespaces)

        // 先尝试直接查找
        if let unit = Self.units[normalized] {
            return unit
        }

        // 尝试通过别名查找
        if let standardName = Self.unitAliases[normalized],
           let unit = Self.units[standardName]
        {
            return unit
        }

        return nil
    }

    /// 格式化数值结果
    private func formatResult(_ value: Double) -> String {
        // 检查是否为整数
        if value.truncatingRemainder(dividingBy: 1) == 0, abs(value) < Double(Int.max) {
            return String(Int(value))
        }

        // 保留合理的小数位数
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 6
        formatter.minimumFractionDigits = 0
        formatter.usesGroupingSeparator = true

        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}
