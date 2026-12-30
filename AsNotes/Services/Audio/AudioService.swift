import Foundation
import AVFoundation
import SwiftData

/// Errors surfaced by the audio subsystem.
enum AudioError: LocalizedError {
    case permissionDenied
    case recorderUnavailable
    case playerUnavailable
    case noActiveRecording

    var errorDescription: String? {
        switch self {
        case .permissionDenied: return "Microphone access is required to record audio notes. Enable it in Settings."
        case .recorderUnavailable: return "The audio recorder is unavailable."
        case .playerUnavailable: return "The audio player is unavailable."
        case .noActiveRecording: return "There is no active recording."
        }
    }
}

/// Wraps AVAudioRecorder/AVAudioPlayer for per-notebook audio notes.
/// Files are written as AAC .m4a into the notebook's attachment directory.
@MainActor
final class AudioService: NSObject, ObservableObject {
    enum RecordingState: Equatable {
        case idle, recording, paused
    }

    @Published private(set) var recordingState: RecordingState = .idle
    @Published private(set) var currentDuration: TimeInterval = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var playbackProgress: Double = 0
    @Published var lastError: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var recordingStartDate: Date?
    private var pausedDuration: TimeInterval = 0
    private var currentNotebookID: UUID?
    private var currentFileName: String?
    private var progressTimer: Timer?

    private let storage: FileStorage

    init(storage: FileStorage) {
        self.storage = storage
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }

    // MARK: - Permissions

    func requestMicrophonePermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    // MARK: - Recording

    /// Starts recording for the given notebook. Returns the file name once finished
    /// via `stopRecording()`.
    func startRecording(notebookID: UUID) async throws {
        guard recordingState == .idle else { return }
        let granted = await requestMicrophonePermission()
        guard granted else { throw AudioError.permissionDenied }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)

        let fileName = FileStorage.uniqueFileName(prefix: "audio", ext: "m4a")
        let url = storage.url(forFile: fileName, in: notebookID)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]
        let rec = try AVAudioRecorder(url: url, settings: settings)
        rec.delegate = self
        rec.isMeteringEnabled = false
        guard rec.record() else { throw AudioError.recorderUnavailable }

        recorder = rec
        currentNotebookID = notebookID
        currentFileName = fileName
        recordingStartDate = Date()
        pausedDuration = 0
        currentDuration = 0
        recordingState = .recording
        startProgressTimer()
    }

    func pauseRecording() {
        guard recordingState == .recording else { return }
        recorder?.pause()
        if let start = recordingStartDate {
            pausedDuration += Date().timeIntervalSince(start)
            recordingStartDate = nil
        }
        recordingState = .paused
    }

    func resumeRecording() {
        guard recordingState == .paused else { return }
        recorder?.record()
        recordingStartDate = Date()
        recordingState = .recording
    }

    /// Stops recording and returns (fileName, duration) or nil if nothing was captured.
    @discardableResult
    func stopRecording() -> (fileName: String, duration: TimeInterval)? {
        guard let rec = recorder, let name = currentFileName, let nb = currentNotebookID else {
            recordingState = .idle
            return nil
        }
        if recordingState == .recording, let start = recordingStartDate {
            pausedDuration += Date().timeIntervalSince(start)
        }
        rec.stop()
        let duration = rec.currentTime > 0 ? rec.currentTime : pausedDuration
        cleanupRecording()
        return (name, duration)
    }

    func cancelRecording() {
        if let name = currentFileName, let nb = currentNotebookID {
            storage.delete(name, in: nb)
        }
        recorder?.stop()
        cleanupRecording()
    }

    private func cleanupRecording() {
        recorder = nil
        currentFileName = nil
        currentNotebookID = nil
        recordingStartDate = nil
        pausedDuration = 0
        currentDuration = 0
        recordingState = .idle
        stopProgressTimer()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func startProgressTimer() {
        stopProgressTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.recordingState == .recording else { return }
                self.currentDuration = self.pausedDuration + (self.recordingStartDate.map { Date().timeIntervalSince($0) } ?? 0)
            }
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    // MARK: - Playback

    func play(fileName: String, notebookID: UUID) throws {
        stopPlayback()
        let url = storage.url(forFile: fileName, in: notebookID)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AudioError.playerUnavailable
        }
        let p = try AVAudioPlayer(contentsOf: url)
        p.delegate = self
        p.prepareToPlay()
        p.play()
        player = p
        isPlaying = true
        startPlaybackTimer()
    }

    func pausePlayback() {
        player?.pause()
        isPlaying = false
        stopPlaybackTimer()
    }

    func resumePlayback() {
        player?.play()
        isPlaying = true
        startPlaybackTimer()
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        playbackProgress = 0
        stopPlaybackTimer()
    }

    func seek(to fraction: Double) {
        guard let p = player, p.duration > 0 else { return }
        p.currentTime = p.duration * fraction
        playbackProgress = fraction
    }

    func deleteRecording(fileName: String, notebookID: UUID) {
        if currentFileName == fileName {
            stopPlayback()
        }
        storage.delete(fileName, in: notebookID)
    }

    private func startPlaybackTimer() {
        stopPlaybackTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let p = self.player else { return }
                self.playbackProgress = p.duration > 0 ? p.currentTime / p.duration : 0
                if !p.isPlaying { self.isPlaying = false; self.stopPlaybackTimer() }
            }
        }
    }

    private func stopPlaybackTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    // MARK: - Interruptions

    @objc private func handleInterruption(_ note: Notification) {
        guard let info = note.userInfo,
              let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
        switch type {
        case .began:
            if recordingState == .recording { pauseRecording() }
            if isPlaying { pausePlayback() }
        case .ended:
            if let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume) {
                    if recordingState == .paused { resumeRecording() }
                    if player != nil { resumePlayback() }
                }
            }
        @unknown default: break
        }
    }
}

extension AudioService: AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if !flag { self.lastError = "Recording failed." }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.playbackProgress = flag ? 1 : self.playbackProgress
            self.stopPlaybackTimer()
        }
    }
}
