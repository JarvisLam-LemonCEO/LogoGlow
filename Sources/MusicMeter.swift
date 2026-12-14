import Foundation
import ScreenCaptureKit
import CoreMedia
import AVFoundation

// No video output is registered. Audio is processed in memory, never saved or sent.
final class MusicMeter: NSObject, SCStreamOutput, SCStreamDelegate {
    private let queue = DispatchQueue(label: "local.logoglow.music")
    private let lock = NSLock()
    private var detector = BeatDetector(), features = MusicFeatures(), stamp = 0.0
    private var stream: SCStream?
    private var failure: String?
    func level(for style: MusicStyle) -> Double {
        lock.lock(); defer { lock.unlock() }
        return ProcessInfo.processInfo.systemUptime-stamp < 0.5 ? features.level(style) : 0
    }
    var error: String? { lock.lock(); defer { lock.unlock() }; return failure }
    @MainActor func start() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first else { throw NSError(domain:"LogoGlow.Music",code:1,userInfo:[NSLocalizedDescriptionKey:"No active display for system audio capture."]) }
        let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.capturesAudio = true; config.excludesCurrentProcessAudio = true
        config.sampleRate = 48000; config.channelCount = 1
        config.width = 2; config.height = 2; config.minimumFrameInterval = CMTime(value: 1,timescale: 1)
        let s = SCStream(filter: filter, configuration: config, delegate: self)
        try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
        try await s.startCapture()
        stream = s
    }
    @MainActor func stop() async {
        guard let s = stream else { return }; stream = nil
        try? await s.stopCapture()
        try? s.removeStreamOutput(self,type:.audio)
    }
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        lock.lock(); failure = error.localizedDescription; features = MusicFeatures(); lock.unlock()
    }
    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio, buffer.isValid else { return }
        try? buffer.withAudioBufferList { list, _ in
            guard let description = buffer.formatDescription?.audioStreamBasicDescription,
                  let format = AVAudioFormat(standardFormatWithSampleRate: description.mSampleRate, channels: description.mChannelsPerFrame),
                  let pcm = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: list.unsafePointer),
                  let samples = pcm.floatChannelData?[0] else { return }
            let t = ProcessInfo.processInfo.systemUptime
            _ = detector.process(samples,count:Int(pcm.frameLength),rate:format.sampleRate,time:t)
            lock.lock(); features = detector.features; stamp = t; lock.unlock()
        }
    }
}
