# 🎰 MathChain Slots — Game Design Document & SwiftUI Technical Blueprint

**Platform:** macOS (Native Apple Silicon & Intel)  
**Tech Stack:** Swift 6, SwiftUI, SwiftData, AVAudioEngine, Swift Charts  
**Visual Style:** Clean Apple Glassmorphism (macOS Sonoma/Sequoia Aesthetic)  
**Core Genre:** Incremental Slot Machine × Procedural Math Mining (Proof-of-Work)

---
# Introduction
https://github.com/user-attachments/assets/e53e6aff-0824-4f68-a663-871beda6e431

---
# Screenshot

<table>
  <tr>
    <td><img src="https://github.com/user-attachments/assets/6dc2de1a-237e-4685-9e93-a6896976f9c4" width="100%" alt="Screenshot 1"></td>
    <td><img src="https://github.com/user-attachments/assets/391d184b-e106-42c7-b6bd-3876f8777ac4" width="100%" alt="Screenshot 2"></td>
  </tr>
  <tr>
    <td><img src="https://github.com/user-attachments/assets/d745d74c-635e-4579-8261-cc730a6485f4" width="100%" alt="Screenshot 3"></td>
    <td><img src="https://github.com/user-attachments/assets/5a98edc4-f184-49b5-9de2-5594ef74b0ab" width="100%" alt="Screenshot 4"></td>
  </tr>
</table>

---

## 1. Vision & Core Concept (Dual-Loop Ecosystem)

**MathChain Slots** merges the thrill of a fair casino slot machine with a *Proof-of-Work* credit-mining mechanic powered by solving procedurally generated math problems up to basic calculus.

* **Loop 1 — Math Mining (Resource Generation):** Players shatter crystalline *Math Blocks* by typing the correct answer. Higher mathematical tiers and faster solve times yield larger *Hash Credits* and *XP*.
* **Loop 2 — Slot Machine (Multiplication & Progression):** Mined credits are wagered on the slot machine to multiply wealth, trigger *Fever Mode*, earn rare item drops, and accumulate *XP* to unlock larger slot machine grid evolutions.
* **Two-Way Synergy:** Slot wins can drop *Quantum Hacks* (instantly shattering a math block without solving it), while destroying math blocks can drop *Free Spin Tickets* or *Multiplier Orbs* for the slot machine.

---

## 2. Navigation Structure & Native macOS UI/UX

The interface embraces **Clean Apple Glassmorphism**, featuring a dynamic `MeshGradient` backdrop that reacts to gameplay states (e.g., shifting into radiant gold during *Fever Mode*) and layered translucent panels (`.ultraThinMaterial`, `.regularMaterial`) accented with crisp `1px` specular borders.

### A. 4 Main Views (Floating Glass Segmented Navigation)
1. **🎰 Slot Lounge (Main Stage):**
   * Features a 120Hz ProMotion reel engine powered by `TimelineView` and spring physics (`interpolatingSpring`).
   * **Active Buffs HUD:** Circular countdown rings displaying remaining time for active minute-based boosters (timers automatically pause when navigating away from the Slot Lounge).
   * **Chip Deck Bar:** 3–5 hardware slots along the bottom chassis for equipping passive *Modifier Chips*.
   * **Controls:** Prominent **SPIN** button (`Spacebar`), wager controls (`Bet -`, `Bet +`, `Max Bet`), and an **Info (`i`)** sheet displaying the dynamic Paytable and RTP odds.
2. **⛏️ Math Miner (Mining Terminal):**
   * Centers on a single crystalline **Math Block** with progressive fracture animations as the player progresses.
   * Displays current *Difficulty Tier*, *Streak Multiplier*, estimated credit payout, an auto-focused numeric input field (`@FocusState`), **Submit (`Return`)**, and **Skip (`Esc`)**.
3. **🛒 Tech Store & Chip Fusion Lab:**
   * **Timed Boosters:** Minute-based consumables (Auto-Spin, 2x Payout, etc.).
   * **Hardware Upgrades:** Permanent enhancements for both the slot chassis and mining rig.
   * **Chip Fusion Lab:** Fuse 3 identical *Modifier Chips* into a **Prismatic** variant with doubled passive effects.
4. **🏆 Level, Ledger & Analytics:**
   * Displays player Level, *XP Progress Bar*, and the **Hard Fork (Prestige)** trigger.
   * **Swift Charts:** Interactive credit balance history chart alongside solve-speed and accuracy analytics broken down by math category.
   * **Chain Ledger:** Immutable block explorer logging `Verified` blocks, `Orphaned` (skipped) blocks, and defeated `Firewall Boss` blocks.

### B. Exclusive Native macOS Features
* **Compact Picture-in-Picture (PiP) Mode:** Collapses the main window into a sleek, *always-on-top* floating glass mini-widget in the corner of the screen so players can monitor *Auto-Spin* progress and credit balance while working in other apps.
* **Keyboard-First Workflow:** `Spacebar` to spin, numeric typing + `Return` to submit answers, `Esc` to skip blocks, and `Cmd + 1/2/3/4` to switch views effortlessly.
* **Trackpad Haptics:** Leverages `NSHapticFeedbackManager` to deliver subtle tactile feedback as reels lock into place and crystalline blocks shatter.

---

## 3. Slot Machine Grid Evolution

As players level up and purchase *Chassis Upgrades*, the slot machine physically expands using smooth SwiftUI `matchedGeometryEffect` transitions:

| Stage | Machine Name | Grid Size | Paylines | Unlocked Mechanics |
| :--- | :--- | :---: | :--- | :--- |
| **Stage 1** | **Classic 3-Slot** | `3 × 1` | 1 center horizontal line | Starter chassis for building initial bankroll. |
| **Stage 2** | **Dual-Core 6-Slot** | `3 × 2` | 4 patterns (2 horizontal, 2 diagonal crosses) | Unlocks **Wild** and **2x Multiplier** symbols. |
| **Stage 3** | **Matrix 9-Slot** | `3 × 3` | 8 patterns (3 horizontal, 3 vertical, 2 diagonal) | **Overclock Center Tile:** Any symbol landing in the center tile automatically gains a 2x payout multiplier. |
| **Stage 4** | **Widescreen Pro 15-Slot** | `5 × 3` | 20 paylines + *Adjacent Ways* | **Cascade Mechanic** (winning symbols shatter and new symbols drop from above) plus **2×2 Jumbo Symbols**. |

*Progression Note:* Newly unlocked grid tiles initially appear **Encrypted (Frosted Glass Locks)** and must be permanently decrypted by shattering a quota of math blocks from specific tiers.

---

## 4. Slot Mechanics & Engagement Systems

### A. Fair RNG & Virtual Reel Strips
* Powered by Swift's cryptographically secure `SystemRandomNumberGenerator` to guarantee truly independent outcomes on every spin.
* **Target RTP (Return to Player): ~95.5%**, balanced via weighted *Virtual Reel Strips* (32–64 stops per reel):
  * *Common (Cherry, Coin, Copper Chip):* High frequency, `1.5x – 4x` bet payouts.
  * *Uncommon (Battery, Bell, Silver Bar):* Medium frequency, `5x – 15x` bet payouts.
  * *Rare (Diamond, Apple Silicon Chip, 777):* Low frequency, `25x – 250x` bet payouts.
  * *Special (**WILD** & **SCATTER**):* Substitutes for standard symbols or triggers *Free Spins*.

### B. High-Dopamine Gameplay ("Juice" & Roguelite Synergies)
* **Overdrive Fever Mode:** Every spin and shattered math block charges the *Heat Meter*. Once full, **Overdrive Fever** activates for **45 seconds**, applying a random `2x – 10x` multiplier to all wins.
* **Near-Miss Dramatization:** When Reels 1 and 2 land on high-tier symbols, the final reel spins longer with spotlight effects and rising audio pitch to build anticipation.
* **Gamble Hash (Double or Nothing):** Optional 7-second prompt after big wins—solve a rapid-fire math problem to double the payout, or fail and forfeit half.
* **Roguelite Chip Modifiers:** Equipable passive modules that create cross-mode synergies:
  * *Calculus Chip:* Increases **Wild** symbol spawn weight by +5% for 3 spins after solving a derivative or integral block.
  * *Overvolt Chip:* Extends active *Auto-Spin* duration by +3 seconds whenever a Battery symbol lands.
  * *Chain Reaction Chip:* Escalates win multipliers with each consecutive *Cascade*.

---

## 5. Procedural Math Mining Engine ("Truly Random")

Rather than pulling from a static question bank, the game uses a **Procedural Expression Engine** built on an *Abstract Syntax Tree (AST)* with *Answer-First Generation* so every problem is genuinely unique and guaranteed to resolve to a clean **integer** suitable for rapid keyboard entry.

### A. 5 Difficulty Tiers (Up to Basic Calculus)
1. **Tier 1 — Speed Arithmetic:** Multi-step expressions (`+`, `-`, `×`, `÷`) where division operands are generated from integer factors to prevent decimals.
2. **Tier 2 — Linear Algebra:** Solving for $x$ in randomized equations such as $ax + b = cx + d$.
3. **Tier 3 — Exponents, Radicals & Logarithms:** Evaluating randomized expressions like $\log_b(b^k) + \sqrt{m^2}$.
4. **Tier 4 — Limits & Point Derivatives:** Generating a random polynomial $f(x)$ and evaluating $f'(k)$ at a random integer $k$ (e.g., *Given $f(x) = 3x^3 - 4x + 1$, find $f'(2)$*).
5. **Tier 5 — Definite Integrals:** Randomizing bounds $[a, b]$ and normalized polynomial coefficients so $\int_a^b f(x)\,dx$ always evaluates to an exact integer.

### B. Adaptive Difficulty, Skip & Firewall Bosses
* **Adaptive Momentum:** Answering correctly under 5 seconds increases the *Streak Multiplier* (`1.0x` $\rightarrow$ `1.5x` $\rightarrow$ `2.0x` $\rightarrow$ `3.0x`) and subtly scales numerical complexity.
* **Skip Mechanic (`Esc`):** Players can skip any block at zero credit cost. Skipping resets the *Streak Multiplier* to `1.0x`, slightly lowers internal adaptive difficulty, and records the block as `Orphaned` in the *Chain Ledger*.
* **Firewall Boss Blocks:** Spawn every 10 levels or 25 cleared blocks. These crimson glass blocks contain 3 consecutive timed math layers and reward rare *Modifier Chips* or grid decryption keys upon defeat.

---

## 6. Store Economy & Endgame (Hard Fork)

### A. Store Categories
* **Timed Boosters (Minute-Based):**
  * *Auto-Spin Module (2m / 5m / 10m)*
  * *2x Credit Overclock (3m)* & *3x Quantum Surge (2m)*
  * *Lucky Algorithm (5m)* — Boosts drop weights for *Wild* and rare symbols.
* **Permanent Upgrades:**
  * *Chassis Expansion* (Unlocks 6-slot, 9-slot, and 15-slot grids)
  * *High-Roller Chip* (Raises maximum bet limits)
  * *GPU Hashrate Amplifier* (Permanent +10% to +100% credit yield from *Math Mining*)

### B. Hard Fork (Prestige System)
Once players reach high levels and unlock the *Widescreen Pro 15-Slot* chassis, they can initiate a **Hard Fork**: resetting credits, level, and grid stage back to baseline in exchange for **Genesis Cores**—a permanent prestige currency that boosts *Base RTP*, multiplies *XP* gain, and unlocks exclusive glass themes (*Obsidian Titanium*, *1984 Macintosh Monochrome*, *Holo-Iridescent*).

---

## 7. Audio Design (`AVAudioEngine`)

Built on `AVAudioEngine` and `AVAudioUnitTimePitch` for real-time procedural audio feedback:
* **Mechanical Reel Tick & Clunk:** Tactile mechanical clicks that dynamically pitch-shift upward during *Near-Miss* sequences.
* **Crystal Fracture & Shatter:** Layered glass-cracking SFX culminating in a crisp shatter upon solving a math block.
* **Synth Arpeggio & Coin Cascade:** Tiered harmonic celebrations scaled to win size.
* **Independent Volume Controls:** Dedicated sliders for *SFX* and *Ambient Lo-Fi Synth BGM* accessible directly from the macOS Window Toolbar.

---

## 8. Technical Architecture & Data Models (Swift Stack)

### A. Xcode Project Structure
```text
MathChainSlots/
├── App/
│   ├── MathChainSlotsApp.swift       # Entry point, WindowGroup & PiP Compact Window
│   └── AppState.swift                # Global @Observable coordinator
├── Models/                           # SwiftData @Model schemas
│   ├── PlayerProfile.swift           # Level, XP, Credits, GenesisCores, CurrentGridTier
│   ├── OwnedUpgrade.swift            # Permanent upgrade levels
│   ├── ModifierChip.swift            # Chip inventory & equipped deck state
│   └── MinedBlockRecord.swift        # Block history for Ledger & Swift Charts
├── Engines/
│   ├── SlotEngine.swift              # RNG, Virtual Reel Strips, Payline & Cascade evaluator
│   ├── MathGeneratorEngine.swift     # Procedural AST generator (Tier 1 - Tier 5)
│   ├── BoosterTimerManager.swift     # Active booster countdowns (auto-pauses outside Slot view)
│   └── AudioEngineManager.swift      # AVAudioEngine with dynamic pitch shifting
├── Views/
│   ├── MainContainerView.swift       # MeshGradient backdrop & Floating Navigation
│   ├── SlotLoungeView.swift          # Dynamic slot grid, Chip Deck, Heat Meter
│   ├── MathMinerView.swift           # Crystalline block terminal & auto-focus input
│   ├── TechStoreView.swift           # Timed Boosters, Upgrades, & Chip Fusion Lab
│   ├── LedgerAnalyticsView.swift     # Swift Charts, Level progression, & Hard Fork
│   └── CompactPiPView.swift          # Floating mini-widget during Auto-Spin
└── Resources/
    └── Audio/                        # Low-latency WAV/CAF sound assets
```

### B. Persistent Storage Schema (`SwiftData`)
All player progression is automatically persisted in real time via **SwiftData**:
* `PlayerProfile`: Stores `credits: Double`, `level: Int`, `xp: Double`, `gridStage: Int`, `heatMeter: Double`, `genesisCores: Int`, and `activeThemeID: String`.
* `LedgerEntry`: Records `timestamp: Date`, `balanceSnapshot: Double`, `blockTier: Int`, `solveDuration: TimeInterval`, and `status: BlockStatus` (`verified`, `skipped`, `bossCleared`) for **Swift Charts** visualization.
* `@AppStorage`: Stores lightweight user preferences such as mute state, audio volume levels, and window frame state.
