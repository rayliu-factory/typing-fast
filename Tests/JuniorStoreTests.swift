import XCTest
@testable import LetterInvadersCore

final class JuniorStoreTests: XCTestCase {
    func url() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        return folder.appendingPathComponent("junior.json")
    }
    func testWordsThemeAndPartialAnswerSurviveRelaunch() throws {
        let url = try url()
        var progress = JuniorProgress()
        progress.theme = .paper; progress.customWords = ["moon", "star"]
        progress.session = JuniorContent.lesson(.spelling, progress: progress)
        progress.session?.edit("moo"); progress.session?.showHint()
        try JuniorStore(url: url).save(progress)
        let restored = JuniorStore(url: url).load()
        XCTAssertEqual(restored.theme, .paper)
        XCTAssertEqual(restored.customWords, ["moon", "star"])
        XCTAssertEqual(restored.session?.text, "moo")
        XCTAssertEqual(restored.session?.hintLevel, 1)
        XCTAssertEqual(restored.session?.id, progress.session?.id)
    }
    func testUnknownSaveVersionIsNotOverwritten() throws {
        let url = try url()
        let data = Data("{\"schemaVersion\":99}".utf8)
        try data.write(to: url)
        let store = JuniorStore(url: url)
        _ = store.load()
        XCTAssertNotNil(store.notice)
        XCTAssertThrowsError(try store.save(JuniorProgress()))
        XCTAssertEqual(try Data(contentsOf: url), data)
    }
    func testCorruptSaveFallsBackAndAcceptsFreshProgress() throws {
        let url = try url(); try Data("broken".utf8).write(to: url)
        let store = JuniorStore(url: url)
        XCTAssertEqual(store.load().completedLessons, 0)
        XCTAssertNotNil(store.notice)
        var progress = JuniorProgress(); progress.theme = .lights
        try store.save(progress)
        XCTAssertEqual(JuniorStore(url: url).load().theme, .lights)
    }
}
