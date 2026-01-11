import Foundation
import Speech
import AVFoundation

class SpeechRecognitionService: NSObject {
    private let speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let appState: AppState

    var onPartialResult: ((String) -> Void)?
    var onFinalResult: ((String) -> Void)?
    var onAudioLevel: ((Float) -> Void)?

    private var silenceTimer: Timer?
    private var lastSpeechTime: Date?
    private let silenceThreshold: TimeInterval = 1.5 // seconds of silence before finalizing

    init(appState: AppState) {
        self.appState = appState
        self.speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        super.init()

        speechRecognizer?.delegate = self
        requestAuthorization()
    }

    private func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                switch status {
                case .authorized:
                    print("Speech recognition authorized")
                case .denied:
                    print("Speech recognition denied")
                    self?.showAuthorizationAlert()
                case .restricted:
                    print("Speech recognition restricted")
                case .notDetermined:
                    print("Speech recognition not determined")
                @unknown default:
                    break
                }
            }
        }
    }

    private func showAuthorizationAlert() {
        // Alert shown via AppDelegate
    }

    func startListening() {
        // Stop any existing task
        stopListening()

        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            print("Speech recognizer not available")
            return
        }

        do {
            try startRecognition()
        } catch {
            print("Failed to start recognition: \(error)")
        }
    }

    private func startRecognition() throws {
        // Configure audio session
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw NSError(domain: "SpeechService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to create recognition request"])
        }

        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.requiresOnDeviceRecognition = false // Use cloud for better accuracy

        // Configure audio input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // Install tap for audio levels and recognition
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            self?.processAudioLevel(buffer: buffer)
        }

        // Start recognition task
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            var isFinal = false

            if let result = result {
                let transcript = result.bestTranscription.formattedString
                isFinal = result.isFinal

                DispatchQueue.main.async {
                    self.appState.currentTranscript = transcript
                }

                if isFinal {
                    self.onFinalResult?(transcript)
                } else {
                    self.onPartialResult?(transcript)
                    self.lastSpeechTime = Date()
                    self.resetSilenceTimer()
                }
            }

            if error != nil || isFinal {
                self.audioEngine.stop()
                inputNode.removeTap(onBus: 0)
                self.recognitionRequest = nil
                self.recognitionTask = nil
            }
        }

        // Start audio engine
        audioEngine.prepare()
        try audioEngine.start()

        // Start silence detection
        startSilenceDetection()

        print("Started listening...")
    }

    private func processAudioLevel(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frames = buffer.frameLength

        var sum: Float = 0
        for i in 0..<Int(frames) {
            sum += abs(channelData[i])
        }

        let average = sum / Float(frames)
        let normalizedLevel = min(average * 10, 1.0) // Normalize to 0-1

        DispatchQueue.main.async { [weak self] in
            self?.appState.updateAudioLevel(normalizedLevel)
            self?.onAudioLevel?(normalizedLevel)
        }
    }

    private func startSilenceDetection() {
        lastSpeechTime = Date()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkForSilence()
        }
    }

    private func resetSilenceTimer() {
        lastSpeechTime = Date()
    }

    private func checkForSilence() {
        guard let lastSpeech = lastSpeechTime else { return }

        let silenceDuration = Date().timeIntervalSince(lastSpeech)
        if silenceDuration > silenceThreshold && !appState.currentTranscript.isEmpty {
            // User has stopped speaking, finalize
            finalizeRecognition()
        }
    }

    private func finalizeRecognition() {
        silenceTimer?.invalidate()
        silenceTimer = nil

        let transcript = appState.currentTranscript
        if !transcript.isEmpty {
            stopListening()
            onFinalResult?(transcript)
        }
    }

    func stopListening() {
        silenceTimer?.invalidate()
        silenceTimer = nil

        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil

        print("Stopped listening")
    }
}

extension SpeechRecognitionService: SFSpeechRecognizerDelegate {
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        print("Speech recognizer availability: \(available)")
    }
}
