# OllamaBar

A macOS menubar app that lets you chat with your local Ollama LLM using **Option + Space**.

## Features
- ⌥ + Space hotkey to toggle the chat panel
- Streams responses in real time
- Switch between models instantly
- Runs silently in the background (no dock icon)
- Auto-connects to your Ollama server

## Setup

### 1. Create a new Xcode project
- Open Xcode → New Project → macOS → App
- Name it `OllamaBar`
- Set Interface: SwiftUI, Language: Swift

### 2. Add the HotKey package
- In Xcode: File → Add Package Dependencies
- Enter URL: `https://github.com/soffes/HotKey`
- Add to your target

### 3. Replace the generated files
Copy all `.swift` files from this folder into your Xcode project,
replacing the generated `ContentView.swift` and `[AppName]App.swift`.

### 4. Update Info.plist
- In your target's Info tab, add:
  - Key: `Application is agent (UIElement)` → Value: `YES`
  - Key: `App Transport Security Settings` → add `Allow Local Networking` = YES

Or replace the Info.plist entirely with the one provided.

### 5. Set your server IP
The default is `http://192.168.4.69:11434` — you can change this in
Settings (gear icon in the app) after launching.

### 6. Build & Run
- ⌘R to run
- The app won't appear in the dock
- Press ⌥Space anywhere to open the chat panel

## Usage
- **⌥ Space** — show/hide the panel
- **Enter** — send message
- **Shift + Enter** — new line
- **⌘ + Enter** — also sends
- Click the model name at the top to switch models
- Click trash icon to clear conversation
- Click gear icon to change server URL

## File Overview
- `OllamaBarApp.swift` — app entry point
- `AppDelegate.swift` — hotkey setup and panel management
- `FloatingPanel.swift` — NSPanel subclass for the floating window
- `OllamaService.swift` — Ollama API client with streaming
- `ChatViewModel.swift` — chat state management
- `ChatView.swift` — main chat UI
- `SettingsView.swift` — settings panel
