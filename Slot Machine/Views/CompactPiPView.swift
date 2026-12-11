import AppKit
import SwiftUI

struct CompactPiPView: View {
    @Bindable var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            DynamicMeshBackdrop(
                theme: appState.profile.activeTheme,
                isFeverActive: appState.boosterManager.isFeverActive,
                isBossActive: false
            )

            VStack(spacing: 10) {
                HStack {
                    Label("MathChain PiP", systemImage: "pip.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        NSApp.activate(ignoringOtherApps: true)
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                    .help("Bring Main Window to Front")

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BALANCE")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.secondary)
                        Text("\(Int(appState.profile.credits).formatted()) HC")
                            .font(.system(size: 20, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(.yellow)
                        if appState.lastWinAmount > 0 {
                            Text("Last Win: +\(Int(appState.lastWinAmount)) HC")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.green)
                        }
                    }

                    Spacer()

                    if let autoState = appState.boosterManager.activeBoosters[.autoSpin] {
                        CircularCountdownRing(
                            title: "Auto-Spin",
                            remaining: autoState.remaining,
                            progress: autoState.progress,
                            tint: .cyan,
                            systemImage: "arrow.trianglehead.2.clockwise.rotate.90",
                            isPaused: appState.boosterManager.isPaused
                        )
                    } else if appState.boosterManager.isFeverActive {
                        CircularCountdownRing(
                            title: "Fever \(Int(appState.boosterManager.feverMultiplier))×",
                            remaining: appState.boosterManager.feverRemaining,
                            progress: appState.boosterManager.feverProgress,
                            tint: .orange,
                            systemImage: "flame.fill",
                            isPaused: appState.boosterManager.isPaused
                        )
                    } else {
                        Button {
                            appState.spin()
                        } label: {
                            Label("Spin", systemImage: "play.fill")
                                .font(.caption.weight(.bold))
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(appState.isSpinning)
                    }
                }
            }
            .padding(14)
            .glassPanel(cornerRadius: 16, material: .ultraThinMaterial)
            .padding(8)
        }
        .frame(width: 330, height: 178)
        .background(FloatingWindowAccessor())
    }
}

private struct FloatingWindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                window.level = .floating
                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                window.isMovableByWindowBackground = true
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window {
                window.level = .floating
            }
        }
    }
}
