import XCTest
@testable import LetterInvadersCore

final class JuniorLessonTests: XCTestCase {
    func spelling() -> JuniorSession { JuniorContent.lesson(.spelling, progress: JuniorProgress()) }
    func finish(_ session: inout JuniorSession) {
        for _ in 0..<6 where !session.isFinished {
            if session.solved { session.next() }
            session.edit(session.current!.answer)
            session.submit()
        }
    }
    func testSpellingNeedsWholeWordSubmissionAndAllowsCorrections() {
        var session = spelling()
        XCTAssertEqual(session.current?.answer, "sun")
        session.edit("su")
        XCTAssertTrue(session.answers.isEmpty)
        session.edit("SUN")
        XCTAssertTrue(session.submit())
        XCTAssertEqual(session.answers.count, 1)
        XCTAssertTrue(session.answers[0].independent)
        XCTAssertFalse(session.submit())
        session.edit("pod")
        XCTAssertEqual(session.text, "sun")
        session.next()
        XCTAssertEqual(session.text, "")
        XCTAssertEqual(session.current?.answer, "pod")
    }
    func testCluesAndWrongAnswersNeverCountAsIndependent() {
        var session = spelling()
        session.showHint()
        XCTAssertEqual(session.hint, "It starts with s. There are 3 letters.")
        session.edit("sun"); session.submit()
        XCTAssertFalse(session.answers[0].independent)
        session.next()
        session.edit("pot")
        XCTAssertFalse(session.submit())
        XCTAssertEqual(session.answers.count, 1)
        session.edit("pod"); session.submit()
        XCTAssertFalse(session.answers[1].independent)
        session.next(); session.showHint(); session.showHint()
        XCTAssertEqual(session.hint, "Let's practise together: map")
    }
    func testSixQuestionsFinishWithoutTimingOrSpeedScore() {
        var session = spelling()
        finish(&session)
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.independentCount, 6)
        let answers = session.answers
        session.next(); session.showHint(); session.edit("no"); session.submit()
        XCTAssertEqual(session.answers, answers)
        XCTAssertTrue(session.isValid)
    }
    func testMathsKeepsMultiDigitAnswerEditableUntilSubmit() {
        var progress = JuniorProgress(); progress.mathsLevel = .within20
        var session = JuniorContent.lesson(.maths, progress: progress)
        XCTAssertEqual(session.current?.title, "8 + 5 = ?")
        session.edit("1")
        XCTAssertTrue(session.answers.isEmpty)
        session.edit("13")
        XCTAssertTrue(session.submit())
        session.next()
        XCTAssertEqual(session.current?.title, "14 − 6 = ?")
        session.edit("06")
        XCTAssertFalse(session.submit())
        session.edit("08")
        XCTAssertTrue(session.submit())
    }
    func testAllMathsContentStaysInSelectedRangeAndRevisitsSupportedItems() {
        for level in JuniorMathsLevel.allCases {
            var progress = JuniorProgress(); progress.mathsLevel = level
            for _ in 0..<45 {
                var lesson = JuniorContent.lesson(.maths, progress: progress)
                XCTAssertEqual(lesson.tasks.count, 6)
                for task in lesson.tasks {
                    XCTAssertTrue(task.isValid)
                    XCTAssertTrue((0...level.rawValue).contains(Int(task.answer)!))
                    switch task {
                    case let .addition(a, b), let .subtraction(a, b):
                        XCTAssertLessThanOrEqual(a, level.rawValue); XCTAssertLessThanOrEqual(b, level.rawValue)
                    case .spelling: XCTFail("Unexpected spelling task")
                    }
                }
                lesson.showHint()
                let needsReview = lesson.current!.id
                finish(&lesson); progress.session = lesson; progress.recordCompletion()
                let next = JuniorContent.lesson(.maths, progress: progress)
                XCTAssertTrue(next.tasks.prefix(2).contains { $0.id == needsReview })
            }
        }
    }
    func testSchoolWordsValidateBeforeReplacingTheList() throws {
        XCTAssertEqual(try JuniorContent.parseWords(" Ship, CAT\nship\nmap "), ["ship", "cat", "map"])
        XCTAssertEqual(try JuniorContent.parseWords(" \n "), [])
        XCTAssertThrowsError(try JuniorContent.parseWords("two words"))
        XCTAssertThrowsError(try JuniorContent.parseWords("don't"))
        var progress = JuniorProgress(); progress.customWords = ["moon", "plane"]
        let lesson = JuniorContent.lesson(.spelling, progress: progress)
        XCTAssertEqual(lesson.tasks.count, 6)
        XCTAssertTrue(lesson.tasks.allSatisfy { ["moon", "plane"].contains($0.answer) })
    }
    func testProgressRecordsCompletionOnceAndCanRecommendReview() {
        var progress = JuniorProgress()
        var lesson = spelling(); lesson.showHint(); finish(&lesson)
        progress.session = lesson
        progress.recordCompletion(); progress.recordCompletion()
        XCTAssertEqual(progress.completedLessons, 1)
        XCTAssertEqual(progress.recent.first?.independent, 5)
        XCTAssertEqual(progress.recent.first?.supported, 1)
        XCTAssertEqual(progress.records["spell:sun"]?.supported, 1)
        XCTAssertEqual(progress.records["spell:sun"]?.needsPractice, true)
        XCTAssertEqual(JuniorContent.lesson(.spelling, progress: progress).tasks.first?.answer, "sun")
    }
}
