import Foundation
import AVFoundation

class TTSService: NSObject {
    private let synthesizer = AVSpeechSynthesizer()
    private var completion: (() -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { [weak self] in
                guard let self = self else {
                    continuation.resume()
                    return
                }

                // Stop any ongoing speech
                if self.synthesizer.isSpeaking {
                    self.synthesizer.stopSpeaking(at: .immediate)
                }

                let utterance = AVSpeechUtterance(string: text)

                // Configure for a JARVIS-like voice
                utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95 // Slightly slower
                utterance.pitchMultiplier = 0.9 // Slightly lower pitch
                utterance.volume = 1.0
                utterance.preUtteranceDelay = 0.1
                utterance.postUtteranceDelay = 0.1

                // Try to find a good British male voice
                if let voice = self.findBestVoice() {
                    utterance.voice = voice
                }

                self.completion = {
                    continuation.resume()
                }

                self.synthesizer.speak(utterance)
            }
        }
    }

    private func findBestVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()

        // Priority list of voice identifiers (British English male voices preferred)
        let preferredVoices = [
            "com.apple.voice.enhanced.en-GB.Daniel",    // Daniel (enhanced) - British
            "com.apple.voice.premium.en-GB.Daniel",      // Daniel (premium)
            "com.apple.ttsbundle.Daniel-compact",        // Daniel (compact)
            "com.apple.voice.enhanced.en-GB.Malcolm",    // Malcolm
            "com.apple.voice.enhanced.en-US.Alex",       // Alex (US but good quality)
            "com.apple.voice.premium.en-US.Alex"
        ]

        // Try preferred voices first
        for preferredId in preferredVoices {
            if let voice = voices.first(where: { $0.identifier.contains(preferredId.components(separatedBy: ".").last ?? "") && $0.identifier.contains("Daniel") }) {
                return voice
            }
        }

        // Fallback: Find any enhanced British voice
        if let britishVoice = voices.first(where: {
            $0.language.hasPrefix("en-GB") &&
            ($0.identifier.contains("enhanced") || $0.identifier.contains("premium"))
        }) {
            return britishVoice
        }

        // Fallback: Any British voice
        if let britishVoice = voices.first(where: { $0.language.hasPrefix("en-GB") }) {
            return britishVoice
        }

        // Final fallback: Default English voice
        return AVSpeechSynthesisVoice(language: "en-US")
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    func listAvailableVoices() {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        let englishVoices = voices.filter { $0.language.hasPrefix("en") }

        print("Available English voices:")
        for voice in englishVoices {
            print("- \(voice.name) [\(voice.language)] - \(voice.identifier)")
        }
    }
}

extension TTSService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        completion?()
        completion = nil
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        completion?()
        completion = nil
    }
}
