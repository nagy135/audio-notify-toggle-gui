import AppKit
import SwiftUI

private struct AudioToggleCard: View {
    let quit: () -> Void

    var body: some View {
        Button(action: quit) {
            HStack(spacing: 14) {
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(.teal)
                    .frame(width: 42, height: 42)
                    .background(.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Audio Notify Toggle is on")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Click anywhere to stop & quit")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .frame(width: 332, height: 84)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("q", modifiers: [])
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
        .accessibilityLabel("Audio Notify Toggle is on. Turn off audio notifications and quit.")
        .help("Turn off audio notifications and quit Audio Notify Toggle (Q)")
    }
}

private final class AudioTogglePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let marker = Process()
    private let lifetime = Pipe()
    private var panel: NSPanel?
    private var isQuitting = false
    private let markerPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".cache/audio-notify-toggle-enabled").path

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMenu()
        guard let helper = Bundle.main.url(forAuxiliaryExecutable: "ToggleMarker") else {
            showError("The marker helper is missing. Rebuild the app and try again.")
            return
        }
        let ready = Pipe()
        marker.executableURL = helper
        marker.arguments = [markerPath]
        marker.standardInput = lifetime
        marker.standardOutput = ready
        do {
            try marker.run()
            guard ready.fileHandleForReading.readData(ofLength: 1) == Data([1]) else {
                showError("Could not enable notifications. Check for another instance or a problem writing to ~/.cache.")
                return
            }
        } catch {
            showError(error.localizedDescription)
            return
        }
        marker.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                guard let self, !self.isQuitting else { return }
                // If the helper itself crashed, clean up only an unclaimed marker.
                let fd = open(self.markerPath, O_WRONLY | O_NOFOLLOW | O_EXLOCK | O_NONBLOCK)
                if fd >= 0 {
                    unlink(self.markerPath)
                    close(fd)
                }
                self.panel?.orderOut(nil)
                self.showError("The marker helper stopped. Relaunch Audio Notify Toggle to enable notifications.")
            }
        }

        let panel = AudioTogglePanel(
            contentRect: NSRect(x: 0, y: 0, width: 332, height: 84),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.title = "Audio Notify Toggle — On"
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: AudioToggleCard {
            NSApp.terminate(nil)
        })
        self.panel = panel
        positionPanel()
        panel.orderFrontRegardless()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(positionPanel),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(positionPanel), name: name, object: nil
            )
        }
    }

    @objc private func positionPanel() {
        guard let panel, let screen = NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        // Leave the top slot free while Caffeinate is running.
        let hasCaffeinate = !NSRunningApplication.runningApplications(
            withBundleIdentifier: "local.caffeinate-gui.app"
        ).isEmpty
        let offset = hasCaffeinate ? panel.frame.height + 12 : 0
        panel.setFrameOrigin(NSPoint(
            x: visible.maxX - panel.frame.width - 16,
            y: visible.maxY - panel.frame.height - 16 - offset
        ))
    }

    private func installMenu() {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Audio Notify Toggle", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        menu.addItem(appItem)
        NSApp.mainMenu = menu
    }

    private func showError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Audio Notify Toggle stopped"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Quit")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
        NSApp.terminate(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel?.orderFrontRegardless()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        isQuitting = true
        lifetime.fileHandleForWriting.closeFile()
        if marker.isRunning {
            marker.waitUntilExit()
        }
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
