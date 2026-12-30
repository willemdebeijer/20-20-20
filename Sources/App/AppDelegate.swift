import AppKit
import TimerCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var breakTimer: BreakTimer
    private var refreshTimer: Timer?
    private var menuCountdownTimer: Timer?
    private var runningActivity: NSObjectProtocol?
    private weak var activeStatusMenuItem: NSMenuItem?
    private weak var activePauseMenuItem: NSMenuItem?
    private let maxStepSeconds: TimeInterval

    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []

    init(intervalSeconds: TimeInterval) {
        self.breakTimer = BreakTimer(interval: intervalSeconds)
        // For the default 20-minute timer this updates every 5 seconds (~0% CPU).
        // For shorter intervals (e.g., via --seconds), scale down so the pie animates smoothly.
        self.maxStepSeconds = max(0.25, min(5.0, intervalSeconds / 120.0))
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        registerSystemActivityObservers()
        updateUIAndSchedule()
    }

    func applicationWillTerminate(_ notification: Notification) {
        refreshTimer?.invalidate()
        refreshTimer = nil
        stopMenuCountdownTimer()
        endRunningActivity()

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            workspaceCenter.removeObserver(observer)
        }
        workspaceObservers.removeAll()

        let distributedCenter = DistributedNotificationCenter.default()
        for observer in distributedObservers {
            distributedCenter.removeObserver(observer)
        }
        distributedObservers.removeAll()
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.autosaveName = "com.local.twenty-twenty-twenty.statusItem"
        guard let button = statusItem.button else { return }

        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
        button.setAccessibilityTitle("20-20-20 Break Timer")
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        let snapshot = breakTimer.evaluate()
        let event = NSApp.currentEvent

        let isRightClick = event?.type == .rightMouseUp
            || (event?.type == .leftMouseUp && (event?.modifierFlags.contains(.control) ?? false))

        // Only a regular left-click when a break is due restarts immediately without a menu.
        if !isRightClick && snapshot.isBreakDue {
            restartTimer()
            return
        }

        showContextMenu(initialSnapshot: snapshot)
    }

    private func statusMenuTitle(for snapshot: BreakTimer.Snapshot) -> String {
        switch snapshot.phase {
        case .running:
            return "\(snapshot.formattedRemaining) remaining"
        case .paused:
            return "Paused — \(snapshot.formattedRemaining) left"
        case .due:
            return "Time for a 20s break"
        }
    }

    private func showContextMenu(initialSnapshot snapshot: BreakTimer.Snapshot) {
        let menu = NSMenu()
        menu.delegate = self

        let statusMenuItem = NSMenuItem(
            title: statusMenuTitle(for: snapshot),
            action: nil,
            keyEquivalent: ""
        )
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        activeStatusMenuItem = statusMenuItem

        menu.addItem(.separator())

        let restartItem = NSMenuItem(
            title: "Restart Timer",
            action: #selector(restartTimerAction),
            keyEquivalent: ""
        )
        restartItem.target = self
        menu.addItem(restartItem)

        switch snapshot.phase {
        case .running:
            let pauseItem = NSMenuItem(
                title: "Pause",
                action: #selector(togglePauseAction),
                keyEquivalent: ""
            )
            pauseItem.target = self
            menu.addItem(pauseItem)
            activePauseMenuItem = pauseItem
        case .paused:
            let resumeItem = NSMenuItem(
                title: "Resume",
                action: #selector(togglePauseAction),
                keyEquivalent: ""
            )
            resumeItem.target = self
            menu.addItem(resumeItem)
            activePauseMenuItem = resumeItem
        case .due:
            activePauseMenuItem = nil
        }

        menu.addItem(.separator())

        if LoginItemManager.isSupported {
            let loginItem = NSMenuItem(
                title: "Start at Login",
                action: #selector(toggleStartAtLoginAction),
                keyEquivalent: ""
            )
            loginItem.target = self
            loginItem.state = LoginItemManager.isEnabled ? .on : .off
            menu.addItem(loginItem)
        }

        let quitItem = NSMenuItem(
            title: "Quit 20-20-20",
            action: #selector(quitAction),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        startMenuCountdownTimer()

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
        stopMenuCountdownTimer()
    }

    func menuDidClose(_ menu: NSMenu) {
        statusItem.menu = nil
        stopMenuCountdownTimer()
    }

    private func startMenuCountdownTimer() {
        stopMenuCountdownTimer()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshOpenMenu()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        menuCountdownTimer = timer
    }

    private func stopMenuCountdownTimer() {
        menuCountdownTimer?.invalidate()
        menuCountdownTimer = nil
        activeStatusMenuItem = nil
        activePauseMenuItem = nil
    }

    private func refreshOpenMenu() {
        let now = Date()
        let snapshot = breakTimer.evaluate(at: now)
        let title = statusMenuTitle(for: snapshot)

        if let item = activeStatusMenuItem, item.title != title {
            item.title = title
        }

        if snapshot.isBreakDue {
            activePauseMenuItem?.isHidden = true
            updateUIAndSchedule()
            stopMenuCountdownTimer()
        }
    }

    // MARK: - Actions

    private func restartTimer() {
        breakTimer.restart()
        updateUIAndSchedule()
    }

    @objc private func restartTimerAction() {
        restartTimer()
    }

    @objc private func togglePauseAction() {
        let current = breakTimer.evaluate()
        if current.isPaused {
            breakTimer.resume()
        } else {
            breakTimer.pause()
        }
        updateUIAndSchedule()
    }

    @objc private func toggleStartAtLoginAction() {
        LoginItemManager.toggle()
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }

    // MARK: - Timer & Rendering

    private func beginRunningActivityIfNeeded() {
        guard runningActivity == nil else { return }
        // Disable App Nap timer throttling while counting down, while still allowing
        // normal macOS idle system and display sleep.
        runningActivity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Keep 20-20-20 menu bar countdown accurate"
        )
    }

    private func endRunningActivity() {
        guard let activity = runningActivity else { return }
        ProcessInfo.processInfo.endActivity(activity)
        runningActivity = nil
    }

    private func updateUIAndSchedule() {
        let now = Date()
        let snapshot = breakTimer.evaluate(at: now)

        if let button = statusItem.button {
            button.image = MenuBarIconRenderer.image(for: snapshot)
            button.toolTip = snapshot.tooltip
            button.setAccessibilityValue(snapshot.tooltip)
        }

        refreshTimer?.invalidate()
        refreshTimer = nil

        guard let delay = breakTimer.nextUpdateDelay(at: now, maxStep: maxStepSeconds) else {
            endRunningActivity()
            return
        }

        beginRunningActivityIfNeeded()

        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateUIAndSchedule()
            }
        }
        timer.tolerance = min(0.5, delay * 0.1)
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    // MARK: - System Wake & Unlock Refresh

    private func registerSystemActivityObservers() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter

        // Re-evaluate and redraw immediately on wake/unlock (never auto-restarts;
        // if the timer expired while asleep it flips to orange and stays orange until clicked).
        let wakeNames: [NSNotification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
        ]
        for name in wakeNames {
            let observer = workspaceCenter.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.updateUIAndSchedule()
                }
            }
            workspaceObservers.append(observer)
        }

        let distributedCenter = DistributedNotificationCenter.default()
        let unlockObserver = distributedCenter.addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: nil
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateUIAndSchedule()
            }
        }
        distributedObservers.append(unlockObserver)
    }
}
