import Foundation

enum JuniorTheme: String, Codable, CaseIterable, Identifiable {
    case solar, paper, lights
    var id: String { rawValue }
    var title: String {
        switch self { case .solar: return "Solar System"; case .paper: return "Paper Planes"; case .lights: return "Light Lab" }
    }
    var symbol: String {
        switch self { case .solar: return "sparkles"; case .paper: return "paperplane.fill"; case .lights: return "lightbulb.fill" }
    }
    var invitation: String {
        switch self {
        case .solar: return "Power up six planets on your space journey."
        case .paper: return "Help six folded planes take flight."
        case .lights: return "Bring six colourful bulbs to life."
        }
    }
    var reward: String {
        switch self { case .solar: return "Planet powered!"; case .paper: return "Ready for take-off!"; case .lights: return "You made it glow!" }
    }
}

enum JuniorSubject: String, Codable, CaseIterable { case spelling, maths
    var title: String { self == .spelling ? "Spelling Rescue" : "Number Defenders" }
}
enum JuniorMathsLevel: Int, Codable, CaseIterable, Identifiable {
    case within10 = 10, within20 = 20
    var id: Int { rawValue }
    var title: String { "Numbers to \(rawValue)" }
}

enum JuniorTask: Codable, Equatable {
    case spelling(word: String, sentence: String)
    case addition(Int, Int)
    case subtraction(Int, Int)

    var subject: JuniorSubject { if case .spelling = self { return .spelling }; return .maths }
    var answer: String {
        switch self {
        case let .spelling(word, _): return word
        case let .addition(a, b): return String(a + b)
        case let .subtraction(a, b): return String(a - b)
        }
    }
    var id: String {
        switch self {
        case let .spelling(word, _): return "spell:\(word)"
        case let .addition(a, b): return "add:\(a):\(b)"
        case let .subtraction(a, b): return "subtract:\(a):\(b)"
        }
    }
    var title: String {
        switch self {
        case .spelling: return "Listen, then spell"
        case let .addition(a, b): return "\(a) + \(b) = ?"
        case let .subtraction(a, b): return "\(a) − \(b) = ?"
        }
    }
    var spokenPrompt: String {
        switch self {
        case let .spelling(word, sentence):
            return sentence.isEmpty ? "Your word is \(word)." : "Your word is \(word). \(sentence) Can you spell \(word)?"
        case let .addition(a, b): return "What’s \(a) plus \(b)?"
        case let .subtraction(a, b): return "What’s \(a) take away \(b)?"
        }
    }
    var firstHint: String {
        switch self {
        case let .spelling(word, _): return "It starts with \(word.prefix(1)). There are \(word.count) letters."
        case let .addition(a, b): return "Start with \(a). Add \(b) more. Count both groups together."
        case let .subtraction(a, b): return "Start with \(a). Take away \(b). Count what is left."
        }
    }
    var reviewLabel: String { subject == .spelling ? answer : title.replacingOccurrences(of: " = ?", with: "") }
    var isValid: Bool {
        switch self {
        case let .spelling(word, sentence):
            return (2...12).contains(word.count) && word.allSatisfy { "abcdefghijklmnopqrstuvwxyz".contains($0) } && sentence.count <= 160
        case let .addition(a, b): return a >= 0 && b >= 0 && a <= 20 && b <= 20 && a + b <= 20
        case let .subtraction(a, b): return (0...20).contains(a) && (0...a).contains(b)
        }
    }
}

struct JuniorAnswer: Codable, Equatable {
    let task: JuniorTask
    let independent: Bool
}

/// Untimed practice. Answers are assessed only on Submit, never letter by letter.
struct JuniorSession: Codable, Identifiable {
    let id: UUID
    let subject: JuniorSubject
    let tasks: [JuniorTask]
    private(set) var answers: [JuniorAnswer] = []
    private(set) var text = ""
    private(set) var hintLevel = 0
    private(set) var mistakes = 0
    private(set) var solved = false

    init(subject: JuniorSubject, tasks: [JuniorTask]) {
        self.id = UUID(); self.subject = subject; self.tasks = tasks
    }
    var isFinished: Bool { answers.count == tasks.count && !tasks.isEmpty }
    var current: JuniorTask? {
        guard !tasks.isEmpty else { return nil }
        let index = solved ? answers.count - 1 : answers.count
        return tasks.indices.contains(index) ? tasks[index] : nil
    }
    var independentCount: Int { answers.filter(\.independent).count }
    var canSubmit: Bool { !solved && !isFinished && !text.isEmpty }
    var hint: String? {
        guard let current, hintLevel > 0 else { return nil }
        return hintLevel == 1 ? current.firstHint : "Let's practise together: \(current.answer)"
    }
    mutating func edit(_ value: String) {
        guard !solved && !isFinished else { return }
        let allowed = subject == .spelling ? "abcdefghijklmnopqrstuvwxyz" : "0123456789"
        text = String(value.lowercased().filter { allowed.contains($0) }.prefix(subject == .spelling ? 12 : 2))
    }
    mutating func showHint() { if !solved && !isFinished { hintLevel = min(2, hintLevel + 1) } }
    @discardableResult mutating func submit() -> Bool {
        guard canSubmit, let current else { return false }
        let correct = subject == .spelling ? text == current.answer : Int(text) == Int(current.answer)
        if correct {
            answers.append(JuniorAnswer(task: current, independent: hintLevel == 0 && mistakes == 0))
            solved = true
        } else { mistakes += 1 }
        return correct
    }
    mutating func next() {
        guard solved && !isFinished else { return }
        text = ""; hintLevel = 0; mistakes = 0; solved = false
    }
    var isValid: Bool {
        guard tasks.count == 6, tasks.allSatisfy({ $0.isValid && $0.subject == subject }),
              answers.count <= tasks.count, (0...2).contains(hintLevel), mistakes >= 0,
              !solved || !answers.isEmpty, answers.count < tasks.count || solved,
              text.count <= (subject == .spelling ? 12 : 2) else { return false }
        return zip(answers, tasks).allSatisfy { $0.task == $1 }
    }
}

struct JuniorPracticeRecord: Codable {
    var label: String
    var independent = 0
    var supported = 0
    var needsPractice = false
}

struct JuniorSummary: Codable, Identifiable {
    let id: UUID
    let subject: JuniorSubject
    let independent: Int
    let supported: Int
}

struct JuniorProgress: Codable {
    var schemaVersion = 1
    var theme: JuniorTheme = .solar
    var mathsLevel: JuniorMathsLevel = .within10
    var customWords: [String] = []
    var records: [String: JuniorPracticeRecord] = [:]
    var recent: [JuniorSummary] = []
    var completedLessons = 0
    var session: JuniorSession?

    mutating func recordCompletion() {
        guard let session, session.isFinished, !recent.contains(where: { $0.id == session.id }) else { return }
        for answer in session.answers {
            var record = records[answer.task.id] ?? JuniorPracticeRecord(label: answer.task.reviewLabel)
            if answer.independent { record.independent += 1 } else { record.supported += 1 }
            record.needsPractice = !answer.independent
            records[answer.task.id] = record
        }
        completedLessons += 1
        recent.insert(JuniorSummary(id: session.id, subject: session.subject,
                                   independent: session.independentCount, supported: session.answers.count - session.independentCount), at: 0)
        recent = Array(recent.prefix(10))
    }
}
