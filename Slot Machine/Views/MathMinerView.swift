import SwiftUI

struct MathMinerView: View {
    @Bindable var appState: AppState
    @FocusState private var isAnswerFieldFocused: Bool

    var body: some View {
        VStack(spacing: 16) {
            // Tier Selector & Mining Telemetry
            tierSelectorBar

            // Main Crystalline Math Block Terminal
            HStack(spacing: 18) {
                crystalBlockStage
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                miningSidebar
                    .frame(width: 310)
            }
            .frame(maxHeight: .infinity)
        }
        .onAppear {
            isAnswerFieldFocused = true
        }
        .onChange(of: appState.currentProblem?.id) { _, _ in
            isAnswerFieldFocused = true
        }
    }

    private var tierSelectorBar: some View {
        HStack(spacing: 10) {
            ForEach(MathTier.allCases) { tier in
                let isSelected = appState.selectedMathTier == tier
                let isUnlocked = appState.profile.level >= tier.requiredLevel
                Button {
                    appState.selectMathTier(tier)
                } label: {
                    HStack(spacing: 6) {
                        if !isUnlocked {
                            Image(systemName: "lock.fill")
                                .font(.caption2)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Tier \(tier.rawValue)")
                                .font(.caption2.weight(.bold))
                            Text(tier.shortName)
                                .font(.caption.weight(isSelected ? .bold : .medium))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(tier.tintColor.opacity(0.28))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(tier.tintColor.opacity(0.75), lineWidth: 1)
                                )
                        }
                    }
                    .opacity(isUnlocked ? 1.0 : 0.48)
                }
                .buttonStyle(.plain)
                .help(isUnlocked ? tier.name : "Unlocks at Level \(tier.requiredLevel)")
            }

            Spacer()

            // Streak Multiplier Pill
            HStack(spacing: 8) {
                Image(systemName: "bolt.horizontal.fill")
                    .foregroundStyle(.yellow)
                VStack(alignment: .trailing, spacing: 1) {
                    Text("Streak \(String(format: "%.1f×", appState.streakMultiplier))")
                        .font(.subheadline.weight(.black).monospacedDigit())
                    Text("Solve < 5s to scale")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .glassPanel(cornerRadius: 12, material: .regularMaterial, borderColor: .yellow.opacity(0.45))
        }
        .padding(8)
        .glassPanel(cornerRadius: 16, material: .regularMaterial)
    }

    private var crystalBlockStage: some View {
        let problem = appState.currentProblem
        let isBoss = appState.isFirewallBossActive
        let accent = isBoss ? Color.red : (problem?.tier.tintColor ?? .cyan)

        return VStack(spacing: 18) {
            // Header Badges
            HStack {
                if isBoss {
                    Label("FIREWALL BOSS • LAYER \(appState.bossLayerIndex + 1) / 3", systemImage: "shield.lefthalf.filled.trianglebadge.exclamationmark")
                        .font(.subheadline.weight(.black))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.red.opacity(0.28), in: Capsule())
                        .foregroundStyle(.red)
                } else if let problem {
                    Label(problem.categoryLabel, systemImage: "cube.transparent.fill")
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(accent.opacity(0.22), in: Capsule())
                        .foregroundStyle(accent)
                }

                Spacer()

                if isBoss {
                    Text(String(format: "%.1fs", appState.bossSecondsRemaining))
                        .font(.title3.weight(.black).monospacedDigit())
                        .foregroundStyle(appState.bossSecondsRemaining < 6 ? .red : .orange)
                } else {
                    Text("Blocks to Boss: \(max(0, 25 - appState.profile.blocksSinceLastBoss))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            // Crystalline Math Block Visual with Progressive Fractures
            ZStack {
                CrystallineBlockCanvas(
                    tint: accent,
                    fractureProgress: appState.fractureProgress,
                    isBoss: isBoss
                )
                .frame(width: 240, height: 180)

                VStack(spacing: 8) {
                    Text(problem?.prompt ?? "Generating Block...")
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .glassPanel(cornerRadius: 16, material: .regularMaterial, borderColor: accent.opacity(0.6))

                    if let hint = problem?.hintText {
                        Text(hint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            // Input & Action Row
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    TextField("Type integer answer...", text: Binding(
                        get: { appState.mathInputText },
                        set: { appState.updateMathInput($0) }
                    ))
                    .textFieldStyle(.plain)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(width: 230)
                    .glassPanel(cornerRadius: 13, material: .regularMaterial, borderColor: accent.opacity(0.65))
                    .focused($isAnswerFieldFocused)
                    .onSubmit {
                        appState.submitMathAnswer()
                    }

                    Button {
                        appState.submitMathAnswer()
                    } label: {
                        Label("Submit (⏎)", systemImage: "hammer.fill")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)

                    Button {
                        appState.skipCurrentBlock()
                    } label: {
                        Label("Skip (Esc)", systemImage: "forward.end.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                    }
                    .buttonStyle(.bordered)
                    .keyboardShortcut(.escape, modifiers: [])

                    if appState.profile.quantumHacks > 0 {
                        Button {
                            appState.deployQuantumHack()
                        } label: {
                            Label("Quantum Hack (\(appState.profile.quantumHacks))", systemImage: "wand.and.stars")
                                .font(.subheadline.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 11)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.purple)
                    }
                }

                if let feedback = appState.mathFeedbackMessage {
                    Text(feedback)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(appState.mathFeedbackIsPositive ? .green : .orange)
                }
            }
        }
        .padding(24)
        .glassPanel(
            cornerRadius: 24,
            material: .ultraThinMaterial,
            borderColor: isBoss ? .red.opacity(0.7) : .white.opacity(0.25),
            borderWidth: isBoss ? 1.5 : 1.0
        )
    }

    private var miningSidebar: some View {
        let estCredits = ((appState.currentProblem?.estimatedBaseCredits ?? 25)
            * appState.gpuHashrateMultiplier
            * appState.streakMultiplier).rounded()
        let estXP = ((appState.currentProblem?.estimatedBaseXP ?? 18)
            * appState.profile.genesisXPMultiplier).rounded()

        return VStack(alignment: .leading, spacing: 14) {
            Text("Mining Rig Telemetry")
                .font(.headline.weight(.bold))

            VStack(spacing: 10) {
                telemetryRow(label: "Estimated Yield", value: "+\(Int(estCredits)) HC", tint: .yellow)
                telemetryRow(label: "Estimated XP", value: "+\(Int(estXP)) XP", tint: .cyan)
                telemetryRow(label: "GPU Hashrate Amp", value: "\(Int(appState.gpuHashrateMultiplier * 100))%", tint: .mint)
                telemetryRow(label: "Blocks Shattered", value: "\(appState.profile.blocksSolvedTotal)", tint: .primary)
            }
            .padding(12)
            .glassPanel(cornerRadius: 14, material: .regularMaterial)

            // Grid Decryption Quota Card
            VStack(alignment: .leading, spacing: 8) {
                Label("Chassis Decryption", systemImage: "lock.open.fill")
                    .font(.subheadline.weight(.bold))
                if appState.profile.encryptedTileCount > 0 {
                    Text("\(appState.profile.encryptedTileCount) frosted slot tile(s) locked")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(
                        value: Double(appState.profile.blocksTowardNextDecrypt),
                        total: Double(appState.profile.blocksRequiredPerDecrypt)
                    )
                    Text("\(appState.profile.blocksTowardNextDecrypt) / \(appState.profile.blocksRequiredPerDecrypt) blocks for next tile")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("All active chassis tiles decrypted!")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
            .padding(12)
            .glassPanel(cornerRadius: 14, material: .regularMaterial)

            // Synergy Inventory
            VStack(alignment: .leading, spacing: 8) {
                Label("Cross-Loop Drops", systemImage: "arrow.triangle.2.circlepath")
                    .font(.subheadline.weight(.bold))
                Text("Mining blocks drops Free Spin Tickets & Multiplier Orbs for Slot Lounge, charges Heat Meter, and activates Calculus Chip Wild boosts on Tier 4–5.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .glassPanel(cornerRadius: 14, material: .regularMaterial)

            Spacer()
        }
        .padding(16)
        .glassPanel(cornerRadius: 22, material: .regularMaterial)
    }

    private func telemetryRow(label: String, value: String, tint: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
        }
    }
}

struct CrystallineBlockCanvas: View {
    let tint: Color
    let fractureProgress: Double
    let isBoss: Bool

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let w = size.width * 0.42
            let h = size.height * 0.45

            let vertices = [
                CGPoint(x: center.x, y: center.y - h),
                CGPoint(x: center.x + w, y: center.y - h * 0.32),
                CGPoint(x: center.x + w * 0.82, y: center.y + h * 0.68),
                CGPoint(x: center.x, y: center.y + h),
                CGPoint(x: center.x - w * 0.82, y: center.y + h * 0.68),
                CGPoint(x: center.x - w, y: center.y - h * 0.32)
            ]

            var crystal = Path()
            crystal.move(to: vertices[0])
            for pt in vertices.dropFirst() {
                crystal.addLine(to: pt)
            }
            crystal.closeSubpath()

            context.fill(
                crystal,
                with: .linearGradient(
                    Gradient(colors: [tint.opacity(0.32), tint.opacity(0.08)]),
                    startPoint: CGPoint(x: center.x - w, y: center.y - h),
                    endPoint: CGPoint(x: center.x + w, y: center.y + h)
                )
            )
            context.stroke(crystal, with: .color(tint.opacity(0.85)), lineWidth: isBoss ? 2.5 : 1.6)

            // Facet lines
            var facets = Path()
            for v in vertices {
                facets.move(to: center)
                facets.addLine(to: v)
            }
            context.stroke(facets, with: .color(Color.white.opacity(0.22)), lineWidth: 0.9)

            // Progressive fracture cracks
            if fractureProgress > 0.05 {
                let crackCount = Int(ceil(fractureProgress * 6.0))
                var cracks = Path()
                let offsets: [(CGFloat, CGFloat)] = [
                    (-38, -28), (44, -18), (-26, 36), (34, 42), (8, -50), (-48, 8)
                ]
                for i in 0..<min(crackCount, offsets.count) {
                    let off = offsets[i]
                    cracks.move(to: center)
                    cracks.addLine(to: CGPoint(x: center.x + off.0 * 0.55, y: center.y + off.1 * 0.35))
                    cracks.addLine(to: CGPoint(x: center.x + off.0, y: center.y + off.1))
                }
                context.stroke(cracks, with: .color(.white.opacity(0.9)), lineWidth: 1.8)
            }
        }
    }
}
