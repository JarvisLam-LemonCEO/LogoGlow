import Foundation
import CoreAudio
import AudioToolbox

// Audio-only system output tap. No screen capture, microphone, files or network.
// Uses the public Core Audio tap API (macOS 14.2+).
final class MusicMeter {
    private let queue = DispatchQueue(label: "local.logoglow.music.samples", qos: .userInitiated)
    private let lock = NSLock()
    private var detector = BeatDetector(), features = MusicFeatures()
    private var stamp = 0.0, signalStamp = 0.0, peak = 0.0
    private var buffers: UInt64 = 0
    private var tap: AudioObjectID = kAudioObjectUnknown
    private var aggregate: AudioObjectID = kAudioObjectUnknown
    private var proc: AudioDeviceIOProcID?
    private var started = false

    func level(for style: MusicStyle) -> Double {
        lock.lock(); defer { lock.unlock() }
        return ProcessInfo.processInfo.systemUptime-stamp < 0.5 ? features.level(style) : 0
    }
    func snapshot() -> MusicFeatures {
        lock.lock(); defer { lock.unlock() }
        return ProcessInfo.processInfo.systemUptime-stamp < 0.5 ? features : MusicFeatures()
    }
    func health() -> MusicSignalHealth {
        lock.lock(); defer { lock.unlock() }
        let now = ProcessInfo.processInfo.systemUptime
        return MusicSignalHealth(buffers: buffers, callbackAge: stamp == 0 ? .infinity : now-stamp,
                                 signalAge: signalStamp == 0 ? .infinity : now-signalStamp, peak: peak)
    }
    private func check(_ status: OSStatus, _ action: String) throws {
        guard status == noErr else {
            throw NSError(domain: "LogoGlow.CoreAudio", code: Int(status), userInfo: [NSLocalizedDescriptionKey: "\(action) failed (OSStatus \(status))."])
        }
    }
    @MainActor func start() async throws {
        do {
            let description = CATapDescription(monoGlobalTapButExcludeProcesses: [])
            description.name = "LogoGlow Music"
            description.isPrivate = true
            description.muteBehavior = .unmuted
            try check(AudioHardwareCreateProcessTap(description, &tap), "Create audio tap")
            var format = AudioStreamBasicDescription()
            var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            var address = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            try check(AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format), "Read tap format")
            guard format.mFormatID == kAudioFormatLinearPCM,
                  format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
                  format.mBitsPerChannel == 32, format.mChannelsPerFrame == 1,
                  format.mSampleRate > 0 else {
                throw NSError(domain: "LogoGlow.CoreAudio", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unexpected mono tap format."])
            }
            // Tap-only private device: no physical input or output routing changes.
            let composition: [String: Any] = [
                kAudioAggregateDeviceNameKey: "LogoGlow private audio",
                kAudioAggregateDeviceUIDKey: UUID().uuidString,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceIsStackedKey: false,
                kAudioAggregateDeviceTapAutoStartKey: true,
                kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString,
                                                  kAudioSubTapDriftCompensationKey: true]]
            ]
            try check(AudioHardwareCreateAggregateDevice(composition as CFDictionary, &aggregate), "Create private audio device")
            var alive: UInt32 = 0
            address.mSelector = kAudioDevicePropertyDeviceIsAlive
            for _ in 0..<30 {
                try Task.checkCancellation()
                size = UInt32(MemoryLayout<UInt32>.size)
                if AudioObjectGetPropertyData(aggregate, &address, 0, nil, &size, &alive) == noErr, alive != 0 { break }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            try Task.checkCancellation()
            guard alive != 0 else { throw NSError(domain: "LogoGlow.CoreAudio", code: -2, userInfo: [NSLocalizedDescriptionKey: "Private audio device did not become ready."]) }
            let rate = format.mSampleRate
            try check(AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, queue) { [weak self] _, input, _, _, _ in
                guard let self else { return }
                let list = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
                for buffer in list {
                    guard buffer.mNumberChannels == 1, let data = buffer.mData else { continue }
                    let count = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
                    guard count > 0 else { continue }
                    self.consume(data.assumingMemoryBound(to: Float.self), count: count, rate: rate)
                    break
                }
            }, "Register audio callback")
            try check(AudioDeviceStart(aggregate, proc), "Start system audio (allow System Audio Recording if prompted)")
            started = true
        } catch {
            await stop()
            throw error
        }
    }
    private func consume(_ samples: UnsafePointer<Float>, count: Int, rate: Double) {
        let t = ProcessInfo.processInfo.systemUptime
        var p: Float = 0
        for i in 0..<count { let x = samples[i]; if x.isFinite { p = max(p, abs(x)) } }
        _ = detector.process(samples, count: count, rate: rate, time: t)
        // The callback queue owns the detector; only a small feature snapshot is shared.
        lock.lock(); features = detector.features; stamp = t; buffers &+= 1; peak = Double(p)
        if p > 0.0001 { signalStamp = t }; lock.unlock()
    }
    @MainActor func stop() async {
        if let proc {
            if started { _ = AudioDeviceStop(aggregate, proc) }
            _ = AudioDeviceDestroyIOProcID(aggregate, proc)
        }
        proc = nil; started = false
        if aggregate != kAudioObjectUnknown { _ = AudioHardwareDestroyAggregateDevice(aggregate); aggregate = kAudioObjectUnknown }
        if tap != kAudioObjectUnknown { _ = AudioHardwareDestroyProcessTap(tap); tap = kAudioObjectUnknown }
    }
}
