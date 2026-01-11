import SwiftUI
import AppKit

@main
struct JarvisApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(appDelegate.appState)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    var hudWindowController: HUDWindowController?
    var hotkeyService: HotkeyService?
    var speechService: SpeechRecognitionService?
    var claudeService: ClaudeService?
    var ttsService: TTSService?
    var actionExecutor: ActionExecutor?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupServices()
        setupMenuBarIcon()
        checkPermissions()
    }

    private func setupServices() {
        // Initialize HUD window
        hudWindowController = HUDWindowController(appState: appState)

        // Initialize services
        hotkeyService = HotkeyService { [weak self] in
            self?.toggleHUD()
        }

        speechService = SpeechRecognitionService(appState: appState)
        claudeService = ClaudeService()
        ttsService = TTSService()
        actionExecutor = ActionExecutor(
            browserController: BrowserController(),
            spotifyController: SpotifyController()
        )

        // Set up speech result handler
        speechService?.onFinalResult = { [weak self] transcript in
            self?.processCommand(transcript)
        }

        // Register global hotkey
        hotkeyService?.register()
    }

    private func setupMenuBarIcon() {
        // Menu bar presence for easy access
        if let button = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength).button {
            button.image = NSImage(systemSymbolName: "waveform.circle.fill", accessibilityDescription: "Jarvis")
            button.action = #selector(toggleHUD)
            button.target = self
        }
    }

    private func checkPermissions() {
        PermissionsManager.shared.checkAllPermissions { [weak self] granted in
            if !granted {
                self?.showPermissionsAlert()
            }
        }
    }

    private func showPermissionsAlert() {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Permissions Required"
            alert.informativeText = "JARVIS needs Accessibility and Microphone permissions to function properly. Please grant these in System Preferences."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Open System Preferences")
            alert.addButton(withTitle: "Later")

            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
            }
        }
    }

    @objc func toggleHUD() {
        if appState.isHUDVisible {
            hideHUD()
        } else {
            showHUD()
        }
    }

    private func showHUD() {
        appState.isHUDVisible = true
        appState.currentState = .listening
        hudWindowController?.showWindow(nil)
        hudWindowController?.window?.center()
        speechService?.startListening()
    }

    private func hideHUD() {
        appState.isHUDVisible = false
        appState.currentState = .idle
        hudWindowController?.close()
        speechService?.stopListening()
    }

    private func processCommand(_ transcript: String) {
        guard !transcript.isEmpty else { return }

        appState.currentState = .processing
        appState.currentTranscript = transcript

        Task {
            do {
                // Send to Claude for intent parsing
                let response = try await claudeService?.processCommand(transcript)

                if let response = response {
                    await MainActor.run {
                        appState.currentState = .speaking
                        appState.jarvisResponse = response.response
                    }

                    // Execute the action
                    await actionExecutor?.execute(response.intent, params: response.params)

                    // Speak the response
                    await ttsService?.speak(response.response)

                    // Dismiss after speaking
                    await MainActor.run {
                        hideHUD()
                    }
                }
            } catch {
                await MainActor.run {
                    appState.jarvisResponse = "I apologize, sir. I seem to be experiencing technical difficulties."
                    Task {
                        await ttsService?.speak(appState.jarvisResponse)
                        hideHUD()
                    }
                }
            }
        }
    }
}
