import SwiftUI

struct SlotLoungeView: View {
    @Bindable var appState: AppState
    @Namespace private var gridNamespace

    var body: some View {
        VStack(spacing: 14) {
            // Top HUD: Machine Stage badge, isolated Heat Meter & Active Buffs Rings
            topTelemetryBar

            // Main Slot Chassis
            ZStack {
                slotChassisGrid
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if appState.activeGambleHash != nil {
                    GambleHashOverlayView(appState: appState)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }

            // Bottom Deck: Chip Hardware Slots + Bet & Spin Controls
            HStack(spacing: 14) {
                chipDeckBar
                controlsPanel
            }
            .frame(height: 112)
        }
        .sheet(isPresented: $appState.showPaytableSheet) {
            PaytableInfoSheet(appState: appState)
        }
    }

    // MARK: - Top Telemetry (Stage, Isolated Heat Meter, Isolated Active Buffs HUD)
    private var topTelemetryBar: some View {
        let spec = MachineStageSpec.spec(for: appState.profile.gridStage)
        return HStack(spacing: 12) {
            // Machine Stage Card (cached inner card, no nested blur)
            HStack(spacing: 10) {
                Image(systemName: "square.grid.3x3.topleft.filled")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(appState.profile.activeTheme.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Stage \(spec.stage): \(spec.name)")
                        .font(.subheadline.weight(.bold))
                    Text("\(spec.columns)×\(spec.rows) • \(spec.paylineSummary)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .innerGlassCard(cornerRadius: 14)

            // Isolated Heat Meter -> Overdrive Fever countdown
            FeverHeatMeterView(
                boosterManager: appState.boosterManager,
                profile: appState.profile
            )

            // Isolated Active Buffs HUD (0.1s timers stay localized here)
            ActiveBuffsHUDView(
                boosterManager: appState.boosterManager,
                profile: appState.profile,
                hasCalculusChip: appState.hasEquippedChip(.calculusChip).active
            )

            Spacer(minLength: 0)

            // Encrypted Tile Indicator & Key Button
            if appState.profile.encryptedTileCount > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.cyan)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(appState.profile.encryptedTileCount) Encrypted Tile(s)")
                            .font(.caption.weight(.bold))
                        Text("\(appState.profile.blocksTowardNextDecrypt)/\(appState.profile.blocksRequiredPerDecrypt) blocks to decrypt")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if appState.profile.decryptionKeys > 0 {
                        Button("Use Key (\(appState.profile.decryptionKeys))") {
                            appState.decryptTileWithKey()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .innerGlassCard(cornerRadius: 12, borderColor: .cyan.opacity(0.45))
            }

            // Info Paytable Button
            Button {
                appState.showPaytableSheet = true
            } label: {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 18))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)
            .innerGlassCard(cornerRadius: 11)
            .help("Paytable, RTP & Stage Mechanics")
        }
    }

    // MARK: - Slot Machine Chassis Grid
    private var slotChassisGrid: some View {
        let spec = MachineStageSpec.spec(for: appState.profile.gridStage)
        let cols = spec.columns
        let rows = spec.rows

        return VStack(spacing: 12) {
            // Win Banner / Cascade Indicator
            HStack {
                if let cascade = appState.activeCascadeBadge {
                    Label(cascade, systemImage: "arrow.down.circle.fill")
                        .font(.caption.weight(.black))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.cyan.opacity(0.24), in: Capsule())
                        .foregroundStyle(.cyan)
                }

                Spacer()

                if let banner = appState.lastWinBanner {
                    Text(banner)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 5)
                        .background(Color.yellow.opacity(0.22), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.yellow.opacity(0.65), lineWidth: 1))
                        .foregroundStyle(.yellow)
                        .transition(.scale.combined(with: .opacity))
                } else if appState.isSpinning {
                    Text(appState.nearMissReelIndex != nil ? "NEAR MISS — INCOMING..." : "VERIFYING REELS...")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(appState.nearMissReelIndex != nil ? .orange : .secondary)
                } else {
                    Text(spec.mechanicSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .frame(height: 28)

            // 120Hz ProMotion Reel Engine + Single-Pass GPU Canvas Particles
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 120.0, paused: !appState.isSpinning)) { timeline in
                    let now = timeline.date
                    HStack(spacing: cols == 5 ? 12 : 16) {
                        ForEach(0..<cols, id: \.self) { col in
                            reelColumnView(col: col, rows: rows, cols: cols, now: now)
                        }
                    }
                }

                SlotEffectsCanvas(
                    cols: cols,
                    rows: rows,
                    winningPositions: appState.isSpinning ? [] : appState.winningPositions,
                    winBurstDate: appState.lastWinBurstDate,
                    isBigWin: appState.lastWinBurstIsBig,
                    isFeverActive: appState.boosterManager.isFeverActive
                )
                .allowsHitTesting(false)
            }
            .padding(18)
            .innerGlassCard(
                cornerRadius: 24,
                fillColor: Color(red: 0.06, green: 0.10, blue: 0.18).opacity(0.55),
                borderColor: appState.boosterManager.isFeverActive ? .orange.opacity(0.65) : .white.opacity(0.24),
                borderWidth: 1.2
            )
            .animation(.interpolatingSpring(stiffness: 180, damping: 20), value: appState.profile.gridStage)
        }
        .padding(18)
        .glassPanel(cornerRadius: 26, material: .regularMaterial)
    }

    private func reelColumnView(col: Int, rows: Int, cols: Int, now: Date) -> some View {
        let stopDate = col < appState.reelStopDates.count ? appState.reelStopDates[col] : now
        let isColumnSpinning = appState.isSpinning && now < stopDate
        let isNearMissSpotlight = isColumnSpinning && appState.nearMissReelIndex == col
        let timeDelta = now.timeIntervalSince(appState.spinStartTime)

        return VStack(spacing: cols == 5 ? 10 : 12) {
            ForEach(0..<rows, id: \.self) { row in
                let isDecrypted = appState.profile.isTileDecrypted(col: col, row: row)
                let pos = GridPosition(col: col, row: row)
                let isWinner = !appState.isSpinning && appState.winningPositions.contains(pos)
                let isCenterOverclock = appState.profile.gridStage >= 3 && col == 1 && row == 1
                let isJumboTile = isPartOfJumbo(pos: pos)

                let symbolToShow: SlotSymbol = {
                    if isColumnSpinning {
                        let speed = isNearMissSpotlight ? 22.0 : 16.0
                        let cycleIdx = Int((timeDelta * speed) + Double(col * 3 + row)) % SlotSymbol.allCases.count
                        return SlotSymbol.allCases[abs(cycleIdx)]
                    }
                    if col < appState.displayedGrid.count && row < appState.displayedGrid[col].count {
                        return appState.displayedGrid[col][row]
                    }
                    return .cherry
                }()

                let reelOffsetY: CGFloat = isColumnSpinning
                    ? CGFloat(sin(timeDelta * 36.0 + Double(col)) * 7.0)
                    : 0.0

                ZStack {
                    // Solid semi-transparent cell surface (avoids 15 nested WindowServer blurs)
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            isWinner
                                ? Color.yellow.opacity(0.20)
                                : (isCenterOverclock
                                    ? Color.cyan.opacity(0.10)
                                    : Color(red: 0.09, green: 0.14, blue: 0.24).opacity(0.72))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(
                                    isWinner
                                        ? Color.yellow
                                        : (isNearMissSpotlight
                                            ? Color.orange
                                            : (isJumboTile ? Color.purple : (isCenterOverclock ? Color.cyan.opacity(0.65) : Color.white.opacity(0.20)))),
                                    lineWidth: isWinner || isNearMissSpotlight ? 2.2 : 1.0
                                )
                        )

                    if isDecrypted {
                        SymbolTileBadge(symbol: symbolToShow, compact: cols == 5)
                            .offset(y: reelOffsetY)
                            .scaleEffect(isWinner ? 1.08 : 1.0)
                            .animation(.interpolatingSpring(stiffness: 260, damping: 16), value: isWinner)
                    } else {
                        VStack(spacing: 4) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.cyan)
                            Text("ENCRYPTED")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(
                            Color(red: 0.08, green: 0.13, blue: 0.22).opacity(0.88),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }

                    if isCenterOverclock && isDecrypted {
                        Text("2× CORE")
                            .font(.system(size: 8, weight: .black))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.cyan.opacity(0.30), in: Capsule())
                            .foregroundStyle(.cyan)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .padding(6)
                    }

                    if isJumboTile && isDecrypted && !appState.isSpinning {
                        Text("2×2")
                            .font(.system(size: 8, weight: .black))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.32), in: Capsule())
                            .foregroundStyle(.purple)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .padding(6)
                    }
                }
                .matchedGeometryEffect(id: "slot-cell-\(col)-\(row)", in: gridNamespace)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .frame(minHeight: rows == 1 ? 150 : 88)
            }
        }
        .padding(4)
        .background {
            if isNearMissSpotlight {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.orange.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.orange.opacity(0.55), lineWidth: 1.5)
                    )
            }
        }
    }

    private func isPartOfJumbo(pos: GridPosition) -> Bool {
        guard let origin = appState.activeJumboOrigin else { return false }
        return (pos.col == origin.col || pos.col == origin.col + 1)
            && (pos.row == origin.row || pos.row == origin.row + 1)
    }

    // MARK: - Bottom Chip Deck Bar & Controls
    private var chipDeckBar: some View {
        let capacity = appState.profile.chipDeckCapacity
        let equipped = appState.equippedChips

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Chip Deck (\(equipped.count)/\(capacity))", systemImage: "memorychip")
                    .font(.caption.weight(.bold))
                Spacer()
                Button("Manage") {
                    appState.selectedTab = .techStore
                }
                .buttonStyle(.plain)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(appState.profile.activeTheme.accentColor)
            }

            HStack(spacing: 8) {
                ForEach(0..<capacity, id: \.self) { slotIdx in
                    let chip = equipped.first { $0.equippedSlotIndex == slotIdx }
                    ZStack {
                        GlassCardBackground(
                            cornerRadius: 12,
                            fillColor: Color.white.opacity(0.05),
                            borderColor: chip?.isPrismatic == true ? Color.purple.opacity(0.8) : Color.white.opacity(0.18),
                            borderWidth: chip?.isPrismatic == true ? 1.5 : 1.0
                        )

                        if let chip {
                            VStack(spacing: 3) {
                                Image(systemName: chip.kind.systemImage)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(chip.kind.tintColor)
                                Text(chip.kind.title.replacingOccurrences(of: " Chip", with: ""))
                                    .font(.system(size: 9, weight: .semibold))
                                    .lineLimit(1)
                                if chip.isPrismatic {
                                    Text("PRISMATIC")
                                        .font(.system(size: 7, weight: .black))
                                        .foregroundStyle(.purple)
                                }
                            }
                            .padding(4)
                            .help(chip.kind.effectDescription(prismatic: chip.isPrismatic))
                        } else {
                            Text("EMPTY")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: 420)
        .glassPanel(cornerRadius: 18, material: .regularMaterial)
    }

    private var controlsPanel: some View {
        HStack(spacing: 16) {
            // Wager Controls
            VStack(alignment: .leading, spacing: 6) {
                Text("WAGER (Max \(Int(appState.maxBetLimit)))")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Button {
                        appState.adjustBet(delta: -1)
                    } label: {
                        Image(systemName: "minus")
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.bordered)
                    .disabled(appState.isSpinning)

                    Text("\(Int(appState.currentBet)) HC")
                        .font(.system(size: 17, weight: .heavy, design: .rounded).monospacedDigit())
                        .frame(minWidth: 74)

                    Button {
                        appState.adjustBet(delta: 1)
                    } label: {
                        Image(systemName: "plus")
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.bordered)
                    .disabled(appState.isSpinning)

                    Button("Max Bet") {
                        appState.setMaxBet()
                    }
                    .buttonStyle(.bordered)
                    .disabled(appState.isSpinning)
                }
            }

            Divider()

            // Synergy Consumable Toggles
            VStack(alignment: .leading, spacing: 6) {
                Toggle(isOn: $appState.useFreeSpinTicket) {
                    Label("Free Spin (\(appState.profile.freeSpinTickets))", systemImage: "ticket.fill")
                        .font(.caption.weight(.semibold))
                }
                .toggleStyle(.checkbox)
                .disabled(appState.profile.freeSpinTickets == 0 || appState.isSpinning)

                Toggle(isOn: $appState.useMultiplierOrb) {
                    Label("2× Orb (\(appState.profile.multiplierOrbs))", systemImage: "circle.hexagongrid.fill")
                        .font(.caption.weight(.semibold))
                }
                .toggleStyle(.checkbox)
                .disabled(appState.profile.multiplierOrbs == 0 || appState.isSpinning)
            }

            Spacer()

            // Primary SPIN Button (Spacebar)
            Button {
                appState.spin()
            } label: {
                VStack(spacing: 2) {
                    Text(appState.isSpinning ? "SPINNING" : "SPIN")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                    Text("Spacebar")
                        .font(.system(size: 10, weight: .semibold))
                        .opacity(0.8)
                }
                .frame(width: 158, height: 68)
                .background(
                    LinearGradient(
                        colors: appState.boosterManager.isFeverActive
                            ? [.orange, .red]
                            : [appState.profile.activeTheme.accentColor, .indigo],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                )
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.space, modifiers: [])
            .disabled(appState.isSpinning || appState.activeGambleHash != nil)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .glassPanel(cornerRadius: 18, material: .regularMaterial)
    }
}

// MARK: - Isolated Dynamic Timer & Particle Subviews

private struct FeverHeatMeterView: View {
    let boosterManager: BoosterTimerManager
    let profile: PlayerProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label(
                    boosterManager.isFeverActive
                        ? "OVERDRIVE FEVER \(Int(boosterManager.feverMultiplier))×"
                        : "Heat Meter",
                    systemImage: "flame.fill"
                )
                .font(.caption.weight(.bold))
                .foregroundStyle(boosterManager.isFeverActive ? .orange : .primary)

                Spacer()

                Text(
                    boosterManager.isFeverActive
                        ? "\(Int(ceil(boosterManager.feverRemaining)))s"
                        : "\(Int(profile.heatMeter * 100))%"
                )
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(.secondary)
            }

            GeometryReader { geo in
                let fill = boosterManager.isFeverActive
                    ? boosterManager.feverProgress
                    : profile.heatMeter
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: boosterManager.isFeverActive
                                    ? [.yellow, .orange, .red]
                                    : [.cyan, .orange],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * fill))
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: fill)
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(width: 240)
        .innerGlassCard(
            cornerRadius: 14,
            borderColor: boosterManager.isFeverActive ? .orange.opacity(0.7) : .white.opacity(0.20)
        )
    }
}

private struct ActiveBuffsHUDView: View {
    let boosterManager: BoosterTimerManager
    let profile: PlayerProfile
    let hasCalculusChip: Bool

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if boosterManager.isFeverActive {
                    CircularCountdownRing(
                        title: "Fever \(Int(boosterManager.feverMultiplier))×",
                        remaining: boosterManager.feverRemaining,
                        progress: boosterManager.feverProgress,
                        tint: .orange,
                        systemImage: "flame.fill",
                        isPaused: boosterManager.isPaused
                    )
                }

                ForEach(boosterManager.sortedActiveBoosters) { booster in
                    CircularCountdownRing(
                        title: booster.title,
                        remaining: booster.remaining,
                        progress: booster.progress,
                        tint: colorForBoosterCategory(booster.category),
                        systemImage: iconForBoosterCategory(booster.category),
                        isPaused: boosterManager.isPaused
                    )
                }

                if profile.calculusBuffSpinsRemaining > 0 && hasCalculusChip {
                    HStack(spacing: 5) {
                        Image(systemName: "function")
                            .foregroundStyle(.orange)
                        Text("Wild+ (\(profile.calculusBuffSpinsRemaining))")
                            .font(.caption2.weight(.bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .innerGlassCard(cornerRadius: 12, borderColor: .orange.opacity(0.5))
                }
            }
        }
    }

    private func colorForBoosterCategory(_ category: BoosterType.Category) -> Color {
        switch category {
        case .autoSpin: return .cyan
        case .overclock2x: return .yellow
        case .surge3x: return .orange
        case .luckyAlgorithm: return .purple
        }
    }

    private func iconForBoosterCategory(_ category: BoosterType.Category) -> String {
        switch category {
        case .autoSpin: return "arrow.trianglehead.2.clockwise.rotate.90"
        case .overclock2x: return "bolt.fill"
        case .surge3x: return "flame.fill"
        case .luckyAlgorithm: return "sparkles"
        }
    }
}

private struct GambleHashOverlayView: View {
    @Bindable var appState: AppState
    @State private var gambleInput: String = ""
    @FocusState private var isGambleInputFocused: Bool

    var body: some View {
        if let gamble = appState.activeGambleHash {
            VStack(spacing: 14) {
                HStack {
                    Label("GAMBLE HASH — DOUBLE OR NOTHING", systemImage: "bolt.shield.fill")
                        .font(.headline.weight(.black))
                        .foregroundStyle(.yellow)
                    Spacer()
                    Text(String(format: "%.1fs", gamble.secondsRemaining))
                        .font(.title3.weight(.black).monospacedDigit())
                        .foregroundStyle(gamble.secondsRemaining < 2.5 ? .red : .orange)
                }

                Text("Win at stake: \(Int(gamble.originalWin)) HC → Double to \(Int(gamble.originalWin * 2)) HC (or forfeit 50%)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(gamble.problem.prompt)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 18)
                    .innerGlassCard(cornerRadius: 14)

                HStack(spacing: 12) {
                    TextField("Integer Answer", text: $gambleInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3.monospacedDigit())
                        .frame(width: 170)
                        .focused($isGambleInputFocused)
                        .onSubmit {
                            appState.submitGambleHashAnswer(gambleInput)
                        }

                    Button("Verify 2×") {
                        appState.submitGambleHashAnswer(gambleInput)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Keep Win") {
                        appState.declineGambleHash()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(24)
            .frame(maxWidth: 500)
            .glassPanel(cornerRadius: 22, material: .thickMaterial, borderColor: .yellow.opacity(0.75), borderWidth: 1.5)
            .onAppear {
                gambleInput = ""
                isGambleInputFocused = true
            }
        }
    }
}

/// Single-pass GPU Canvas renderer for slot win coin bursts, payline connector beams, and Fever embers.
private struct SlotEffectsCanvas: View {
    let cols: Int
    let rows: Int
    let winningPositions: Set<GridPosition>
    let winBurstDate: Date?
    let isBigWin: Bool
    let isFeverActive: Bool

    var body: some View {
        let hasActiveBurst: Bool = {
            guard let winBurstDate else { return false }
            return Date().timeIntervalSince(winBurstDate) < 1.6
        }()
        let shouldAnimate = isFeverActive || hasActiveBurst || !winningPositions.isEmpty

        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !shouldAnimate)) { timeline in
            let now = timeline.date
            Canvas { context, size in
                let colWidth = size.width / CGFloat(max(1, cols))
                let rowHeight = size.height / CGFloat(max(1, rows))

                // 1. Payline glow connector & halo around winning cells
                if !winningPositions.isEmpty {
                    let pulse = 0.55 + 0.45 * sin(now.timeIntervalSinceReferenceDate * 7.0)
                    for pos in winningPositions {
                        let center = CGPoint(
                            x: (CGFloat(pos.col) + 0.5) * colWidth,
                            y: (CGFloat(pos.row) + 0.5) * rowHeight
                        )
                        let glowRect = CGRect(
                            x: center.x - colWidth * 0.36,
                            y: center.y - rowHeight * 0.36,
                            width: colWidth * 0.72,
                            height: rowHeight * 0.72
                        )
                        let path = Path(roundedRect: glowRect, cornerRadius: 14)
                        context.stroke(
                            path,
                            with: .color(Color.yellow.opacity(0.35 + 0.40 * pulse)),
                            lineWidth: 2.0
                        )
                    }
                }

                // 2. Coin / Spark burst on win
                if let winBurstDate {
                    let elapsed = now.timeIntervalSince(winBurstDate)
                    if elapsed >= 0 && elapsed < 1.5 {
                        let progress = elapsed / 1.5
                        let alpha = max(0, 1.0 - progress)
                        let particleCount = isBigWin ? 32 : 16
                        let origin = CGPoint(x: size.width * 0.5, y: size.height * 0.48)

                        for i in 0..<particleCount {
                            let angle = (Double(i) / Double(particleCount)) * (.pi * 2.0) + Double(i % 3) * 0.2
                            let speed = 90.0 + Double((i * 37) % 140)
                            let dist = speed * progress
                            let px = origin.x + cos(angle) * dist
                            let py = origin.y + sin(angle) * dist + (progress * progress * 60.0)
                            let radius = (isBigWin ? 5.0 : 3.5) * (1.0 - progress * 0.5)
                            let rect = CGRect(x: px - radius, y: py - radius, width: radius * 2, height: radius * 2)
                            let color: Color = (i % 2 == 0) ? .yellow : .cyan
                            context.fill(Path(ellipseIn: rect), with: .color(color.opacity(alpha * 0.9)))
                        }
                    }
                }

                // 3. Ambient Fever embers
                if isFeverActive {
                    let t = now.timeIntervalSinceReferenceDate
                    for i in 0..<14 {
                        let seed = Double(i) * 1.73
                        let normY = 1.0 - ((t * 0.28 + seed).truncatingRemainder(dividingBy: 1.0))
                        let normX = (0.08 + 0.84 * ((seed * 0.618).truncatingRemainder(dividingBy: 1.0)))
                            + sin(t * 2.2 + seed) * 0.03
                        let pt = CGPoint(x: normX * size.width, y: normY * size.height)
                        let r = 2.5 + (Double(i % 3))
                        let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                        context.fill(Path(ellipseIn: rect), with: .color(Color.orange.opacity(0.45 * sin(normY * .pi))))
                    }
                }
            }
        }
    }
}

struct PaytableInfoSheet: View {
    let appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Paytable & Odds")
                        .font(.title2.weight(.bold))
                    Text("Cryptographically fair SystemRandomNumberGenerator • Current RTP: \(String(format: "%.2f%%", appState.effectiveRTPPercent))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Grid Evolution Stages")
                            .font(.headline)
                        ForEach(1...4, id: \.self) { stage in
                            let spec = MachineStageSpec.spec(for: stage)
                            HStack {
                                Text("Stage \(stage): \(spec.name) (\(spec.columns)×\(spec.rows))")
                                    .font(.subheadline.weight(stage == appState.profile.gridStage ? .bold : .regular))
                                Spacer()
                                Text(spec.mechanicSummary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(8)
                            .background(
                                stage == appState.profile.gridStage ? Color.cyan.opacity(0.15) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8)
                            )
                        }
                    }

                    Divider()

                    Text("Symbol Payouts (3-of-a-kind base multiplier; 4× = 2.5×, 5× = 6.0×)")
                        .font(.headline)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 185), spacing: 10)], spacing: 10) {
                        ForEach(SlotSymbol.allCases) { sym in
                            HStack(spacing: 10) {
                                SymbolTileBadge(symbol: sym, compact: true)
                                    .frame(width: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(sym.displayName)
                                        .font(.subheadline.weight(.bold))
                                    Text("\(sym.rarity.rawValue) • \(String(format: "%.1f×", sym.threeOfAKindMultiplier))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(8)
                            .innerGlassCard(cornerRadius: 10)
                        }
                    }
                }
            }
        }
        .padding(22)
        .frame(width: 660, height: 520)
    }
}
