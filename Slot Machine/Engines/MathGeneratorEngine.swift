import Foundation

struct MathProblem: Identifiable, Sendable {
    let id: UUID
    let tier: MathTier
    let categoryLabel: String
    let prompt: String
    let hintText: String
    let answer: Int
    let isBossLayer: Bool
    let bossLayerIndex: Int
    let estimatedBaseCredits: Double
    let estimatedBaseXP: Double
}

/// Procedural Abstract Syntax Tree (AST) & Answer-First math problem generator.
/// Guarantees every generated problem resolves to an exact integer answer.
final class MathGeneratorEngine {
    private enum ASTOp: CaseIterable {
        case add, subtract, multiply, divide
    }

    private indirect enum ExprNode {
        case literal(Int)
        case binary(ASTOp, ExprNode, ExprNode)

        var value: Int {
            switch self {
            case .literal(let v): return v
            case .binary(.add, let l, let r): return l.value + r.value
            case .binary(.subtract, let l, let r): return l.value - r.value
            case .binary(.multiply, let l, let r): return l.value * r.value
            case .binary(.divide, let l, let r): return r.value == 0 ? 0 : l.value / r.value
            }
        }

        func formatted(parentPrecedence: Int = 0) -> String {
            switch self {
            case .literal(let v):
                return v < 0 ? "(\(v))" : "\(v)"
            case .binary(let op, let l, let r):
                let prec: Int
                let symbol: String
                switch op {
                case .add: prec = 1; symbol = "+"
                case .subtract: prec = 1; symbol = "-"
                case .multiply: prec = 2; symbol = "×"
                case .divide: prec = 2; symbol = "÷"
                }
                let leftStr = l.formatted(parentPrecedence: prec)
                let rightPrec = (op == .subtract || op == .divide) ? prec + 1 : prec
                let rightStr = r.formatted(parentPrecedence: rightPrec)
                let combined = "\(leftStr) \(symbol) \(rightStr)"
                return prec < parentPrecedence ? "(\(combined))" : combined
            }
        }
    }

    func generateProblem(
        tier: MathTier,
        adaptiveOffset: Double,
        isBossLayer: Bool = false,
        bossLayerIndex: Int = 0
    ) -> MathProblem {
        var rng = SystemRandomNumberGenerator()
        let scale = max(0, min(4, Int(adaptiveOffset.rounded())))

        switch tier {
        case .tier1:
            return generateTier1(scale: scale, isBossLayer: isBossLayer, bossLayerIndex: bossLayerIndex, rng: &rng)
        case .tier2:
            return generateTier2(scale: scale, isBossLayer: isBossLayer, bossLayerIndex: bossLayerIndex, rng: &rng)
        case .tier3:
            return generateTier3(scale: scale, isBossLayer: isBossLayer, bossLayerIndex: bossLayerIndex, rng: &rng)
        case .tier4:
            return generateTier4(scale: scale, isBossLayer: isBossLayer, bossLayerIndex: bossLayerIndex, rng: &rng)
        case .tier5:
            return generateTier5(scale: scale, isBossLayer: isBossLayer, bossLayerIndex: bossLayerIndex, rng: &rng)
        }
    }

    func generateGambleHashProblem() -> MathProblem {
        var rng = SystemRandomNumberGenerator()
        let useAlgebra = Bool.random(using: &rng)
        if useAlgebra {
            let x = Int.random(in: 2...12, using: &rng)
            let a = Int.random(in: 2...6, using: &rng)
            let b = Int.random(in: 1...15, using: &rng)
            let rhs = a * x + b
            return MathProblem(
                id: UUID(),
                tier: .tier2,
                categoryLabel: "Gamble Hash",
                prompt: "Solve for x:  \(a)x + \(b) = \(rhs)",
                hintText: "Rapid Double-or-Nothing Challenge",
                answer: x,
                isBossLayer: false,
                bossLayerIndex: 0,
                estimatedBaseCredits: 0,
                estimatedBaseXP: 0
            )
        } else {
            let a = Int.random(in: 4...15, using: &rng)
            let b = Int.random(in: 3...12, using: &rng)
            let c = Int.random(in: 5...25, using: &rng)
            let addSign = Bool.random(using: &rng)
            let ans = addSign ? (a * b + c) : (a * b - c)
            let op = addSign ? "+" : "-"
            return MathProblem(
                id: UUID(),
                tier: .tier1,
                categoryLabel: "Gamble Hash",
                prompt: "\(a) × \(b) \(op) \(c)",
                hintText: "Rapid Double-or-Nothing Challenge",
                answer: ans,
                isBossLayer: false,
                bossLayerIndex: 0,
                estimatedBaseCredits: 0,
                estimatedBaseXP: 0
            )
        }
    }

    // MARK: - Tier 1: Speed Arithmetic (AST with Factor-Safe Division)
    private func generateTier1(
        scale: Int,
        isBossLayer: Bool,
        bossLayerIndex: Int,
        rng: inout SystemRandomNumberGenerator
    ) -> MathProblem {
        let maxFactor = 9 + scale * 3
        let divisor = Int.random(in: 2...(6 + scale), using: &rng)
        let quotient = Int.random(in: 2...(8 + scale * 2), using: &rng)
        let dividend = divisor * quotient
        let divNode = ExprNode.binary(.divide, .literal(dividend), .literal(divisor))

        let mulLeft = Int.random(in: 3...maxFactor, using: &rng)
        let mulRight = Int.random(in: 2...(8 + scale), using: &rng)
        let mulNode = ExprNode.binary(.multiply, .literal(mulLeft), .literal(mulRight))

        let offset = Int.random(in: 4...(18 + scale * 6), using: &rng)
        let pattern = Int.random(in: 0...2, using: &rng)

        let root: ExprNode
        switch pattern {
        case 0:
            // (a × b) + (c ÷ d) - e
            let sumNode = ExprNode.binary(.add, mulNode, divNode)
            root = ExprNode.binary(.subtract, sumNode, .literal(offset))
        case 1:
            // (c ÷ d) × k + e
            let k = Int.random(in: 2...5, using: &rng)
            let scaledDiv = ExprNode.binary(.multiply, divNode, .literal(k))
            root = ExprNode.binary(.add, scaledDiv, .literal(offset))
        default:
            // (a × b) - (c ÷ d) + e
            let diffNode = ExprNode.binary(.subtract, mulNode, divNode)
            root = ExprNode.binary(.add, diffNode, .literal(offset))
        }

        return MathProblem(
            id: UUID(),
            tier: .tier1,
            categoryLabel: "Speed Arithmetic",
            prompt: "\(root.formatted()) = ?",
            hintText: "Evaluate using order of operations",
            answer: root.value,
            isBossLayer: isBossLayer,
            bossLayerIndex: bossLayerIndex,
            estimatedBaseCredits: MathTier.tier1.baseCredits,
            estimatedBaseXP: MathTier.tier1.baseXP
        )
    }

    // MARK: - Tier 2: Linear Algebra (ax + b = cx + d)
    private func generateTier2(
        scale: Int,
        isBossLayer: Bool,
        bossLayerIndex: Int,
        rng: inout SystemRandomNumberGenerator
    ) -> MathProblem {
        let range = 9 + scale * 3
        let x = Int.random(in: -range...range, using: &rng)
        var a = Int.random(in: 2...(7 + scale), using: &rng)
        if Bool.random(using: &rng) { a = -a }
        var c = Int.random(in: 1...(5 + scale), using: &rng)
        if Bool.random(using: &rng) { c = -c }
        if a == c { c += 2 }

        let b = Int.random(in: -20...20, using: &rng)
        let d = (a - c) * x + b

        let lhs = formatLinearSide(coeff: a, constant: b)
        let rhs = formatLinearSide(coeff: c, constant: d)

        return MathProblem(
            id: UUID(),
            tier: .tier2,
            categoryLabel: "Linear Algebra",
            prompt: "Solve for x:  \(lhs) = \(rhs)",
            hintText: "Isolate x (integers may be negative)",
            answer: x,
            isBossLayer: isBossLayer,
            bossLayerIndex: bossLayerIndex,
            estimatedBaseCredits: MathTier.tier2.baseCredits,
            estimatedBaseXP: MathTier.tier2.baseXP
        )
    }

    // MARK: - Tier 3: Exponents, Radicals & Logarithms
    private func generateTier3(
        scale: Int,
        isBossLayer: Bool,
        bossLayerIndex: Int,
        rng: inout SystemRandomNumberGenerator
    ) -> MathProblem {
        let variant = Int.random(in: 0...2, using: &rng)
        let prompt: String
        let answer: Int

        switch variant {
        case 0:
            // log_b(b^k) + √(m^2)
            let base = Int.random(in: 2...5, using: &rng)
            let k = Int.random(in: 2...(4 + min(1, scale)), using: &rng)
            let powVal = Int(pow(Double(base), Double(k)))
            let m = Int.random(in: 3...(12 + scale * 2), using: &rng)
            let sqVal = m * m
            let addSign = Bool.random(using: &rng)
            if addSign {
                prompt = "log\(subscriptDigits(base))(\(powVal)) + √\(sqVal) = ?"
                answer = k + m
            } else {
                prompt = "√\(sqVal) - log\(subscriptDigits(base))(\(powVal)) = ?"
                answer = m - k
            }
        case 1:
            // p^e ± √(m^2)
            let p = Int.random(in: 2...(4 + min(2, scale)), using: &rng)
            let e = Int.random(in: 2...3, using: &rng)
            let m = Int.random(in: 2...(11 + scale), using: &rng)
            let powResult = Int(pow(Double(p), Double(e)))
            let addSign = Bool.random(using: &rng)
            prompt = "\(p)\(superscriptDigits(e)) \(addSign ? "+" : "-") √\(m * m) = ?"
            answer = addSign ? (powResult + m) : (powResult - m)
        default:
            // k × log_b(b^p) + c^2
            let base = Int.random(in: 2...4, using: &rng)
            let p = Int.random(in: 2...4, using: &rng)
            let powVal = Int(pow(Double(base), Double(p)))
            let k = Int.random(in: 2...5, using: &rng)
            let c = Int.random(in: 2...(6 + scale), using: &rng)
            prompt = "\(k) · log\(subscriptDigits(base))(\(powVal)) + \(c)² = ?"
            answer = k * p + c * c
        }

        return MathProblem(
            id: UUID(),
            tier: .tier3,
            categoryLabel: "Exponents, Radicals & Logs",
            prompt: prompt,
            hintText: "Simplify powers, roots, and logarithms",
            answer: answer,
            isBossLayer: isBossLayer,
            bossLayerIndex: bossLayerIndex,
            estimatedBaseCredits: MathTier.tier3.baseCredits,
            estimatedBaseXP: MathTier.tier3.baseXP
        )
    }

    // MARK: - Tier 4: Limits & Point Derivatives
    private func generateTier4(
        scale: Int,
        isBossLayer: Bool,
        bossLayerIndex: Int,
        rng: inout SystemRandomNumberGenerator
    ) -> MathProblem {
        let isLimit = Int.random(in: 0...3, using: &rng) == 0

        if isLimit {
            // lim_{x->k} ((x^2 - k^2) / (x - k) + m) = 2k + m
            let k = Int.random(in: 1...(6 + scale), using: &rng)
            let kSq = k * k
            let m = Int.random(in: -8...10, using: &rng)
            let mStr = m == 0 ? "" : (m > 0 ? " + \(m)" : " - \(abs(m))")
            let prompt = "lim (x → \(k))  [(x² - \(kSq)) / (x - \(k))]\(mStr) = ?"
            return MathProblem(
                id: UUID(),
                tier: .tier4,
                categoryLabel: "Limits",
                prompt: prompt,
                hintText: "Factor the numerator to cancel the discontinuity",
                answer: 2 * k + m,
                isBossLayer: isBossLayer,
                bossLayerIndex: bossLayerIndex,
                estimatedBaseCredits: MathTier.tier4.baseCredits,
                estimatedBaseXP: MathTier.tier4.baseXP
            )
        } else {
            // Point derivative: f(x) = c3*x^3 + c2*x^2 + c1*x + c0, find f'(k)
            var c3 = Int.random(in: -3...(3 + min(2, scale)), using: &rng)
            if c3 == 0 { c3 = 2 }
            let c2 = Int.random(in: -5...5, using: &rng)
            let c1 = Int.random(in: -8...8, using: &rng)
            let c0 = Int.random(in: -12...12, using: &rng)
            let k = Int.random(in: -2...3, using: &rng)

            let poly = formatPolynomial(c3: c3, c2: c2, c1: c1, c0: c0)
            let derivativeAtK = 3 * c3 * k * k + 2 * c2 * k + c1

            return MathProblem(
                id: UUID(),
                tier: .tier4,
                categoryLabel: "Point Derivative",
                prompt: "Given f(x) = \(poly),  find f'(\(k))",
                hintText: "Differentiate term-by-term and evaluate at x = \(k)",
                answer: derivativeAtK,
                isBossLayer: isBossLayer,
                bossLayerIndex: bossLayerIndex,
                estimatedBaseCredits: MathTier.tier4.baseCredits,
                estimatedBaseXP: MathTier.tier4.baseXP
            )
        }
    }

    // MARK: - Tier 5: Definite Integrals (Normalized Exact-Integer Polynomials)
    private func generateTier5(
        scale: Int,
        isBossLayer: Bool,
        bossLayerIndex: Int,
        rng: inout SystemRandomNumberGenerator
    ) -> MathProblem {
        let a = Int.random(in: -1...2, using: &rng)
        let span = Int.random(in: 1...(2 + min(2, scale)), using: &rng)
        let b = a + span

        // Antiderivative F(x) = c2*x^3 + c1*x^2 + c0*x -> integrand f(x) = 3*c2*x^2 + 2*c1*x + c0
        var c2 = Int.random(in: -2...(2 + min(1, scale)), using: &rng)
        if c2 == 0 { c2 = 1 }
        let c1 = Int.random(in: -4...4, using: &rng)
        let c0 = Int.random(in: -6...6, using: &rng)

        let integrand = formatPolynomial(c3: 0, c2: 3 * c2, c1: 2 * c1, c0: c0)

        func antiderivative(_ x: Int) -> Int {
            c2 * x * x * x + c1 * x * x + c0 * x
        }

        let answer = antiderivative(b) - antiderivative(a)
        let prompt = "∫[\(a) to \(b)] (\(integrand)) dx = ?"

        return MathProblem(
            id: UUID(),
            tier: .tier5,
            categoryLabel: "Definite Integral",
            prompt: prompt,
            hintText: "Compute F(\(b)) - F(\(a)) via the Fundamental Theorem",
            answer: answer,
            isBossLayer: isBossLayer,
            bossLayerIndex: bossLayerIndex,
            estimatedBaseCredits: MathTier.tier5.baseCredits,
            estimatedBaseXP: MathTier.tier5.baseXP
        )
    }

    // MARK: - Formatting Helpers
    private func formatLinearSide(coeff: Int, constant: Int) -> String {
        var parts: [String] = []
        if coeff == 1 {
            parts.append("x")
        } else if coeff == -1 {
            parts.append("-x")
        } else {
            parts.append("\(coeff)x")
        }
        if constant > 0 {
            parts.append("+ \(constant)")
        } else if constant < 0 {
            parts.append("- \(abs(constant))")
        }
        return parts.joined(separator: " ")
    }

    private func formatPolynomial(c3: Int, c2: Int, c1: Int, c0: Int) -> String {
        let terms: [(Int, String)] = [(c3, "x³"), (c2, "x²"), (c1, "x"), (c0, "")]
        var result = ""
        for (coeff, variable) in terms where coeff != 0 {
            let absCoeff = abs(coeff)
            let magString: String
            if variable.isEmpty {
                magString = "\(absCoeff)"
            } else if absCoeff == 1 {
                magString = variable
            } else {
                magString = "\(absCoeff)\(variable)"
            }

            if result.isEmpty {
                result = coeff < 0 ? "-\(magString)" : magString
            } else {
                result += coeff < 0 ? " - \(magString)" : " + \(magString)"
            }
        }
        return result.isEmpty ? "0" : result
    }

    private func superscriptDigits(_ n: Int) -> String {
        let map: [Character: Character] = [
            "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
            "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻"
        ]
        return String(String(n).map { map[$0] ?? $0 })
    }

    private func subscriptDigits(_ n: Int) -> String {
        let map: [Character: Character] = [
            "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
            "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"
        ]
        return String(String(n).map { map[$0] ?? $0 })
    }
}
