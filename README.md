# JARVIS for macOS

> *"Just a rather very intelligent system."*

![JARVIS Banner](https://img.shields.io/badge/JARVIS-Online-blue?style=for-the-badge&logo=apple)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS-lightgrey.svg)](https://apple.com/macos)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

JARVIS is a fully voice-controlled AI assistant for macOS, designed to feel like the assistant from Iron Man. It combines local wake-word detection, OpenAI's Whisper for transcription, and GPT-4o for intelligent automation. 

Unlike standard voice assistants, JARVIS has deep system integration—it can control Spotify, manage files, run shell commands, and execute complex workflows through natural language.

---

## 🚀 Capabilities

### 🎙️ Voice Interaction
- **Always Listening:** Detects "Hey Jarvis" instantly using local Porcupine processing.
- **Natural Conversation:** Speaks back with a British accent (OpenAI TTS "Fable" or local Piper TTS).
- **Fast Transcription:** Uses OpenAI Whisper (or local models) for accurate speech-to-text.

### ⚡ System Control
- **App Management:** "Open Safari," "Close Terminal," "What apps are running?"
- **Device Control:** "Set volume to 50%," "Turn up brightness," "Toggle dark mode," "Lock screen."
- **Media:** "Play Bohemian Rhapsody," "Pause music," "Play my song."

### 🧠 Intelligent Automation
- **File Operations:** Read, write, and manage files.
- **Web Browsing:** "Search for Python tutorials," "Open GitHub."
- **Productivity:** "What's on my calendar?", "Create a reminder," "Get battery status."
- **Advanced Context:** Understands "my song" preferences and maintains conversation history.

---

## 🛠️ Architecture

JARVIS follows a modular architecture bridging Swift (frontend/OS control) and Python (advanced agents).

```mermaid
graph TD
    User[User Voice] -->|Audio| Porcupine[Wake Word Engine]
    Porcupine -->|Trigger| Recorder[Audio Recorder]
    Recorder -->|WAV Data| Whisper[OpenAI Whisper]
    Whisper -->|Text| Brain[GPT-4o Agent]
    Brain -->|Tool Calls| Automation[Mac Automation Layer]
    Automation -->|AppleScript/Shell| macOS[macOS System]
    Brain -->|Response| TTS[Text-to-Speech]
    TTS -->|Audio| User
```

For a deep dive into the system design, check out [ARCHITECTURE.md](ARCHITECTURE.md).

---

## 📦 Installation

### Prerequisites
- macOS 13.0+ (Ventura or later)
- Xcode 15+
- Python 3.10+ (for backend features)

### Setup

1. **Clone the Repository**
   ```bash
   git clone https://github.com/DivyamJindal/jarvis.git
   cd jarvis
   ```

2. **Configure API Keys**
   JARVIS requires a few API keys to function fully. You can get these from their respective providers:
   - **OpenAI API Key** (for Intelligence/TTS): [platform.openai.com](https://platform.openai.com)
   - **Picovoice Porcupine Key** (for Wake Word): [console.picovoice.ai](https://console.picovoice.ai) (Free tier available)
   - **Gemini API Key** (Optional, for advanced vision): [aistudio.google.com](https://aistudio.google.com)

   Enter these keys in the app's **Settings** menu upon first launch.

3. **Build & Run**
   Open `Jarvis/Jarvis.xcodeproj` in Xcode.
   ```bash
   xcodebuild -scheme Jarvis -configuration Debug
   # Or simply press CMD+R in Xcode
   ```

4. **Permissions** when prompted:
   - **Microphone:** To hear commands.
   - **Accessibility:** To control system UI and global hotkeys (`Cmd+Shift+J`).
   - **Automation:** To control apps like Spotify and Finder.

---

## 🔮 Roadmap

We are actively working on expanding JARVIS's capabilities:

- [ ] **CAD Agent:** Voice-to-3D-model generation using `build123d`.
- [ ] **Browser Agent:** Autonomous web browsing using Playwright.
- [ ] **Visual Context:** "What's on my screen?" analysis using Gemini Vision.
- [ ] **Project Memory:** Persistent context for long-term projects (e.g., "Switch to the robotics project").

See [ROADMAP.md](ROADMAP.md) for detailed plans.

---

## ⚠️ Safety & Privacy

JARVIS is a powerful tool with access to your file system and shell.
- **Local Wake Word:** Audio is never sent to the cloud until the wake word is detected.
- **Sandboxing:** While powerful, execution is limited to the user's permissions.
- **Code Execution:** Be careful when asking JARVIS to run shell commands or delete files.

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

<p align="center">
  Built with ❤️ by Divyam Jindal
</p>
