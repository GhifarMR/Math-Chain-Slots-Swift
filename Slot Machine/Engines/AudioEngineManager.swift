import AVFoundation
import Foundation
import Observation

enum WinAudioTier: Sendable {
    case small
    case medium
    case big
    case jackpot
}

/// Real-time procedural audio synthesizer using AVAudioEngine & AVAudioUnitTimePitch.
@Observable
final class AudioEngineManager {
    var sfxVolume: Double {
        didSet {
            UserDefaults.standard.set(sfxVolume, forKey: "audio_sfx_volume")
            applyMixerVolumes()
        }
    }

    var bgmVolume: Double {
        didSet {
            UserDefaults.standard.set(bgmVolume, forKey: "audio_bgm_volume")
            applyMixerVolumes()
        }
    }

    var isMuted: Bool {
        didSet {
            UserDefaults.standard.set(isMuted, forKey: "audio_is_muted")
            applyMixerVolumes()
        }
    }

    private let engine = AVAudioEngine()
    private let sfxPlayer = AVAudioPlayerNode()
    private let celebrationPlayer = AVAudioPlayerNode()
    private let bgmPlayer = AVAudioPlayerNode()
    private let sfxPitchUnit = AVAudioUnitTimePitch()
    private let sfxMixer = AVAudioMixerNode()
    private let bgmMixer = AVAudioMixerNode()

    private let sampleRate: Double = 44_100
    private var audioFormat: AVAudioFormat?
    private var isEngineReady = false

    private var tickBuffer: AVAudioPCMBuffer?
    private var lockBuffer: AVAudioPCMBuffer?
    private var fractureBuffer: AVAudioPCMBuffer?
    private var shatterBuffer: AVAudioPCMBuffer?
    private var clickBuffer: AVAudioPCMBuffer?
    private var errorBuffer: AVAudioPCMBuffer?
    private var bgmBuffer: AVAudioPCMBuffer?

    init() {
        let savedSFX = UserDefaults.standard.object(forKey: "audio_sfx_volume") as? Double
        let savedBGM = UserDefaults.standard.object(forKey: "audio_bgm_volume") as? Double
        let savedMute = UserDefaults.standard.bool(forKey: "audio_is_muted")

        self.sfxVolume = savedSFX ?? 0.75
        self.bgmVolume = savedBGM ?? 0.35
        self.isMuted = savedMute

        setupEngine()
    }

    private func setupEngine() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }
        self.audioFormat = format

        engine.attach(sfxPlayer)
        engine.attach(celebrationPlayer)
        engine.attach(bgmPlayer)
        engine.attach(sfxPitchUnit)
        engine.attach(sfxMixer)
        engine.attach(bgmMixer)

        engine.connect(sfxPlayer, to: sfxPitchUnit, format: format)
        engine.connect(sfxPitchUnit, to: sfxMixer, format: format)
        engine.connect(celebrationPlayer, to: sfxMixer, format: format)
        engine.connect(sfxMixer, to: engine.mainMixerNode, format: format)

        engine.connect(bgmPlayer, to: bgmMixer, format: format)
        engine.connect(bgmMixer, to: engine.mainMixerNode, format: format)

        buildBuffers(format: format)
        applyMixerVolumes()

        do {
            try engine.start()
            isEngineReady = true
            startBGMLoop()
        } catch {
            isEngineReady = false
        }
    }

    private func applyMixerVolumes() {
        let effectiveSFX: Float = isMuted ? 0 : Float(sfxVolume)
        let effectiveBGM: Float = isMuted ? 0 : Float(bgmVolume)
        sfxMixer.outputVolume = effectiveSFX
        bgmMixer.outputVolume = effectiveBGM * 0.45
    }

    private func ensureRunning() {
        guard !engine.isRunning else { return }
        try? engine.start()
        if engine.isRunning {
            isEngineReady = true
        }
    }

    private func startBGMLoop() {
        guard isEngineReady, let bgmBuffer else { return }
        bgmPlayer.stop()
        bgmPlayer.scheduleBuffer(bgmBuffer, at: nil, options: .loops)
        bgmPlayer.play()
    }

    // MARK: - Public SFX Triggers
    func playReelTick(pitchShiftCents: Float = 0) {
        guard isEngineReady, !isMuted, let tickBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = pitchShiftCents
        sfxPlayer.scheduleBuffer(tickBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playReelLock(reelIndex: Int) {
        guard isEngineReady, !isMuted, let lockBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = Float(reelIndex) * 75.0
        sfxPlayer.scheduleBuffer(lockBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playCrystalFracture(layer: Int) {
        guard isEngineReady, !isMuted, let fractureBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = Float(layer) * 180.0
        sfxPlayer.scheduleBuffer(fractureBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playCrystalShatter() {
        guard isEngineReady, !isMuted, let shatterBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = 0
        sfxPlayer.scheduleBuffer(shatterBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playButtonClick() {
        guard isEngineReady, !isMuted, let clickBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = 0
        sfxPlayer.scheduleBuffer(clickBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playErrorBuzz() {
        guard isEngineReady, !isMuted, let errorBuffer else { return }
        ensureRunning()
        sfxPitchUnit.pitch = 0
        sfxPlayer.scheduleBuffer(errorBuffer, at: nil, options: [])
        if !sfxPlayer.isPlaying { sfxPlayer.play() }
    }

    func playWinCelebration(tier: WinAudioTier) {
        guard isEngineReady, !isMuted, let format = audioFormat else { return }
        ensureRunning()

        let notes: [Double]
        switch tier {
        case .small:
            notes = [523.25, 659.25, 783.99]
        case .medium:
            notes = [523.25, 659.25, 783.99, 1046.50]
        case .big:
            notes = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
        case .jackpot:
            notes = [523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98, 2093.00]
        }

        if let arpeggio = synthesizeArpeggio(frequencies: notes, noteDuration: 0.085, format: format) {
            celebrationPlayer.scheduleBuffer(arpeggio, at: nil, options: [])
            if !celebrationPlayer.isPlaying { celebrationPlayer.play() }
        }
    }

    func playFeverActivate() {
        guard isEngineReady, !isMuted, let format = audioFormat else { return }
        ensureRunning()
        let notes = [440.0, 554.37, 659.25, 880.0, 1108.73, 1318.51]
        if let buf = synthesizeArpeggio(frequencies: notes, noteDuration: 0.07, format: format) {
            celebrationPlayer.scheduleBuffer(buf, at: nil, options: [])
            if !celebrationPlayer.isPlaying { celebrationPlayer.play() }
        }
    }

    // MARK: - Procedural Waveform Generators
    private func buildBuffers(format: AVAudioFormat) {
        tickBuffer = synthesizeTone(freqStart: 920, freqEnd: 460, duration: 0.032, noiseMix: 0.25, amplitude: 0.22, format: format)
        lockBuffer = synthesizeTone(freqStart: 220, freqEnd: 110, duration: 0.085, noiseMix: 0.15, amplitude: 0.35, format: format)
        fractureBuffer = synthesizeTone(freqStart: 1650, freqEnd: 1100, duration: 0.11, noiseMix: 0.45, amplitude: 0.28, format: format)
        shatterBuffer = synthesizeShatter(format: format)
        clickBuffer = synthesizeTone(freqStart: 640, freqEnd: 480, duration: 0.025, noiseMix: 0.05, amplitude: 0.16, format: format)
        errorBuffer = synthesizeTone(freqStart: 190, freqEnd: 130, duration: 0.16, noiseMix: 0.10, amplitude: 0.26, format: format)
        bgmBuffer = synthesizeAmbientLoop(format: format)
    }

    private func synthesizeTone(
        freqStart: Double,
        freqEnd: Double,
        duration: Double,
        noiseMix: Double,
        amplitude: Float,
        format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = freqStart + (freqEnd - freqStart) * t
            phase += (2.0 * .pi * freq) / sampleRate
            let env = Float(exp(-6.5 * t) * (1.0 - t))
            let sine = sin(phase)
            let noise = Double.random(in: -1.0...1.0)
            let mixed = (1.0 - noiseMix) * sine + noiseMix * noise
            data[i] = Float(mixed) * env * amplitude
        }
        return buffer
    }

    private func synthesizeShatter(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration = 0.28
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        let chimeFreqs = [1318.5, 1760.0, 2349.3]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let timeSec = Double(i) / sampleRate
            let env = exp(-9.0 * t)
            var sample = 0.0
            for f in chimeFreqs {
                sample += sin(2.0 * .pi * f * timeSec) * 0.25
            }
            sample += Double.random(in: -0.45...0.45) * exp(-16.0 * t)
            data[i] = Float(sample * env * 0.45)
        }
        return buffer
    }

    private func synthesizeArpeggio(
        frequencies: [Double],
        noteDuration: Double,
        format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let totalDuration = Double(frequencies.count) * noteDuration + 0.22
        let frameCount = AVAudioFrameCount(sampleRate * totalDuration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) { data[i] = 0 }

        for (idx, freq) in frequencies.enumerated() {
            let startSample = Int(Double(idx) * noteDuration * sampleRate)
            let noteTail = Int(0.28 * sampleRate)
            for j in 0..<noteTail {
                let sampleIdx = startSample + j
                if sampleIdx >= Int(frameCount) { break }
                let localT = Double(j) / Double(noteTail)
                let timeSec = Double(j) / sampleRate
                let env = exp(-5.0 * localT) * min(1.0, localT * 18.0)
                let tone = sin(2.0 * .pi * freq * timeSec) * 0.7 + sin(4.0 * .pi * freq * timeSec) * 0.2
                data[sampleIdx] += Float(tone * env * 0.22)
            }
        }
        return buffer
    }

    private func synthesizeAmbientLoop(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // 8-second warm lo-fi ambient synth chord loop (Cmaj9 -> Am9 -> Fmaj9 -> G6)
        let loopDuration = 8.0
        let frameCount = AVAudioFrameCount(sampleRate * loopDuration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        let chords: [[Double]] = [
            [130.81, 196.00, 246.94, 293.66], // Cmaj9
            [110.00, 164.81, 246.94, 261.63], // Am9
            [87.31, 174.61, 220.00, 261.63],  // Fmaj7
            [98.00, 146.83, 196.00, 246.94]   // G6
        ]

        let chordDuration = loopDuration / Double(chords.count)
        for i in 0..<Int(frameCount) {
            let timeSec = Double(i) / sampleRate
            let chordIdx = min(chords.count - 1, Int(timeSec / chordDuration))
            let localTime = timeSec.truncatingRemainder(dividingBy: chordDuration)
            let localNorm = localTime / chordDuration
            // Smooth crossfade envelope per 2s chord
            let env = sin(.pi * localNorm) * 0.65 + 0.35
            var sum = 0.0
            for freq in chords[chordIdx] {
                sum += sin(2.0 * .pi * freq * timeSec) * 0.22
                sum += sin(2.0 * .pi * (freq * 1.003) * timeSec) * 0.12
            }
            data[i] = Float(sum * env * 0.22)
        }
        return buffer
    }
}
