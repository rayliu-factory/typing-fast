import SwiftUI
import AVFoundation

@MainActor final class JuniorModel: ObservableObject {
    @Published private(set) var progress: JuniorProgress
    @Published var inMission = false
    @Published var notice: String?
    @Published var feedback = ""
    @Published private(set) var voiceOptions: [JuniorVoiceOption]?
    var savedVoiceID: String { UserDefaults.standard.string(forKey: Self.voicePreferenceKey) ?? "" }
    private static let voicePreferenceKey = "juniorAcademy.voiceIdentifier"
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
    func updateSettings(words: String, level: JuniorMathsLevel, voiceID: String) throws {
        let words = try JuniorContent.parseWords(words)
        progress.customWords = words
        progress.mathsLevel = level
        save()
        if notice == nil {
            UserDefaults.standard.set(voiceID, forKey: Self.voicePreferenceKey)
        }
    }
    func refreshVoices() {
        voice.refresh { [weak self] options in self?.voiceOptions = options }
    }
    func previewVoice(_ voiceID: String) {
        let sample = JuniorTask.spelling(word: "moon", sentence: "Look up at the moon tonight.")
        voice.speak(sample.spokenPrompt, voiceID: voiceID)
    }
    func save() {
        do { try store.save(progress); notice = nil }
        catch { notice = store.notice ?? "Progress could not be saved. Keep the app open and try again." }
    }
    func speakPrompt() { if let task = session?.current { speak(task.spokenPrompt) } }
    func stopSpeaking() { voice.stop() }
    private func speak(_ text: String) { voice.speak(text, voiceID: savedVoiceID) }
}

struct JuniorVoiceOption: Identifiable {
    let id: String
    let name: String
    let accent: String
    let quality: String
    var label: String { "\(name) · \(accent) · \(quality)" }
}

/// The catalog is shared by previews and gameplay and accessed only on the speech queue.
private final class JuniorVoiceCatalog: @unchecked Sendable {
    private var installed: [AVSpeechSynthesisVoice]?

    func refresh() -> [JuniorVoiceOption] {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            let language = voice.language.lowercased()
            return (language == "en" || language.hasPrefix("en-"))
                && !voice.voiceTraits.contains(.isNoveltyVoice)
                && !voice.voiceTraits.contains(.isPersonalVoice)
        }.sorted(by: preferred)
        installed = voices
        return voices.map { voice in
            let accent = Locale(identifier: "en").localizedString(forIdentifier: voice.language) ?? voice.language
            let quality: String
            switch voice.quality {
            case .premium: quality = "Premium"
            case .enhanced: quality = "Enhanced"
            default: quality = "Standard"
            }
            return JuniorVoiceOption(id: voice.identifier, name: voice.name, accent: accent, quality: quality)
        }
    }

    func voice(for id: String) -> AVSpeechSynthesisVoice? {
        if installed == nil { _ = refresh() }
        return installed?.first { $0.identifier == id } ?? installed?.first
            ?? AVSpeechSynthesisVoice(language: "en-NZ") ?? AVSpeechSynthesisVoice(language: "en-GB")
    }

    private func preferred(_ lhs: AVSpeechSynthesisVoice, _ rhs: AVSpeechSynthesisVoice) -> Bool {
        if lhs.quality != rhs.quality { return lhs.quality.rawValue > rhs.quality.rawValue }
        let accents = ["en-nz", "en-au", "en-gb", "en-ie", "en-us", "en-ca"]
        let left = accents.firstIndex(of: lhs.language.lowercased()) ?? accents.count
        let right = accents.firstIndex(of: rhs.language.lowercased()) ?? accents.count
        if left != right { return left < right }
        if lhs.name != rhs.name { return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending }
        return lhs.identifier < rhs.identifier
    }
}

@MainActor private final class JuniorVoice: NSObject, AVSpeechSynthesizerDelegate {
    private let speaker = AVSpeechSynthesizer()
    private let preparation = DispatchQueue(label: "LetterInvaders.speechPreparation", qos: .userInitiated)
    private let catalog = JuniorVoiceCatalog()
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
    func refresh(_ onLoaded: @escaping @MainActor ([JuniorVoiceOption]) -> Void) {
        preparation.async { [catalog] in
            let options = catalog.refresh()
            DispatchQueue.main.async { onLoaded(options) }
        }
    }
    func speak(_ text: String, voiceID: String) {
        request += 1
        let expected = request
        pending = true
        speaker.stopSpeaking(at: .immediate)
        // Voice discovery may synchronously contact a system service. Never block
        // the UI or an accessibility action while that service is warming up.
        preparation.async { [weak self, catalog] in
            let voice = catalog.voice(for: voiceID)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
            DispatchQueue.main.async {
                guard let self, self.request == expected else { return }
                self.pending = false
                let utterance = AVSpeechUtterance(string: text)
                utterance.voice = voice
                utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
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
