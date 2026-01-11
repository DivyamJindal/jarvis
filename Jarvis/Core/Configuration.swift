import Foundation

// MARK: - Song Configuration Model

/// Configuration for a song mapping
struct SongConfig: Codable, Equatable {
    let track: String
    let artist: String
    let spotifyURI: String?
}

/// Central configuration for the Jarvis assistant
final class JarvisConfiguration {
    static let shared = JarvisConfiguration()

    private init() {
        loadFromUserDefaults()
    }

    // MARK: - Porcupine Wake Word

    /// Picovoice access key (get free key from console.picovoice.ai)
    var porcupineAccessKey: String {
        get { UserDefaults.standard.string(forKey: "porcupineAccessKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "porcupineAccessKey") }
    }

    /// Path to custom wake word model (.ppn file)
    /// If nil, uses built-in "Jarvis" keyword
    var customWakeWordPath: String? {
        get { UserDefaults.standard.string(forKey: "customWakeWordPath") }
        set { UserDefaults.standard.set(newValue, forKey: "customWakeWordPath") }
    }

    /// Wake word sensitivity (0.0 to 1.0, default 0.5)
    var wakeWordSensitivity: Float {
        get { UserDefaults.standard.float(forKey: "wakeWordSensitivity").nonZero ?? 0.5 }
        set { UserDefaults.standard.set(newValue, forKey: "wakeWordSensitivity") }
    }

    // MARK: - Whisper Transcription

    /// Use local Whisper model (true) or OpenAI API (false)
    var useLocalWhisper: Bool {
        get { UserDefaults.standard.bool(forKey: "useLocalWhisper") }
        set { UserDefaults.standard.set(newValue, forKey: "useLocalWhisper") }
    }

    /// Path to Whisper model file (.bin)
    var whisperModelPath: String {
        get {
            if let path = UserDefaults.standard.string(forKey: "whisperModelPath"), !path.isEmpty {
                return path
            }
            // Default: look in app bundle or Documents folder
            if let bundlePath = Bundle.main.path(forResource: "ggml-base.en", ofType: "bin") {
                return bundlePath
            }
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            return documentsPath.appendingPathComponent("Models/ggml-base.en.bin").path
        }
        set { UserDefaults.standard.set(newValue, forKey: "whisperModelPath") }
    }

    // MARK: - OpenAI API

    /// OpenAI API key (for Whisper API fallback and TTS)
    var openAIAPIKey: String {
        get {
            if let key = UserDefaults.standard.string(forKey: "openAIAPIKey"), !key.isEmpty {
                return key
            }
            // Fallback for testing
            return ""
        }
        set { UserDefaults.standard.set(newValue, forKey: "openAIAPIKey") }
    }

    // MARK: - AssemblyAI API

    /// AssemblyAI API key for real-time streaming transcription
    var assemblyAIAPIKey: String {
        get {
            if let key = UserDefaults.standard.string(forKey: "assemblyAIAPIKey"), !key.isEmpty {
                return key
            }
            // Default key for testing
            return ""
        }
        set { UserDefaults.standard.set(newValue, forKey: "assemblyAIAPIKey") }
    }

    // MARK: - Anthropic API (Claude)

    /// Anthropic API key for Claude AI agent
    var anthropicAPIKey: String {
        get {
            if let key = UserDefaults.standard.string(forKey: "anthropicAPIKey"), !key.isEmpty {
                return key
            }
            return ""
        }
        set { UserDefaults.standard.set(newValue, forKey: "anthropicAPIKey") }
    }

    /// Claude model to use (claude-sonnet-4-20250514, claude-opus-4-20250514, etc.)
    var claudeModel: String {
        get { UserDefaults.standard.string(forKey: "claudeModel") ?? "claude-sonnet-4-20250514" }
        set { UserDefaults.standard.set(newValue, forKey: "claudeModel") }
    }

    /// Maximum tokens for Claude responses
    var claudeMaxTokens: Int {
        get {
            let value = UserDefaults.standard.integer(forKey: "claudeMaxTokens")
            return value > 0 ? value : 4096
        }
        set { UserDefaults.standard.set(newValue, forKey: "claudeMaxTokens") }
    }

    // MARK: - Google Gemini API

    /// Google Gemini API key (get from aistudio.google.com)
    var geminiAPIKey: String {
        get { UserDefaults.standard.string(forKey: "geminiAPIKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "geminiAPIKey") }
    }

    /// Use Gemini as primary AI (instead of OpenAI GPT-4o)
    var useGemini: Bool {
        get { UserDefaults.standard.object(forKey: "useGemini") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "useGemini") }
    }

    /// Gemini model to use
    /// Options: gemini-2.0-flash (fast), gemini-2.0-pro (powerful), gemini-1.5-pro
    var geminiModel: String {
        get { UserDefaults.standard.string(forKey: "geminiModel") ?? "gemini-2.0-flash" }
        set { UserDefaults.standard.set(newValue, forKey: "geminiModel") }
    }

    /// Check if Gemini is configured and enabled
    var isGeminiConfigured: Bool {
        return useGemini && !geminiAPIKey.isEmpty
    }

    // MARK: - Gemini Live (Real-time Voice)

    /// Use Gemini Live for real-time voice conversation
    /// When enabled, uses Python backend with WebSocket streaming for ultra-low latency
    var useGeminiLive: Bool {
        get { UserDefaults.standard.object(forKey: "useGeminiLive") as? Bool ?? false }
        set { UserDefaults.standard.set(newValue, forKey: "useGeminiLive") }
    }

    /// Check if Gemini Live is configured and ready
    var isGeminiLiveConfigured: Bool {
        return useGeminiLive && !geminiAPIKey.isEmpty
    }

    /// Use AssemblyAI streaming (true) or OpenAI Whisper (false)
    /// TEMPORARILY DISABLED - using Whisper for reliability
    var useStreamingTranscription: Bool {
        get { return false }  // Force Whisper mode
        set { UserDefaults.standard.set(newValue, forKey: "useStreamingTranscription") }
    }

    // MARK: - Audio Settings

    /// Sample rate for audio capture (16000 Hz is standard for Whisper)
    let audioSampleRate: Double = 16000.0

    /// Number of audio channels (1 = mono)
    let audioChannels: Int = 1

    /// Audio buffer size for wake word detection
    let wakeWordBufferSize: Int = 512

    /// Audio buffer size for transcription
    let transcriptionBufferSize: Int = 4096

    // MARK: - Speech Detection Thresholds

    /// RMS level threshold for detecting speech (0.0 to 1.0)
    /// Set to 0.015 - ambient noise typically reads 0.002-0.005, speech is 0.02+
    var speechThreshold: Float {
        get { UserDefaults.standard.float(forKey: "speechThreshold").nonZero ?? 0.015 }
        set { UserDefaults.standard.set(newValue, forKey: "speechThreshold") }
    }

    /// Duration of silence (seconds) before considering speech ended
    /// Reduced to 1.2s for faster response while avoiding cutting off speech
    var silenceDuration: TimeInterval {
        get {
            let value = UserDefaults.standard.double(forKey: "silenceDuration")
            return value > 0 ? value : 1.2
        }
        set { UserDefaults.standard.set(newValue, forKey: "silenceDuration") }
    }

    /// Maximum recording duration (seconds) - increased to 5 minutes for longer conversations
    var maxRecordingDuration: TimeInterval {
        get {
            let value = UserDefaults.standard.double(forKey: "maxRecordingDuration")
            return value > 0 ? value : 300.0  // 5 minutes default
        }
        set { UserDefaults.standard.set(newValue, forKey: "maxRecordingDuration") }
    }

    /// Minimum recording duration (seconds) before processing
    var minRecordingDuration: TimeInterval {
        get {
            let value = UserDefaults.standard.double(forKey: "minRecordingDuration")
            return value > 0 ? value : 0.5
        }
        set { UserDefaults.standard.set(newValue, forKey: "minRecordingDuration") }
    }

    // MARK: - TTS Settings

    /// Enable text-to-speech responses
    var ttsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "ttsEnabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "ttsEnabled") }
    }

    /// Use Piper TTS with authentic JARVIS voice (local, free)
    /// Falls back to OpenAI TTS if Piper is unavailable
    var usePiperTTS: Bool {
        get { UserDefaults.standard.object(forKey: "usePiperTTS") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "usePiperTTS") }
    }

    /// Path to Piper binary
    var piperBinaryPath: String {
        get { UserDefaults.standard.string(forKey: "piperBinaryPath") ?? "/opt/anaconda3/bin/piper" }
        set { UserDefaults.standard.set(newValue, forKey: "piperBinaryPath") }
    }

    /// Path to JARVIS voice model for Piper
    var piperModelPath: String {
        get {
            if let path = UserDefaults.standard.string(forKey: "piperModelPath"), !path.isEmpty {
                return path
            }
            // Look in app bundle first
            if let bundlePath = Bundle.main.path(forResource: "jarvis-medium", ofType: "onnx") {
                return bundlePath
            }
            // Fallback to Resources folder
            return Bundle.main.bundlePath + "/Contents/Resources/Piper/jarvis-medium.onnx"
        }
        set { UserDefaults.standard.set(newValue, forKey: "piperModelPath") }
    }

    /// OpenAI TTS voice (alloy, echo, fable, onyx, nova, shimmer)
    /// Using "fable" for British accent - more JARVIS-like
    var ttsVoice: String {
        get { UserDefaults.standard.string(forKey: "ttsVoice") ?? "fable" }
        set { UserDefaults.standard.set(newValue, forKey: "ttsVoice") }
    }

    /// OpenAI TTS model (tts-1 or tts-1-hd)
    var ttsModel: String {
        get { UserDefaults.standard.string(forKey: "ttsModel") ?? "tts-1" }
        set { UserDefaults.standard.set(newValue, forKey: "ttsModel") }
    }

    // MARK: - Spotify Settings

    /// Spotify URI for favorite song (default: Back in Black - AC/DC)
    var favoriteSongURI: String {
        get { UserDefaults.standard.string(forKey: "favoriteSongURI") ?? "spotify:track:08mG3Y1vljYA6bvDt4Wqkj" }
        set { UserDefaults.standard.set(newValue, forKey: "favoriteSongURI") }
    }

    // MARK: - Perplexity API (Research)

    /// Perplexity API key for web research
    var perplexityAPIKey: String {
        get { UserDefaults.standard.string(forKey: "perplexityAPIKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "perplexityAPIKey") }
    }

    /// Check if Perplexity is configured
    var isPerplexityConfigured: Bool {
        return !perplexityAPIKey.isEmpty
    }

    // MARK: - Gmail Integration

    /// Google OAuth Client ID (from Google Cloud Console)
    var gmailClientId: String {
        get { UserDefaults.standard.string(forKey: "gmailClientId") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gmailClientId") }
    }

    /// Google OAuth Client Secret (from Google Cloud Console)
    var gmailClientSecret: String {
        get { UserDefaults.standard.string(forKey: "gmailClientSecret") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gmailClientSecret") }
    }

    /// Check if Gmail OAuth is configured
    /// Both Client ID and Client Secret are required for Desktop app credentials
    var isGmailConfigured: Bool {
        return !gmailClientId.isEmpty && !gmailClientSecret.isEmpty
    }

    // MARK: - Supabase Configuration (Memory Sync)

    /// Supabase project URL
    var supabaseURL: String {
        get { UserDefaults.standard.string(forKey: "supabaseURL") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "supabaseURL") }
    }

    /// Supabase anonymous/public key
    var supabaseAnonKey: String {
        get { UserDefaults.standard.string(forKey: "supabaseAnonKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "supabaseAnonKey") }
    }

    /// Enable cloud sync for memories
    var memorySyncEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "memorySyncEnabled") as? Bool ?? false }
        set { UserDefaults.standard.set(newValue, forKey: "memorySyncEnabled") }
    }

    /// Check if Supabase is configured
    var isSupabaseConfigured: Bool {
        return !supabaseURL.isEmpty && !supabaseAnonKey.isEmpty
    }

    // MARK: - Debug Settings

    /// Enable verbose logging
    var debugLoggingEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "debugLoggingEnabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "debugLoggingEnabled") }
    }

    /// Log file path
    var logFilePath: String {
        return "/tmp/jarvis.log"
    }

    // MARK: - Helpers

    private func loadFromUserDefaults() {
        // Initialize defaults if not set
        let defaults: [String: Any] = [
            "wakeWordSensitivity": Float(0.5),
            "useLocalWhisper": true,
            "useStreamingTranscription": true,
            "speechThreshold": Float(0.015),
            "silenceDuration": 2.0,
            "maxRecordingDuration": 30.0,
            "minRecordingDuration": 0.5,
            "ttsEnabled": true,
            "usePiperTTS": true,  // Use authentic JARVIS voice by default
            "ttsVoice": "fable",
            "ttsModel": "tts-1",
            "debugLoggingEnabled": true,
            "useGemini": true,  // Use Gemini as primary AI (more reliable than OpenAI)
            "geminiModel": "gemini-2.0-flash"  // Fast and capable model
        ]
        UserDefaults.standard.register(defaults: defaults)
    }

    /// Check if all required configuration is present
    var isConfigured: Bool {
        // For now, we need at least Porcupine key OR we can fall back to hotkey-only mode
        return !openAIAPIKey.isEmpty
    }

    /// Check if wake word is configured
    var isWakeWordConfigured: Bool {
        return !porcupineAccessKey.isEmpty
    }

    /// Check if local Whisper is available
    var isLocalWhisperAvailable: Bool {
        return FileManager.default.fileExists(atPath: whisperModelPath)
    }
}

// MARK: - Float Extension

private extension Float {
    var nonZero: Float? {
        return self != 0 ? self : nil
    }
}
