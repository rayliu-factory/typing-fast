import SwiftUI
import AVFoundation

@MainActor final class JuniorModel: ObservableObject {
    @Published private(set) var progress: JuniorProgress
    @Published var inMission = false
    @Published var notice: String?
    @Published var feedback = ""
    private let store: JuniorStore
    private let voice = JuniorVoice()
    var session: JuniorSession? { progress.session }
    var theme: JuniorTheme { progress.theme }

    init() {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let store = JuniorStore(url: directory.appendingPathComponent("JuniorAcademy/progress.json"))
        self.store = store
        self.progress = store.load()
        self.notice = store.notice
    }
    func start(_ subject: JuniorSubject) {
        progress.session = JuniorContent.lesson(subject, progress: progress)
        feedback = ""; inMission = true; save(); speakPrompt()
    }
    func resume() {
        guard session != nil else { return }
        feedback = ""; inMission = true
        if session?.solved == false { speakPrompt() }
    }
    func home() { stopSpeaking(); inMission = false; save() }
    func chooseTheme(_ theme: JuniorTheme) { progress.theme = theme; save() }
    func edit(_ text: String) {
        progress.session?.edit(text)
        feedback = ""
        save()
    }
    func submit() {
        guard session?.canSubmit == true else { return }
        stopSpeaking()
        if progress.session?.submit() == true {
            feedback = theme.reward
            progress.recordCompletion()
            speak(theme.reward)
        } else {
            feedback = "Good try. Listen again or ask for a clue. You can change your answer."
            speak("Good try. You can change your answer, or ask for a clue.")
        }
        save()
    }
    func next() {
        guard let session, session.solved else { return }
        if session.isFinished { home(); return }
        progress.session?.next()
        feedback = ""; save(); speakPrompt()
    }
    func hint() {
        progress.session?.showHint()
        feedback = ""
        save()
        if let hint = session?.hint { speak(hint) }
    }
    func updateSettings(words: String, level: JuniorMathsLevel) throws {
        let words = try JuniorContent.parseWords(words)
        progress.customWords = words
        progress.mathsLevel = level
        save()
    }
    func save() {
        do { try store.save(progress); notice = nil }
        catch { notice = store.notice ?? "Progress could not be saved. Keep the app open and try again." }
    }
    func speakPrompt() { if let task = session?.current { speak(task.spokenPrompt) } }
    func stopSpeaking() { voice.stop() }
    private func speak(_ text: String) { voice.speak(text) }
}

@MainActor private final class JuniorVoice: NSObject, AVSpeechSynthesizerDelegate {
    private let speaker = AVSpeechSynthesizer()
    private let preparation = DispatchQueue(label: "LetterInvaders.speechPreparation", qos: .userInitiated)
    private var request = 0
    private var pending = false
    override init() { super.init(); speaker.delegate = self }
    func stop() {
        request += 1
        pending = false
        speaker.stopSpeaking(at: .immediate)
        preparation.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
    func speak(_ text: String) {
        request += 1
        let expected = request
        pending = true
        speaker.stopSpeaking(at: .immediate)
        // Voice discovery may synchronously contact a system service. Never block
        // the UI or an accessibility action while that service is warming up.
        preparation.async { [weak self] in
            let voice = AVSpeechSynthesisVoice(language: "en-NZ") ?? AVSpeechSynthesisVoice(language: "en-GB")
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
            DispatchQueue.main.async {
                guard let self, self.request == expected else { return }
                self.pending = false
                let utterance = AVSpeechUtterance(string: text)
                utterance.voice = voice
                utterance.rate = 0.42
                self.speaker.speak(utterance)
            }
        }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, !self.pending, !self.speaker.isSpeaking else { return }
            self.preparation.async {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }
}
