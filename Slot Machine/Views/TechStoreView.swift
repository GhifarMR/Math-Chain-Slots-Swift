import SwiftUI

struct TechStoreView: View {
    @Bindable var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Top Row: Timed Boosters & Permanent Hardware Upgrades
                HStack(alignment: .top, spacing: 18) {
                    timedBoostersSection
                        .frame(maxWidth: .infinity)

                    permanentUpgradesSection
                        .frame(maxWidth: .infinity)
                }

                // Bottom Row: Chip Fusion Lab & Chip Armory
                chipFusionAndArmorySection
            }
            .padding(.bottom, 12)
        }
    }

    // MARK: - Timed Boosters
    private var timedBoostersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Timed Boosters (Minute-Based)", systemImage: "timer")
                    .font(.headline.weight(.bold))
                Spacer()
                Text("Auto-pauses outside Slot Lounge")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 10) {
                ForEach(BoosterType.allCases) { booster in
                    let canAfford = appState.profile.credits >= booster.cost
                    let activeRemaining = appState.boosterManager.activeBoosters[booster.category]?.remaining ?? 0

                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(booster.tintColor.opacity(0.20))
                            Image(systemName: booster.systemImage)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(booster.tintColor)
                        }
                        .frame(width: 38, height: 38)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(booster.title)
                                    .font(.subheadline.weight(.bold))
                                if activeRemaining > 0 {
                                    Text("ACTIVE \(Int(ceil(activeRemaining)))s")
                                        .font(.system(size: 9, weight: .black))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(booster.tintColor.opacity(0.24), in: Capsule())
                                        .foregroundStyle(booster.tintColor)
                                }
                            }
                            Text(booster.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            appState.buyBooster(booster)
                        } label: {
                            Text("\(Int(booster.cost)) HC")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .frame(minWidth: 74)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(booster.tintColor)
                        .disabled(!canAfford)
                    }
                    .padding(10)
                    .glassPanel(cornerRadius: 13, material: .regularMaterial)
                }
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Permanent Upgrades
    private var permanentUpgradesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Permanent Hardware Upgrades", systemImage: "wrench.and.screwdriver.fill")
                .font(.headline.weight(.bold))

            VStack(spacing: 12) {
                ForEach(UpgradeType.allCases) { upgrade in
                    let currentLevel = appState.upgrades[upgrade] ?? 0
                    let isMaxed = currentLevel >= upgrade.maxLevel
                    let cost = upgrade.cost(forCurrentLevel: currentLevel).rounded()
                    let canAfford = appState.profile.credits >= cost && !isMaxed

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(appState.profile.activeTheme.accentColor.opacity(0.22))
                                Image(systemName: upgrade.systemImage)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(appState.profile.activeTheme.accentColor)
                            }
                            .frame(width: 38, height: 38)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(upgrade.title)
                                        .font(.subheadline.weight(.bold))
                                    Spacer()
                                    Text("Lv. \(currentLevel) / \(upgrade.maxLevel)")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                Text(upgrade.description(forCurrentLevel: currentLevel))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        HStack {
                            ProgressView(value: Double(currentLevel), total: Double(upgrade.maxLevel))
                                .tint(appState.profile.activeTheme.accentColor)

                            Spacer(minLength: 12)

                            Button {
                                appState.buyUpgrade(upgrade)
                            } label: {
                                Text(isMaxed ? "MAXED" : "\(Int(cost)) HC")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .frame(minWidth: 82)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!canAfford)
                        }
                    }
                    .padding(12)
                    .glassPanel(cornerRadius: 14, material: .regularMaterial)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }

    // MARK: - Chip Fusion Lab & Armory
    private var chipFusionAndArmorySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Chip Fusion Lab & Deck Armory", systemImage: "cpu.fill")
                        .font(.headline.weight(.bold))
                    Text("Equipped: \(appState.equippedChips.count)/\(appState.profile.chipDeckCapacity) slots • Fuse 3 identical Modifier Chips into a Prismatic variant (2× effect)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    appState.buyMysteryChip()
                } label: {
                    Label("Fabricate Random Chip (220 HC)", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.bold))
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(appState.profile.credits < 220)
            }

            // Fusion Recipes Strip
            HStack(spacing: 10) {
                ForEach(ChipKind.allCases) { kind in
                    let count = appState.fusableCount(for: kind)
                    let ready = count >= 3
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: kind.systemImage)
                                .foregroundStyle(kind.tintColor)
                            Text(kind.title.replacingOccurrences(of: " Chip", with: ""))
                                .font(.caption.weight(.bold))
                                .lineLimit(1)
                            Spacer()
                            Text("\(count)/3")
                                .font(.caption2.weight(.black).monospacedDigit())
                                .foregroundStyle(ready ? .purple : .secondary)
                        }

                        Button {
                            appState.fuseThreeChips(ofKind: kind)
                        } label: {
                            Text(ready ? "Fuse Prismatic ✨" : "Need \(max(0, 3 - count)) more")
                                .font(.caption2.weight(.bold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ready ? .purple : .gray)
                        .controlSize(.small)
                        .disabled(!ready)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .glassPanel(
                        cornerRadius: 13,
                        material: .regularMaterial,
                        borderColor: ready ? .purple.opacity(0.7) : .white.opacity(0.18)
                    )
                }
            }

            // Owned Chips Grid
            if appState.chips.isEmpty {
                Text("No Modifier Chips owned yet. Fabricate one above or defeat a Firewall Boss!")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 12)], spacing: 12) {
                    ForEach(appState.chips, id: \.id) { chip in
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(chip.kind.tintColor.opacity(chip.isPrismatic ? 0.34 : 0.18))
                                Image(systemName: chip.kind.systemImage)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(chip.isPrismatic ? .purple : chip.kind.tintColor)
                            }
                            .frame(width: 40, height: 40)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(chip.kind.title)
                                        .font(.subheadline.weight(.bold))
                                    if chip.isPrismatic {
                                        Text("PRISMATIC")
                                            .font(.system(size: 8, weight: .black))
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(Color.purple.opacity(0.28), in: Capsule())
                                            .foregroundStyle(.purple)
                                    }
                                }
                                Text(chip.kind.effectDescription(prismatic: chip.isPrismatic))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Spacer()

                            Button(chip.isEquipped ? "Unequip" : "Equip") {
                                appState.toggleEquipChip(chip)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .tint(chip.isEquipped ? .orange : chip.kind.tintColor)
                        }
                        .padding(10)
                        .glassPanel(
                            cornerRadius: 14,
                            material: .regularMaterial,
                            borderColor: chip.isEquipped
                                ? Color.green.opacity(0.65)
                                : (chip.isPrismatic ? Color.purple.opacity(0.65) : Color.white.opacity(0.2))
                        )
                    }
                }
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, material: .ultraThinMaterial)
    }
}
