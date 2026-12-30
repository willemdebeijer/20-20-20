import Foundation

/// Pure state machine for the 20-20-20 eye-break timer.
public struct BreakTimer: Sendable {
    public enum Phase: Equatable, Sendable {
        case running
        case paused
        case due
    }

    public struct Snapshot: Equatable, Sendable {
        public let phase: Phase
        public let remaining: TimeInterval
        public let total: TimeInterval

        public var remainingFraction: Double {
            guard total > 0 else { return 0 }
            return min(max(remaining / total, 0), 1)
        }

        public var isBreakDue: Bool {
            phase == .due
        }

        public var isPaused: Bool {
            phase == .paused
        }

        public var formattedRemaining: String {
            let totalSeconds = max(0, Int(ceil(remaining)))
            let minutes = totalSeconds / 60
            let seconds = totalSeconds % 60
            return String(format: "%d:%02d", minutes, seconds)
        }

        public var tooltip: String {
            switch phase {
            case .running:
                let minutesLeft = max(1, Int(ceil(remaining / 60)))
                let unit = minutesLeft == 1 ? "min" : "mins"
                return "20-20-20 — \(minutesLeft) \(unit) left"
            case .paused:
                return "20-20-20 — Paused (\(formattedRemaining) left)"
            case .due:
                return "20-20-20 — Look 20 ft away for 20s, then click to restart"
            }
        }
    }

    private enum InternalState: Equatable, Sendable {
        case running(endDate: Date)
        case paused(remaining: TimeInterval)
        case due
    }

    public let interval: TimeInterval

    private var state: InternalState

    public init(
        interval: TimeInterval = 20 * 60,
        now: Date = Date()
    ) {
        let safeInterval = max(1, interval)
        self.interval = safeInterval
        self.state = .running(endDate: now.addingTimeInterval(safeInterval))
    }

    /// Computes a snapshot without mutating internal state.
    public func snapshot(at now: Date = Date()) -> Snapshot {
        switch state {
        case .running(let endDate):
            let remaining = endDate.timeIntervalSince(now)
            if remaining <= 0 {
                return Snapshot(phase: .due, remaining: 0, total: interval)
            }
            return Snapshot(
                phase: .running,
                remaining: min(remaining, interval),
                total: interval
            )
        case .paused(let remaining):
            return Snapshot(
                phase: .paused,
                remaining: min(max(remaining, 0), interval),
                total: interval
            )
        case .due:
            return Snapshot(phase: .due, remaining: 0, total: interval)
        }
    }

    /// Updates internal state if a running timer has reached zero and returns the current snapshot.
    @discardableResult
    public mutating func evaluate(at now: Date = Date()) -> Snapshot {
        if case .running(let endDate) = state, endDate.timeIntervalSince(now) <= 0 {
            state = .due
        }
        return snapshot(at: now)
    }

    /// Immediately resets the countdown to a full interval and starts running.
    @discardableResult
    public mutating func restart(at now: Date = Date()) -> Snapshot {
        state = .running(endDate: now.addingTimeInterval(interval))
        return snapshot(at: now)
    }

    /// Pauses a running timer. Has no effect if already paused or due.
    @discardableResult
    public mutating func pause(at now: Date = Date()) -> Snapshot {
        switch state {
        case .running(let endDate):
            let remaining = endDate.timeIntervalSince(now)
            if remaining <= 0 {
                state = .due
            } else {
                state = .paused(remaining: min(remaining, interval))
            }
        case .paused, .due:
            break
        }
        return snapshot(at: now)
    }

    /// Resumes a paused timer.
    @discardableResult
    public mutating func resume(at now: Date = Date()) -> Snapshot {
        if case .paused(let remaining) = state {
            if remaining <= 0 {
                state = .due
            } else {
                state = .running(endDate: now.addingTimeInterval(remaining))
            }
        }
        return snapshot(at: now)
    }

    /// Returns the delay until the next UI refresh is needed, or `nil` when idle (paused or due).
    public func nextUpdateDelay(at now: Date = Date(), maxStep: TimeInterval = 5.0) -> TimeInterval? {
        let current = snapshot(at: now)
        guard current.phase == .running else { return nil }
        let safeMaxStep = max(0.25, maxStep)
        return min(safeMaxStep, max(0.05, current.remaining))
    }
}
