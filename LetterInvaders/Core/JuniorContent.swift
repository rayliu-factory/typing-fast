import Foundation

/// Small curated starter pack; parents can replace it with a school word list.
/// This is practice content, not an age-based placement test.
enum JuniorContent {
    static func starterWords(for theme: JuniorTheme) -> [JuniorTask] {
        let words: [(String, String)]
        switch theme {
        case .solar:
            words = [("sun", "The sun is warm."), ("pod", "The pod opens."),
                     ("map", "Look at the map."), ("ship", "The ship flies past Earth."),
                     ("star", "Look at that bright star."), ("moon", "The moon is bright tonight."),
                     ("rock", "The rover found a rock."), ("dust", "Dust covers the rover."),
                     ("launch", "We will launch the rocket."), ("planet", "Earth is our planet.")]
        case .paper:
            words = [("fan", "The fan makes a breeze."), ("jet", "The jet flew over us."),
                     ("fold", "Fold the paper in half."), ("wing", "The plane has a blue wing."),
                     ("wind", "The wind lifted my kite."), ("glide", "Watch the plane glide."),
                     ("trim", "Trim the edge of the paper."), ("tail", "The plane has a pointed tail."),
                     ("sheet", "Take a sheet of paper."), ("plane", "The paper plane flew far.")]
        case .lights:
            words = [("red", "The red light turned on."), ("dim", "The light grew dim."),
                     ("bulb", "The bulb lit up the room."), ("glow", "The stars glow at night."),
                     ("lamp", "Turn on the lamp."), ("wire", "The wire joins the two parts."),
                     ("flash", "We saw a flash of light."), ("green", "The green light came on."),
                     ("spark", "A tiny spark lit the sky."), ("switch", "Flip the switch to turn it on.")]
        }
        return words.map { .spelling(word: $0.0, sentence: $0.1) }
    }
    enum WordListError: LocalizedError {
        case invalidWord(String), tooMany
        var errorDescription: String? {
            switch self {
            case let .invalidWord(word): return "‘\(word)’ needs 2–12 English letters. Use one word per line or separate words with commas."
            case .tooMany: return "Please use up to 30 words in one list."
            }
        }
    }
    static func parseWords(_ text: String) throws -> [String] {
        let candidates = text.lowercased().components(separatedBy: CharacterSet(charactersIn: ",\n\r"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var words: [String] = []
        for word in candidates {
            guard JuniorTask.spelling(word: word, sentence: "").isValid else { throw WordListError.invalidWord(word) }
            if !words.contains(word) { words.append(word) }
        }
        guard words.count <= 30 else { throw WordListError.tooMany }
        return words
    }
    static func lesson(_ subject: JuniorSubject, progress: JuniorProgress) -> JuniorSession {
        let pool: [JuniorTask]
        if subject == .spelling {
            pool = progress.customWords.isEmpty ? starterWords(for: progress.theme) : progress.customWords.map { .spelling(word: $0, sentence: "") }
        } else {
            let limit = progress.mathsLevel.rawValue
            var sums: [JuniorTask] = limit == 10
                ? [.addition(2, 3), .subtraction(7, 4), .addition(6, 4), .subtraction(9, 5), .addition(3, 4), .subtraction(10, 2)]
                : [.addition(8, 5), .subtraction(14, 6), .addition(9, 7), .subtraction(17, 8), .addition(6, 6), .subtraction(20, 5)]
            for total in 2...limit {
                for part in 0...total {
                    let addition = JuniorTask.addition(part, total - part)
                    let subtraction = JuniorTask.subtraction(total, part)
                    if !sums.contains(addition) { sums.append(addition) }
                    if !sums.contains(subtraction) { sums.append(subtraction) }
                }
            }
            pool = sums
        }
        // Two review items at most, with the rest drawn from the least-practised items.
        // Ties retain authored order so the starter pack begins gently.
        let ranked = pool.enumerated().sorted { a, b in
            let left = progress.records[a.element.id]
            let right = progress.records[b.element.id]
            let leftCount = (left?.independent ?? 0) + (left?.supported ?? 0)
            let rightCount = (right?.independent ?? 0) + (right?.supported ?? 0)
            return leftCount == rightCount ? a.offset < b.offset : leftCount < rightCount
        }.map(\.element)
        let review = Array(ranked.filter { progress.records[$0.id]?.needsPractice == true }.prefix(2))
        var selected = review + ranked.filter { item in !review.contains(where: { $0.id == item.id }) }.prefix(6 - review.count)
        while selected.count < 6 { selected.append(pool[selected.count % pool.count]) }
        return JuniorSession(subject: subject, tasks: Array(selected.prefix(6)))
    }
}
