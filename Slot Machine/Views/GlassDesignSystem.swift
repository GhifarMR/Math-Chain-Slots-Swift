import SwiftUI

struct DynamicMeshBackdrop: View {
    let theme: GlassThemeID
    let isFeverActive: Bool
    let isBossActive: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let driftX = Float(sin(t * 0.25) * 0.08)
            let driftY = Float(cos(t * 0.21) * 0.08)

            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    [0.0, 0.0], [0.5 + driftX, 0.0], [1.0, 0.0],
                    [0.0, 0.5 + driftY], [0.5 - driftX, 0.5 + driftY], [1.0, 0.5 - driftY],
                    [0.0, 1.0], [0.5 + driftX, 1.0], [1.0, 1.0]
                ],
                colors: paletteColors
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.9), value: isFeverActive)
            .animation(.easeInOut(duration: 0.6), value: isBossActive)
            .animation(.easeInOut(duration: 0.6), value: theme)
        }
    }

    private var paletteColors: [Color] {
        if isBossActive {
            return [
                Color(red: 0.14, green: 0.03, blue: 0.06),
                Color(red: 0.34, green: 0.06, blue: 0.12),
                Color(red: 0.18, green: 0.04, blue: 0.08),
                Color(red: 0.26, green: 0.05, blue: 0.10),
                Color(red: 0.56, green: 0.10, blue: 0.16),
                Color(red: 0.22, green: 0.04, blue: 0.09),
                Color(red: 0.09, green: 0.02, blue: 0.05),
                Color(red: 0.28, green: 0.06, blue: 0.10),
                Color(red: 0.12, green: 0.02, blue: 0.06)
            ]
        }

        if isFeverActive {
            return [
                Color(red: 0.22, green: 0.12, blue: 0.04),
                Color(red: 0.62, green: 0.38, blue: 0.06),
                Color(red: 0.35, green: 0.14, blue: 0.05),
                Color(red: 0.45, green: 0.22, blue: 0.04),
                Color(red: 0.85, green: 0.58, blue: 0.12),
                Color(red: 0.52, green: 0.20, blue: 0.08),
                Color(red: 0.16, green: 0.08, blue: 0.04),
                Color(red: 0.56, green: 0.32, blue: 0.06),
                Color(red: 0.20, green: 0.09, blue: 0.05)
            ]
        }

        switch theme {
        case .sonomaGlass:
            return [
                Color(red: 0.06, green: 0.11, blue: 0.22),
                Color(red: 0.10, green: 0.26, blue: 0.42),
                Color(red: 0.08, green: 0.15, blue: 0.30),
                Color(red: 0.09, green: 0.20, blue: 0.34),
                Color(red: 0.14, green: 0.38, blue: 0.52),
                Color(red: 0.18, green: 0.18, blue: 0.40),
                Color(red: 0.05, green: 0.08, blue: 0.16),
                Color(red: 0.11, green: 0.22, blue: 0.36),
                Color(red: 0.07, green: 0.10, blue: 0.22)
            ]
        case .obsidianTitanium:
            return [
                Color(red: 0.05, green: 0.05, blue: 0.06),
                Color(red: 0.12, green: 0.13, blue: 0.15),
                Color(red: 0.07, green: 0.07, blue: 0.09),
                Color(red: 0.10, green: 0.10, blue: 0.12),
                Color(red: 0.22, green: 0.18, blue: 0.12),
                Color(red: 0.12, green: 0.12, blue: 0.14),
                Color(red: 0.04, green: 0.04, blue: 0.05),
                Color(red: 0.14, green: 0.12, blue: 0.10),
                Color(red: 0.06, green: 0.06, blue: 0.08)
            ]
        case .macintosh1984:
            return [
                Color(red: 0.03, green: 0.08, blue: 0.05),
                Color(red: 0.06, green: 0.18, blue: 0.10),
                Color(red: 0.04, green: 0.10, blue: 0.06),
                Color(red: 0.05, green: 0.15, blue: 0.08),
                Color(red: 0.10, green: 0.28, blue: 0.14),
                Color(red: 0.05, green: 0.14, blue: 0.08),
                Color(red: 0.02, green: 0.06, blue: 0.03),
                Color(red: 0.06, green: 0.16, blue: 0.09),
                Color(red: 0.03, green: 0.08, blue: 0.04)
            ]
        case .holoIridescent:
            return [
                Color(red: 0.14, green: 0.08, blue: 0.28),
                Color(red: 0.08, green: 0.34, blue: 0.44),
                Color(red: 0.30, green: 0.10, blue: 0.38),
                Color(red: 0.12, green: 0.26, blue: 0.45),
                Color(red: 0.42, green: 0.16, blue: 0.48),
                Color(red: 0.10, green: 0.36, blue: 0.42),
                Color(red: 0.08, green: 0.06, blue: 0.20),
                Color(red: 0.24, green: 0.14, blue: 0.40),
                Color(red: 0.08, green: 0.18, blue: 0.32)
            ]
        }
    }
}

struct GlassPanelModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var material: Material = .ultraThinMaterial
    var borderColor: Color = .white.opacity(0.24)
    var borderWidth: CGFloat = 1.0

    func body(content: Content) -> some View {
        content
            .background(material, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                borderColor,
                                borderColor.opacity(0.35),
                                Color.white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: borderWidth
                    )
            )
            .shadow(color: .black.opacity(0.24), radius: 14, x: 0, y: 8)
    }
}

/// Static Metal-cached background for inner cards. Avoids nested WindowServer Gaussian blurs
/// and drop shadows while preserving crisp translucent depth and 1px specular borders.
struct GlassCardBackground: View {
    var cornerRadius: CGFloat = 14
    var fillColor: Color = Color(red: 0.08, green: 0.13, blue: 0.22).opacity(0.60)
    var borderColor: Color = .white.opacity(0.18)
    var borderWidth: CGFloat = 1.0

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                borderColor,
                                borderColor.opacity(0.32),
                                Color.white.opacity(0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: borderWidth
                    )
            )
            .drawingGroup()
    }
}

struct InnerGlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var fillColor: Color = Color(red: 0.08, green: 0.13, blue: 0.22).opacity(0.60)
    var borderColor: Color = .white.opacity(0.18)
    var borderWidth: CGFloat = 1.0

    func body(content: Content) -> some View {
        content
            .background {
                GlassCardBackground(
                    cornerRadius: cornerRadius,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    borderWidth: borderWidth
                )
            }
    }
}

extension View {
    /// Blur + drop shadow reserved strictly for major outer container panels.
    func glassPanel(
        cornerRadius: CGFloat = 18,
        material: Material = .ultraThinMaterial,
        borderColor: Color = .white.opacity(0.24),
        borderWidth: CGFloat = 1.0
    ) -> some View {
        modifier(
            GlassPanelModifier(
                cornerRadius: cornerRadius,
                material: material,
                borderColor: borderColor,
                borderWidth: borderWidth
            )
        )
    }

    /// Lightweight cached inner card with zero nested blur and zero drop shadow.
    func innerGlassCard(
        cornerRadius: CGFloat = 14,
        fillColor: Color = Color(red: 0.08, green: 0.13, blue: 0.22).opacity(0.60),
        borderColor: Color = .white.opacity(0.18),
        borderWidth: CGFloat = 1.0
    ) -> some View {
        modifier(
            InnerGlassCardModifier(
                cornerRadius: cornerRadius,
                fillColor: fillColor,
                borderColor: borderColor,
                borderWidth: borderWidth
            )
        )
    }
}

struct CircularCountdownRing: View {
    let title: String
    let remaining: TimeInterval
    let progress: Double
    let tint: Color
    let systemImage: String
    let isPaused: Bool

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.14), lineWidth: 3.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(tint, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.12), value: progress)

                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tint)
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 4) {
                    Text(formatSeconds(remaining))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                    if isPaused {
                        Text("PAUSED")
                            .font(.system(size: 8, weight: .bold))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.orange.opacity(0.25), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .innerGlassCard(cornerRadius: 12, borderColor: tint.opacity(0.45))
    }

    private func formatSeconds(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(ceil(seconds)))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

struct SymbolTileBadge: View {
    let symbol: SlotSymbol
    let compact: Bool

    var body: some View {
        VStack(spacing: compact ? 2 : 4) {
            if symbol == .wild {
                Text("WILD")
                    .font(.system(size: compact ? 13 : 16, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
                    )
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.yellow.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
            } else if symbol == .multiplier2x {
                Text("2×")
                    .font(.system(size: compact ? 20 : 26, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.cyan, .mint], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            } else if symbol == .seven {
                Text("777")
                    .font(.system(size: compact ? 18 : 24, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.red, .orange, .yellow], startPoint: .top, endPoint: .bottom)
                    )
            } else {
                Text(symbol.glyph)
                    .font(.system(size: compact ? 24 : 32))
            }

            if !compact {
                Text(symbol.displayName)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}
