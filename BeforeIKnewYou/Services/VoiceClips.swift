import AVFoundation
import Observation

/// Records and plays the voice clips. Never records a phone call: iOS stops it during one.
@MainActor @Observable
final class VoiceClips: NSObject, AVAudioPlayerDelegate {
    static let limit: TimeInterval = 300

    private(set) var isRecording = false
    private(set) var isPlaying = false
    private(set) var seconds: TimeInterval = 0
    private(set) var progress: Double = 0

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var ticker: Task<Void, Never>?

    static var isBlocked: Bool { AVAudioApplication.shared.recordPermission == .denied }
    static func requestPermission() async -> Bool { await AVAudioApplication.requestRecordPermission() }

    /// Switching the audio session can stall, so it happens off the main thread.
    private static func startSession(recording: Bool) async throws {
        try await Task.detached {
            let session = AVAudioSession.sharedInstance()
            if recording {
                try session.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
            } else {
                try session.setCategory(.playback)
            }
            try session.setActive(true)
        }.value
    }

    func record(to url: URL) async -> Bool {
        stopPlaying()
        do {
            try await VoiceClips.startSession(recording: true)
            let recorder = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1, AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            ])
            guard recorder.record(forDuration: VoiceClips.limit) else { return false }
            self.recorder = recorder
        } catch {
            return false
        }
        isRecording = true
        seconds = 0
        tick { [weak self] in
            guard let self, let recorder = self.recorder else { return false }
            if recorder.isRecording { self.seconds = recorder.currentTime }
            return recorder.isRecording
        }
        return true
    }

    /// Stops and returns how long the clip is.
    func stopRecording() -> TimeInterval {
        ticker?.cancel()
        recorder?.stop()
        recorder = nil
        isRecording = false
        Task.detached { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        return seconds
    }

    func play(_ url: URL) async -> Bool {
        stopPlaying()
        try? await VoiceClips.startSession(recording: false)
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return false }
        player.delegate = self
        player.play()
        self.player = player
        isPlaying = true
        tick { [weak self] in
            guard let self, let player = self.player else { return false }
            self.progress = player.duration > 0 ? player.currentTime / player.duration : 0
            return player.isPlaying
        }
        return true
    }

    func stopPlaying() {
        ticker?.cancel()
        player?.stop()
        player = nil
        isPlaying = false
        progress = 0
    }

    private func tick(_ step: @escaping () -> Bool) {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled, step() {
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard !Task.isCancelled, let self else { return }
            // The five minute limit stops the recorder by itself.
            if self.isRecording { self.seconds = VoiceClips.limit }
            if self.isPlaying { self.stopPlaying() }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.stopPlaying() }
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds.rounded())
        return "\(whole / 60):\(whole % 60 < 10 ? "0" : "")\(whole % 60)"
    }
}
