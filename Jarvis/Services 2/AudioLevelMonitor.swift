import Foundation
import AVFoundation

class AudioLevelMonitor {
    private var audioEngine: AVAudioEngine?
    private var updateHandler: ((Float) -> Void)?
    private var levelsHandler: (([Float]) -> Void)?
    private var isMonitoring = false

    private let bufferSize: Int = 32

    func startMonitoring(
        onLevel: @escaping (Float) -> Void,
        onLevels: @escaping ([Float]) -> Void
    ) {
        guard !isMonitoring else { return }

        updateHandler = onLevel
        levelsHandler = onLevels

        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else { return }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.processBuffer(buffer)
        }

        do {
            try audioEngine.start()
            isMonitoring = true
        } catch {
            print("Failed to start audio monitoring: \(error)")
        }
    }

    func stopMonitoring() {
        guard isMonitoring else { return }

        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        isMonitoring = false
    }

    private func processBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)

        // Calculate overall level
        var sum: Float = 0
        for i in 0..<frameLength {
            sum += abs(channelData[i])
        }
        let averageLevel = sum / Float(frameLength)
        let normalizedLevel = min(averageLevel * 15, 1.0) // Boost for visibility

        // Calculate levels for visualization (split into bands)
        var levels: [Float] = []
        let samplesPerBand = frameLength / bufferSize

        for band in 0..<bufferSize {
            let startIndex = band * samplesPerBand
            let endIndex = min(startIndex + samplesPerBand, frameLength)

            var bandSum: Float = 0
            for i in startIndex..<endIndex {
                bandSum += abs(channelData[i])
            }

            let bandAverage = bandSum / Float(endIndex - startIndex)
            let normalizedBand = min(bandAverage * 20, 1.0)
            levels.append(normalizedBand)
        }

        DispatchQueue.main.async { [weak self] in
            self?.updateHandler?(normalizedLevel)
            self?.levelsHandler?(levels)
        }
    }
}
