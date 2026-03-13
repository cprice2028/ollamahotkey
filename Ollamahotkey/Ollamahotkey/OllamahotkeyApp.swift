//
//  OllamahotkeyApp.swift
//  Ollamahotkey
//
//  Created by Charlie Price on 3/13/26.
//

import SwiftUI

@main
struct OllamahotkeyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(OllamaService.shared)
        }
    }
}
