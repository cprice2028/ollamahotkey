import AppKit
import SwiftUI
import HotKey

class AppDelegate: NSObject, NSApplicationDelegate {
    var panel: FloatingPanel?
    var hotKey: HotKey?
    private var chatViewModel = ChatViewModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupPanel()
        setupHotKey()
    }

    private func setupPanel() {
        panel = FloatingPanel()
        let contentView = ChatView()
            .environmentObject(chatViewModel)
            .environmentObject(OllamaService.shared)
        panel?.contentView = NSHostingView(rootView: contentView)
    }

    private func setupHotKey() {
        // Option + Space
        hotKey = HotKey(key: .space, modifiers: [.option])
        hotKey?.keyDownHandler = { [weak self] in
            self?.togglePanel()
        }
    }

    func togglePanel() {
        guard let panel = panel else { return }

        if panel.isVisible {
            panel.close()
        } else {
            if let screen = NSScreen.main {
                let screenFrame = screen.visibleFrame
                let panelWidth: CGFloat = 640
                let panelHeight: CGFloat = 520
                let x = (screenFrame.width - panelWidth) / 2 + screenFrame.minX
                let y = (screenFrame.height - panelHeight) / 2 + screenFrame.minY + 60
                panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: panelHeight), display: true)
            }
            panel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
