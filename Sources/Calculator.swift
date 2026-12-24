import Foundation

/// Small safe expression evaluator: + - * / ^ %, parentheses, decimal comma.
enum Calculator {
    static func evaluate(_ input: String) -> String? {
        let text = Array(input.replacingOccurrences(of: ",", with: ".").filter { !$0.isWhitespace })
        guard text.contains(where: { "+-*/^%×÷".contains($0) }),
              text.contains(where: \.isNumber), text.count < 200 else { return nil }
        var i = 0, depth = 0

        func peek() -> Character? { i < text.count ? text[i] : nil }
        func take(_ options: String) -> Character? {
            guard let c = peek(), options.contains(c) else { return nil }
            i += 1
            return c
        }
        func sum() -> Double? {
            guard var value = product() else { return nil }
            while let op = take("+-") {
                guard let next = product() else { return nil }
                value = op == "+" ? value + next : value - next
            }
            return value
        }
        func product() -> Double? {
            guard var value = unary() else { return nil }
            while let op = take("*/×÷") {
                guard let next = unary() else { return nil }
                value = op == "*" || op == "×" ? value * next : value / next
            }
            return value
        }
        func unary() -> Double? {
            depth += 1
            defer { depth -= 1 }
            guard depth < 40 else { return nil }
            if take("-") != nil { return unary().map { -$0 } }
            guard let base = primary() else { return nil }
            if take("^") != nil { return unary().map { pow(base, $0) } }
            return base
        }
        func primary() -> Double? {
            var value: Double
            if take("(") != nil {
                guard let inner = sum(), take(")") != nil else { return nil }
                value = inner
            } else {
                var digits = ""
                while let c = take("0123456789.") { digits.append(c) }
                guard let number = Double(digits) else { return nil }
                value = number
            }
            while take("%") != nil { value /= 100 }
            return value
        }

        guard let value = sum(), i == text.count, value.isFinite else { return nil }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.maximumFractionDigits = 8
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: value))
    }
}
