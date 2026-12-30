# Audio Recording

- `AudioService` wraps `AVAudioRecorder`/`AVAudioPlayer` (AAC .m4a, 44.1kHz mono).
- Record → pause → resume → stop; files land in the notebook attachment dir and an `AudioRecording` model row stores name/duration/page index.
- Playback supports play/pause/seek via a progress timer; `AVAudioSession` interruption notifications pause/resume automatically.
- Microphone permission is requested at first record; denial surfaces a readable error.
- Background audio mode is enabled (`UIBackgroundModes: audio`) so recording continues when the app is backgrounded.
