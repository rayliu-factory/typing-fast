import Foundation

/// Academy progress is separate from existing arcade saves and high scores.
final class JuniorStore {
    private let url: URL
    private var canWrite = true
    private(set) var notice: String?
    private struct Header: Decodable { let schemaVersion: Int }
    enum StoreError: Error { case unsupportedVersion }
    init(url: URL) { self.url = url }

    func load() -> JuniorProgress {
        guard FileManager.default.fileExists(atPath: url.path) else { return JuniorProgress() }
        do {
            let data = try Data(contentsOf: url)
            guard try JSONDecoder().decode(Header.self, from: data).schemaVersion == 1 else {
                canWrite = false
                notice = "This Academy save needs a different app version. Existing progress is protected; new progress cannot be saved."
                return JuniorProgress()
            }
            var progress = try JSONDecoder().decode(JuniorProgress.self, from: data)
            guard progress.completedLessons >= 0, progress.customWords.count <= 30,
                  progress.customWords.allSatisfy({ JuniorTask.spelling(word: $0, sentence: "").isValid }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            if let session = progress.session, !session.isValid {
                progress.session = nil
                notice = "The unfinished mission could not be restored. Your other progress is still here."
            }
            return progress
        } catch {
            notice = "Academy progress could not be read. You can start a fresh mission."
            return JuniorProgress()
        }
    }
    func save(_ progress: JuniorProgress) throws {
        guard canWrite else { throw StoreError.unsupportedVersion }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(progress).write(to: url, options: .atomic)
    }
}
