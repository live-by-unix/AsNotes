import SwiftUI
import SwiftData

/// Audio recording bar shown above the editor toolbar.
struct RecordingBar: View {
    let notebook: Notebook
    let dependencies: AppDependencies
    @ObservedObject var viewModel: NotebookViewModel

    @Environment(\.modelContext) private var context
    @State private var errorMessage: String?

    private var audio: AudioService { dependencies.audioService }

    var body: some View {
        VStack(spacing: Spacing.xs) {
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.AsNotes.danger)
            }
            HStack(spacing: Spacing.md) {
                if audio.recordingState == .idle {
                    Button {
                        Task { await startRecording() }
                    } label: {
                        Label("Record", systemImage: "record.circle")
                            .font(.callout.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.AsNotes.danger)
                    .accessibilityLabel("Start recording")
                } else {
                    Button {
                        if audio.recordingState == .recording { audio.pauseRecording() }
                        else { audio.resumeRecording() }
                    } label: {
                        Image(systemName: audio.recordingState == .recording ? "pause.fill" : "play.fill")
                    }
                    .accessibilityLabel(audio.recordingState == .recording ? "Pause recording" : "Resume recording")

                    Text(Formatters.duration(audio.currentDuration))
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(audio.recordingState == .recording ? Color.AsNotes.danger : .primary)

                    Button {
                        stopAndSave()
                    } label: {
                        Label("Done", systemImage: "stop.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.AsNotes.danger)
                    .accessibilityLabel("Stop and save recording")
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
        }
        .background(Color.AsNotes.danger.opacity(0.08))
    }

    private func startRecording() async {
        do {
            try await audio.startRecording(notebookID: notebook.id)
            viewModel.isRecording = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func stopAndSave() {
        guard let result = audio.stopRecording() else {
            viewModel.isRecording = false
            return
        }
        let recording = AudioRecording(
            fileName: result.fileName,
            duration: result.duration,
            notebook: notebook,
            pageIndex: viewModel.currentPageIndex
        )
        context.insert(recording)
        try? context.save()
        viewModel.isRecording = false
    }
}
