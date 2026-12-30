import AVFoundation
import Combine
import Foundation
import Speech

private enum ListenEvent: Sendable {
    case listening
    case answer(String)
    case noMatch
    case unavailable
}

/// All state except the audio tap belongs to a serial worker queue. The tap only appends
/// audio to this session's request. Audio buffers and transcripts never enter the save file.
private final class LocalListener: @unchecked Sendable {
    private let queue = DispatchQueue(label: "BloomGarden.speech", qos: .userInitiated)
    private var recognizer: SFSpeechRecognizer?
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var token: UUID?
    private var installedTap = false
    private var activated = false
    private var candidate: String?
    private var revision = 0

    func stop() {
        queue.async { [weak self] in self?.clear() }
    }

    private func clear() {
        token = nil
        if let engine {
            engine.stop()
            if installedTap { engine.inputNode.removeTap(onBus: 0) }
        }
        installedTap = false
        request?.endAudio()
        task?.cancel()
        task = nil
        engine = nil
        request = nil
        recognizer = nil
        candidate = nil
        if activated {
            let session = AVAudioSession.sharedInstance()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(.ambient, mode: .default)
            activated = false
        }
    }

    func start(choices: [Answer], language: String, event: @escaping @Sendable (ListenEvent) -> Void) {
        queue.async { [self] in
            clear()
            guard AVAudioApplication.shared.recordPermission == .granted,
                  SFSpeechRecognizer.authorizationStatus() == .authorized,
                  let model = SFSpeechRecognizer(locale: Locale(identifier: language)),
                  model.supportsOnDeviceRecognition, model.isAvailable else {
                event(.unavailable)
                return
            }
            let identifier = UUID()
            token = identifier
            recognizer = model
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.requiresOnDeviceRecognition = true
            req.shouldReportPartialResults = true
            req.taskHint = .confirmation
            req.contextualStrings = choices.flatMap { [$0.title] + $0.aliases }
            request = req
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record, mode: .measurement)
                activated = true
                try session.setActive(true)
                let audio = AVAudioEngine()
                engine = audio
                let input = audio.inputNode
                let format = input.outputFormat(forBus: 0)
                guard format.sampleRate > 0, format.channelCount > 0 else {
                    clear()
                    event(.unavailable)
                    return
                }
                input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                    req.append(buffer)
                }
                installedTap = true
                task = model.recognitionTask(with: req) { [weak self] result, error in
                    guard let self else { return }
                    let label = result.flatMap { AnswerMatcher.match($0.bestTranscription.formattedString, in: choices) }
                    let final = result?.isFinal == true
                    let failed = error != nil
                    self.queue.async { [weak self] in
                        guard let self, self.token == identifier else { return }
                        if failed {
                            self.clear()
                            event(.noMatch)
                            return
                        }
                        self.candidate = label
                        self.revision += 1
                        if final {
                            self.clear()
                            event(label.map(ListenEvent.answer) ?? .noMatch)
                            return
                        }
                        // Give a short phrase time to settle before accepting a partial result.
                        guard let label else { return }
                        let current = self.revision
                        self.queue.asyncAfter(deadline: .now() + 0.85) { [weak self] in
                            guard let self, self.token == identifier, current == self.revision else { return }
                            self.clear()
                            event(.answer(label))
                        }
                    }
                }
                audio.prepare()
                try audio.start()
                event(.listening)
                queue.asyncAfter(deadline: .now() + 7) { [weak self] in
                    guard let self, self.token == identifier else { return }
                    let answer = self.candidate
                    self.clear()
                    event(answer.map(ListenEvent.answer) ?? .noMatch)
                }
            } catch {
                clear()
                event(.unavailable)
            }
        }
    }
}

@MainActor
final class BloomVoice: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var narration = UserDefaults.standard.object(forKey: "narration") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(narration, forKey: "narration")
            if !narration { stopReading() }
        }
    }
    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: "localVoice")
    @Published private(set) var reading = false
    @Published private(set) var requesting = false
    @Published private(set) var listening = false
    @Published private(set) var preparing = false
    @Published private(set) var notice = ""
    @Published private(set) var setupMessage = ""
    var micActive: Bool { listening || preparing }

    private let worker = LocalListener()
    private let speaker = AVSpeechSynthesizer()
    private var operation = UUID()
    private var activeUtterance: ObjectIdentifier?

    override init() {
        super.init()
        speaker.delegate = self
        speaker.usesApplicationAudioSession = false
    }

    private func stopReading() {
        activeUtterance = nil
        reading = false
        speaker.stopSpeaking(at: .immediate)
    }

    private func finishReading(_ id: ObjectIdentifier) {
        guard activeUtterance == id else { return }
        activeUtterance = nil
        reading = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.finishReading(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.finishReading(id) }
    }

    func setSpeech(_ value: Bool) {
        guard !requesting else { return }
        stop()
        setupMessage = ""
        enabled = false
        UserDefaults.standard.set(false, forKey: "localVoice")
        guard value else { return }
        guard SFSpeechRecognizer(locale: Locale(identifier: "en-US"))?.supportsOnDeviceRecognition == true else {
            setupMessage = "English (US) recognition isn’t available on this device. You can still play by tapping."
            return
        }
        requesting = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.requesting = false }
            let authorized: Bool = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status == .authorized)
                }
            }
            guard authorized else {
                self.setupMessage = "Speech Recognition isn’t allowed. Check your device’s privacy settings or keep using taps."
                return
            }
            guard await AVAudioApplication.requestRecordPermission() else {
                self.setupMessage = "Microphone access is off. Allow it in Settings to use voice answers."
                return
            }
            self.enabled = true
            UserDefaults.standard.set(true, forKey: "localVoice")
            self.setupMessage = "Ready! Tap the microphone during a question and say one of the choices."
        }
    }

    func stop() {
        operation = UUID()
        worker.stop()
        stopReading()
        preparing = false
        listening = false
        notice = ""
    }

    func say(_ text: String, force: Bool = false, language: String = "en-US") {
        guard !reading else { return }
        stop()
        guard (narration || force), !text.isEmpty else { return }
        let message = AVSpeechUtterance(string: text)
        message.voice = AVSpeechSynthesisVoice(language: language)
        message.rate = 0.43
        message.pitchMultiplier = 1.10
        message.preUtteranceDelay = 0.14
        // Lock before speaking, including the pre-utterance delay.
        let id = ObjectIdentifier(message)
        activeUtterance = id
        reading = true
        speaker.speak(message)
        // Release only if the engine itself reports no speech (e.g. an unavailable voice).
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(700))
            while let self, self.activeUtterance == id {
                if !self.speaker.isSpeaking {
                    self.finishReading(id)
                    return
                }
                try? await Task.sleep(for: .milliseconds(300))
            }
        }
    }

    func listen(for choices: [Answer], language: String = "en-US", practiceWord: String? = nil, onAnswer: @escaping @MainActor (String) -> Void) {
        guard enabled, !micActive, !reading else { return }
        stop()
        let id = operation
        preparing = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 270_000_000)
            guard let self, id == self.operation else { return }
            self.worker.start(choices: choices, language: language) { [weak self] event in
                Task { @MainActor [weak self] in
                    guard let self, id == self.operation else { return }
                    self.preparing = false
                    self.listening = false
                    switch event {
                    case .listening:
                        self.listening = true
                    case .answer(let text):
                        self.operation = UUID()
                        onAnswer(text)
                    case .noMatch:
                        if let practiceWord, language != "en-US" {
                            self.say(practiceWord, language: language)
                        }
                        self.notice = language == "en-US" ? "I missed that. Try again or tap a picture." : "I didn’t recognize that word. Hear it, then try saying it again."
                    case .unavailable:
                        self.notice = "Let’s use the pictures this time!"
                    }
                }
            }
        }
    }
}
