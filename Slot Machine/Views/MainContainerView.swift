import SwiftUI

struct MainContainerView: View {
    @Bindable var appState: AppState
    @Environment(\.openWindow) private var openWindow
    @State private var showAudioPopover = false

    var body: some View {
        ZStack(alignment: .top) {
            BackdropStageLayer(appState: appState)

            VStack(spacing: 14) {
                topNavigationHeader

                Group {
                    switch appState.selectedTab {
                    case .slotLounge:
                        SlotLoungeView(appState: appState)
                    case .mathMiner:
                        MathMinerView(appState: appState)
                    case .techStore:
                        TechStoreView(appState: appState)
                    case .ledgerAnalytics:
                        LedgerAnalyticsView(appState: appState)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 18)

            if let toast = appState.activeToast {
                toastOverlay(toast)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(50)
                    .padding(.top, 68)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    showAudioPopover.toggle()
                } label: {
                    Label(
                        appState.audioManager.isMuted ? "Muted" : "Audio",
                        systemImage: appState.audioManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
                    )
                }
                .help("SFX & Ambient BGM Volume")
                .popover(isPresented: $showAudioPopover, arrowEdge: .bottom) {
                    AudioControlPopoverView(audio: appState.audioManager)
                }

                Button {
                    openWindow(id: "pip")
                    appState.audioManager.playButtonClick()
                } label: {
                    Label("PiP Widget", systemImage: "pip.enter")
                }
                .help("Open Compact Floating Picture-in-Picture Widget")
                .keyboardShortcut("p", modifiers: [.command])
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: appState.activeToast)
    }

    private var topNavigationHeader: some View {
        HStack(spacing: 14) {
            BrandLevelBadge(profile: appState.profile)

            Spacer()

            // Floating Glass Segmented Navigation
            HStack(spacing: 4) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = appState.selectedTab == tab
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            appState.selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.systemImage)
                                .font(.system(size: 12, weight: .semibold))
                            Text(tab.title)
                                .font(.subheadline.weight(isSelected ? .bold : .medium))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(appState.profile.activeTheme.accentColor.opacity(0.26))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .strokeBorder(appState.profile.activeTheme.accentColor.opacity(0.65), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .help("\(tab.title) (⌘\(tab.rawValue))")
                }
            }
            .padding(4)
            .glassPanel(cornerRadius: 15, material: .regularMaterial)

            Spacer()

            CreditBalanceHUD(appState: appState)
        }
    }

    private func toastOverlay(_ toast: ToastNotice) -> some View {
        HStack(spacing: 10) {
            Image(systemName: toast.systemImage)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(toast.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.subheadline.weight(.bold))
                Text(toast.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassPanel(cornerRadius: 14, material: .regularMaterial, borderColor: toast.tint.opacity(0.55))
    }
}

private struct AudioControlPopoverView: View {
    @Bindable var audio: AudioEngineManager

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Audio Mixer")
                    .font(.headline)
                Spacer()
                Toggle("Mute", isOn: $audio.isMuted)
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("SFX Volume", systemImage: "speaker.wave.2")
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Text("\(Int(audio.sfxVolume * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $audio.sfxVolume, in: 0...1)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("Ambient Lo-Fi Synth", systemImage: "music.note")
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Text("\(Int(audio.bgmVolume * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $audio.bgmVolume, in: 0...1)
            }
        }
        .padding(16)
        .frame(width: 260)
    }
}

private struct BackdropStageLayer: View {
    let appState: AppState

    var body: some View {
        DynamicMeshBackdrop(
            theme: appState.profile.activeTheme,
            isFeverActive: appState.boosterManager.isFeverActive,
            isBossActive: appState.selectedTab == .mathMiner && appState.isFirewallBossActive
        )
    }
}

private struct BrandLevelBadge: View {
    let profile: PlayerProfile

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(profile.activeTheme.accentColor.opacity(0.22))
                Image(systemName: "die.face.5.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(profile.activeTheme.accentColor)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 1) {
                Text("MathChain Slots")
                    .font(.headline.weight(.bold))
                HStack(spacing: 6) {
                    Text("Lv.\(profile.level)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    if profile.genesisCores > 0 {
                        Label("\(profile.genesisCores)", systemImage: "diamond.circle.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.yellow)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .glassPanel(cornerRadius: 14, material: .regularMaterial)
    }
}

private struct CreditBalanceHUD: View {
    let appState: AppState

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) {
                Image(systemName: "wand.and.stars")
                    .foregroundStyle(.cyan)
                Text("\(appState.profile.quantumHacks)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
            }
            .help("Quantum Hacks (instant block shatter in Math Miner)")

            HStack(spacing: 5) {
                Image(systemName: "ticket.fill")
                    .foregroundStyle(.mint)
                Text("\(appState.profile.freeSpinTickets)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
            }
            .help("Free Spin Tickets")

            Divider()
                .frame(height: 18)

            CreditBalanceBadge(appState: appState)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .glassPanel(cornerRadius: 14, material: .regularMaterial, borderColor: .yellow.opacity(0.32))
    }
}

struct CreditBalanceBadge: View {
    let appState: AppState

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "bitcoinsign.circle.fill")
                .foregroundStyle(.yellow)
                .font(.system(size: 16))
            VStack(alignment: .trailing, spacing: 0) {
                Text("\(Int(appState.profile.credits).formatted()) HC")
                    .font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
                Text("Stage \(appState.profile.gridStage) • RTP \(String(format: "%.1f%%", appState.effectiveRTPPercent))")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
