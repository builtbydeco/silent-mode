import AppKit
import SwiftUI
import WidgetKit

// The app has two jobs. Opened by the Control Center control (a
// silentmode:// link) it switches silent mode with no window and then quits.
// Opened by hand it shows one small window with the same switch.

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow?
    private var openedByControl = false
    private var quitTimer: Timer?
    let state = SilentState()
    private let hud = NotchHUD()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Trust.registerIfNeeded()
        // Never come back by itself after a restart, even if the window was
        // open when the Mac shut down.
        NSApp.disableRelaunchOnLogin()
        let launch = Launch.current
        NSLog("Silent Mode launch: %@", launch.rawValue)
        switch launch {
        case .atLogin:
            NSApp.terminate(nil)
        case .byControl:
            // The link follows; if it somehow never does, don't linger.
            openedByControl = true
            quitSoonIfIdle()
        case .byHand:
            // Belt and braces: a link can still arrive just after launch.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [self] in
                if !openedByControl { showWindow() }
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        openedByControl = true
        for url in urls {
            guard let on = SilentModeLink.wantsOn(url) else { continue }
            let was = state.isOn
            state.set(on)
            hud.show(was: was, now: state.isOn)
        }
        quitSoonIfIdle()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) { state.refresh() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func showWindow() {
        quitTimer?.invalidate()
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: ContentView(state: state)))
            w.title = "Silent Mode"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        state.refresh()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// Nothing stays running in the background: with no window open, the app
    /// quits a few seconds after the control last used it.
    private func quitSoonIfIdle() {
        guard window?.isVisible != true else { return }
        quitTimer?.invalidate()
        quitTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            if self?.window?.isVisible != true { NSApp.terminate(nil) }
        }
    }
}

@Observable
final class SilentState {
    private(set) var isOn = SilentMode().isOn

    func refresh() { isOn = SilentMode().isOn }

    func set(_ on: Bool) {
        SilentMode().set(on)
        refresh()
        ControlCenter.shared.reloadControls(ofKind: SilentModeLink.controlKind)
    }
}

struct ContentView: View {
    var state: SilentState

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: state.isOn ? "bell.slash.fill" : "bell.fill")
                .font(.system(size: 56))
                .foregroundStyle(state.isOn ? Color.red : Color.primary)
                .contentTransition(.symbolEffect(.replace))
                .frame(height: 72)

            Toggle("Silent Mode", isOn: Binding(
                get: { state.isOn },
                set: { on in withAnimation { state.set(on) } }
            ))
            .toggleStyle(.switch)
            .controlSize(.large)

            Text(state.isOn ? "Alert sounds are off. Music and banners are not affected."
                            : "Alert sounds are on.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(32)
        .frame(width: 300)
    }
}

let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()
