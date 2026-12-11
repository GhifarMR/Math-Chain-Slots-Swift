import Charts
import SwiftUI

struct LedgerAnalyticsView: View {
    @Bindable var appState: AppState
    @State private var ledgerFilter: StatusFilter = .all
    @State private var showHardForkConfirm = false
    @State private var selectedBlockPoint: Int? = nil

    enum StatusFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case verified = "Verified"
        case skipped = "Orphaned"
        case bossCleared = "Firewall Boss"

        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Top Row: Level/XP + Hard Fork Prestige + Theme Gallery
                HStack(alignment: .top, spacing: 18) {
                    levelAndHardForkCard
                        .frame(maxWidth: .infinity)

                    glassThemeGalleryCard
                        .frame(maxWidth: .infinity)
                }

                // Middle Row: Swift Charts Analytics
                HStack(spacing: 18) {
                    balanceHistoryChartCard
                    tierPerformanceChartCard
                }
                .frame(height: 255)

                // Bottom Row: Immutable Chain Ledger
                chainLedgerCard
            }
            .padding(.bottom, 12)
        }
        .confirmationDialog(
            "Initiate Hard Fork (Prestige)?",
            isPresented: $showHardForkConfirm,
            titleVisibility: .visible
        ) {
            Button("Forge +\(appState.profile.projectedGenesisCoresFromFork) Genesis Core(s)", role: .destructive) {
                appState.performHardFork()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Resets credits, level, grid stage, and permanent upgrades back to Stage 1 in exchange for Genesis Cores (+RTP%, +XP%, and exclusive glass themes).")
        }
    }

    // MARK: - Level, XP & Hard Fork Card
    private var levelAndHardForkCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Level \(appState.profile.level) Node Operator")
                        .font(.title3.weight(.bold))
                    Text("\(Int(appState.profile.xp)) / \(Int(appState.profile.xpRequiredForNextLevel)) XP to next level")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Label("\(appState.profile.genesisCores) Genesis Cores", systemImage: "diamond.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.yellow)
            }

            ProgressView(value: appState.profile.xpProgressFraction)
                .tint(appState.profile.activeTheme.accentColor)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Hard Fork (Prestige)")
                        .font(.subheadline.weight(.bold))
                    Text("Bonus: +\(String(format: "%.2f%%", appState.profile.genesisRTPBonus * 100)) Base RTP • \(Int(appState.profile.genesisXPMultiplier * 100))% XP Rate")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !appState.profile.canHardFork {
                        Text("Requires Stage 4 Widescreen Pro Chassis & Level 8+")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }

                Spacer()

                Button {
                    showHardForkConfirm = true
                } label: {
                    Label(
                        appState.profile.canHardFork
                            ? "Hard Fork (+\(appState.profile.projectedGenesisCoresFromFork) Core)"
                            : "Locked",
                        systemImage: "arrow.triangle.branch"
                    )
                    .font(.subheadline.weight(.bold))
                }
                .buttonStyle(.borderedProminent)
                .tint(.yellow)
                .disabled(!appState.profile.canHardFork)
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Glass Theme Gallery
    private var glassThemeGalleryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Exclusive Hard Fork Glass Themes", systemImage: "paintbrush.fill")
                .font(.headline.weight(.bold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GlassThemeID.allCases) { theme in
                    let unlocked = appState.profile.unlockedThemesRaw.contains(theme.rawValue)
                    let active = appState.profile.activeTheme == theme
                    Button {
                        appState.selectOrUnlockTheme(theme)
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(theme.accentColor)
                                .frame(width: 14, height: 14)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(theme.displayName)
                                    .font(.caption.weight(.bold))
                                    .lineLimit(1)
                                Text(active ? "Active" : (unlocked ? "Unlocked" : "\(theme.coreCost) Core(s)"))
                                    .font(.caption2)
                                    .foregroundStyle(active ? theme.accentColor : .secondary)
                            }
                            Spacer()
                        }
                        .padding(9)
                        .glassPanel(
                            cornerRadius: 12,
                            material: .regularMaterial,
                            borderColor: active ? theme.accentColor : Color.white.opacity(0.18),
                            borderWidth: active ? 1.5 : 1.0
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Swift Charts: Balance History
    private var balanceHistoryChartCard: some View {
        let chronological = Array(appState.ledgerRecords.reversed().suffix(60))

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Credit Balance History", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline.weight(.bold))
                Spacer()
                if let sel = selectedBlockPoint,
                   let match = chronological.first(where: { $0.blockIndex == sel }) {
                    Text("Block #\(sel): \(Int(match.balanceSnapshot)) HC")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.yellow)
                }
            }

            if chronological.isEmpty {
                ContentUnavailableView(
                    "No Blocks Mined Yet",
                    systemImage: "chart.xyaxis.line",
                    description: Text("Solve or skip blocks in Math Miner to plot your credit trajectory.")
                )
            } else {
                Chart(chronological, id: \.id) { entry in
                    AreaMark(
                        x: .value("Block", entry.blockIndex),
                        y: .value("Credits", entry.balanceSnapshot)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [appState.profile.activeTheme.accentColor.opacity(0.36), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Block", entry.blockIndex),
                        y: .value("Credits", entry.balanceSnapshot)
                    )
                    .foregroundStyle(appState.profile.activeTheme.accentColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.2))

                    if selectedBlockPoint == entry.blockIndex {
                        PointMark(
                            x: .value("Block", entry.blockIndex),
                            y: .value("Credits", entry.balanceSnapshot)
                        )
                        .foregroundStyle(.yellow)
                    }
                }
                .chartXSelection(value: $selectedBlockPoint)
                .chartXAxisLabel("Block #")
                .chartYAxisLabel("Hash Credits")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Swift Charts: Solve Speed & Accuracy by Math Tier
    private var tierPerformanceChartCard: some View {
        struct TierStat: Identifiable {
            let tier: MathTier
            let avgSeconds: Double
            let accuracyPct: Double
            var id: Int { tier.rawValue }
        }

        let stats: [TierStat] = MathTier.allCases.map { tier in
            let matching = appState.ledgerRecords.filter { $0.blockTier == tier.rawValue }
            let verified = matching.filter { $0.status != .skipped }
            let avg = verified.isEmpty ? 0 : verified.reduce(0.0) { $0 + $1.solveDuration } / Double(verified.count)
            let acc = matching.isEmpty ? 0 : (Double(verified.count) / Double(matching.count)) * 100.0
            return TierStat(tier: tier, avgSeconds: avg, accuracyPct: acc)
        }

        return VStack(alignment: .leading, spacing: 8) {
            Label("Solve Speed & Accuracy by Tier", systemImage: "speedometer")
                .font(.headline.weight(.bold))

            if appState.ledgerRecords.isEmpty {
                ContentUnavailableView(
                    "No Analytics Available",
                    systemImage: "cpu",
                    description: Text("Solve blocks across Tiers 1–5 to inspect speed and completion rate.")
                )
            } else {
                Chart(stats) { item in
                    BarMark(
                        x: .value("Tier", item.tier.shortName),
                        y: .value("Avg Time (s)", item.avgSeconds)
                    )
                    .foregroundStyle(item.tier.tintColor.gradient)
                    .annotation(position: .top) {
                        if item.accuracyPct > 0 {
                            Text("\(Int(item.accuracyPct))%")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .chartYAxisLabel("Avg Seconds (with % Verified)")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Chain Ledger Explorer
    private var chainLedgerCard: some View {
        let filtered = appState.ledgerRecords.filter { record in
            switch ledgerFilter {
            case .all: return true
            case .verified: return record.status == .verified
            case .skipped: return record.status == .skipped
            case .bossCleared: return record.status == .bossCleared
            }
        }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Chain Ledger (Immutable Block Explorer)", systemImage: "list.bullet.rectangle.portrait.fill")
                    .font(.headline.weight(.bold))

                Spacer()

                Picker("Filter", selection: $ledgerFilter) {
                    ForEach(StatusFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 340)
            }

            if filtered.isEmpty {
                Text("No ledger records matching filter.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 6) {
                    ForEach(filtered.prefix(40), id: \.id) { entry in
                        HStack(spacing: 12) {
                            Text("#\(entry.blockIndex)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .leading)

                            statusBadge(entry.status)
                                .frame(width: 96, alignment: .leading)

                            Text("T\(entry.blockTier)")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(entry.tier.tintColor.opacity(0.22), in: Capsule())
                                .foregroundStyle(entry.tier.tintColor)

                            Text(entry.problemExpression)
                                .font(.caption.monospaced())
                                .lineLimit(1)

                            Spacer()

                            Text("Ans: \(entry.expectedAnswer)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)

                            Text(String(format: "%.1fs", entry.solveDuration))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .trailing)

                            Text(entry.creditsDelta > 0 ? "+\(Int(entry.creditsDelta)) HC" : "0 HC")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(entry.creditsDelta > 0 ? .yellow : .secondary)
                                .frame(width: 72, alignment: .trailing)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .glassPanel(cornerRadius: 10, material: .regularMaterial)
                    }
                }
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    private func statusBadge(_ status: BlockStatus) -> some View {
        let color: Color = switch status {
        case .verified: .green
        case .skipped: .orange
        case .bossCleared: .red
        }
        return Text(status.displayLabel)
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.22), in: Capsule())
            .foregroundStyle(color)
    }
}
