import Foundation
import Testing
@testable import TimerCore

@Suite("BreakTimer")
struct BreakTimerTests {
    @Test("Starts full and counts down smoothly to due")
    func countdownProgression() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var timer = BreakTimer(interval: 1200, now: start)

        let initial = timer.snapshot(at: start)
        #expect(initial.phase == .running)
        #expect(initial.remaining == 1200)
        #expect(initial.remainingFraction == 1.0)
        #expect(initial.formattedRemaining == "20:00")
        #expect(!initial.isBreakDue)

        let fiveMinutes = timer.snapshot(at: start.addingTimeInterval(300))
        #expect(fiveMinutes.phase == .running)
        #expect(fiveMinutes.remaining == 900)
        #expect(fiveMinutes.remainingFraction == 0.75)
        #expect(fiveMinutes.formattedRemaining == "15:00")

        let halfway = timer.snapshot(at: start.addingTimeInterval(600))
        #expect(halfway.remainingFraction == 0.5)

        let due = timer.evaluate(at: start.addingTimeInterval(1200))
        #expect(due.phase == .due)
        #expect(due.remaining == 0)
        #expect(due.remainingFraction == 0)
        #expect(due.isBreakDue)
        #expect(timer.nextUpdateDelay(at: start.addingTimeInterval(1200)) == nil)
    }

    @Test("Restart resets both due and running timers immediately")
    func restartBehavior() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var timer = BreakTimer(interval: 1200, now: start)

        _ = timer.evaluate(at: start.addingTimeInterval(1500))
        #expect(timer.snapshot(at: start.addingTimeInterval(1500)).isBreakDue)

        let clickedAt = start.addingTimeInterval(1525)
        let restarted = timer.restart(at: clickedAt)
        #expect(restarted.phase == .running)
        #expect(restarted.remaining == 1200)
        #expect(restarted.remainingFraction == 1.0)

        // Clicking again mid-countdown also resets back to a full 20 minutes.
        let midClick = clickedAt.addingTimeInterval(400)
        let restartedAgain = timer.restart(at: midClick)
        #expect(restartedAgain.remaining == 1200)
        #expect(restartedAgain.remainingFraction == 1.0)
    }

    @Test("Pause freezes remaining time and resume continues from it")
    func pauseAndResume() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var timer = BreakTimer(interval: 1200, now: start)

        let pausedAt = start.addingTimeInterval(420) // 7 minutes elapsed, 13 left
        let paused = timer.pause(at: pausedAt)
        #expect(paused.phase == .paused)
        #expect(paused.remaining == 780)
        #expect(timer.nextUpdateDelay(at: pausedAt) == nil)

        // Time passing while paused should not reduce remaining time.
        let later = pausedAt.addingTimeInterval(3600)
        let stillPaused = timer.snapshot(at: later)
        #expect(stillPaused.phase == .paused)
        #expect(stillPaused.remaining == 780)

        let resumed = timer.resume(at: later)
        #expect(resumed.phase == .running)
        #expect(resumed.remaining == 780)

        let afterMoreWork = timer.evaluate(at: later.addingTimeInterval(780))
        #expect(afterMoreWork.phase == .due)
    }

    @Test("Stays due indefinitely until explicitly restarted")
    func staysDueUntilRestart() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var timer = BreakTimer(interval: 1200, now: start)

        // Even 12 hours later without clicking, it stays in the due (orange) state.
        let nextMorning = start.addingTimeInterval(12 * 3600)
        let morningSnapshot = timer.evaluate(at: nextMorning)
        #expect(morningSnapshot.phase == .due)
        #expect(morningSnapshot.isBreakDue)
        #expect(morningSnapshot.remaining == 0)
        #expect(timer.nextUpdateDelay(at: nextMorning) == nil)

        // Re-evaluating later still never auto-restarts.
        let later = nextMorning.addingTimeInterval(3600)
        let stillDue = timer.evaluate(at: later)
        #expect(stillDue.phase == .due)
        #expect(stillDue.isBreakDue)

        // Only an explicit restart starts a new countdown.
        let restarted = timer.restart(at: later)
        #expect(restarted.phase == .running)
        #expect(restarted.remaining == 1200)
    }

    @Test("Next update delay caps at maxStep and lands cleanly at zero")
    func nextUpdateDelayScheduling() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let timer = BreakTimer(interval: 1200, now: start)

        #expect(timer.nextUpdateDelay(at: start, maxStep: 5.0) == 5.0)
        #expect(timer.nextUpdateDelay(at: start.addingTimeInterval(1198.5), maxStep: 5.0) == 1.5)
    }
}
