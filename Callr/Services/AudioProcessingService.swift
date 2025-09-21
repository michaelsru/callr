import Foundation
import AVFoundation
import Speech

// MARK: - Audio Processing Service
@MainActor
class AudioProcessingService: ObservableObject {
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    
    @Published var isListening = false
    @Published var lastRecognitionResult: SpeechRecognitionResult?
    @Published var lastClassificationResult: AudioClassificationResult?
    @Published var lastVADResult: VoiceActivityDetectionResult?
    
    private var audioBuffer: [Float] = []
    private let bufferSize = 1024
    private let sampleRate: Double = 44100.0
    
    init() {
        setupAudioEngine()
    }
    
    // MARK: - Speech Recognition
    func startSpeechRecognition() async throws {
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw AudioProcessingError.speechRecognizerNotAvailable
        }
        
        try await requestSpeechRecognitionPermission()
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw AudioProcessingError.recognitionRequestCreationFailed
        }
        
        recognitionRequest.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            self?.processAudioBuffer(buffer)
        }
        
        audioEngine.prepare()
        try audioEngine.start()
        
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            if let result = result {
                let recognitionResult = SpeechRecognitionResult(
                    text: result.bestTranscription.formattedString,
                    confidence: result.bestTranscription.averageConfidence,
                    timestamp: Date(),
                    duration: 0 // Will be calculated based on audio buffer
                )
                self?.lastRecognitionResult = recognitionResult
            }
            
            if let error = error {
                print("Speech recognition error: \(error)")
            }
        }
        
        isListening = true
    }
    
    func stopSpeechRecognition() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        recognitionTask?.cancel()
        recognitionTask = nil
        
        isListening = false
    }
    
    // MARK: - Audio Classification
    func classifyAudio(_ buffer: AVAudioPCMBuffer) -> AudioClassificationResult {
        let features = extractAudioFeatures(from: buffer)
        let classification = classifyAudioType(features: features)
        
        let result = AudioClassificationResult(
            type: classification.type,
            confidence: classification.confidence,
            timestamp: Date(),
            features: features
        )
        
        lastClassificationResult = result
        return result
    }
    
    // MARK: - Voice Activity Detection
    func detectVoiceActivity(_ buffer: AVAudioPCMBuffer) -> VoiceActivityDetectionResult {
        let energy = calculateEnergy(from: buffer)
        let isVoiceActive = energy > 0.01 // Threshold for voice detection
        let confidence = min(1.0, energy * 10) // Simple confidence calculation
        
        let result = VoiceActivityDetectionResult(
            isVoiceActive: isVoiceActive,
            confidence: Float(confidence),
            timestamp: Date(),
            energy: energy
        )
        
        lastVADResult = result
        return result
    }
    
    // MARK: - Audio Quality Enhancement
    func enhanceAudioQuality(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        // Apply noise reduction, normalization, and filtering
        let enhancedBuffer = applyNoiseReduction(buffer)
        let normalizedBuffer = normalizeAudio(enhancedBuffer)
        return applyHighPassFilter(normalizedBuffer)
    }
    
    // MARK: - Private Methods
    private func setupAudioEngine() {
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        audioEngine.attach(inputNode)
    }
    
    private func requestSpeechRecognitionPermission() async throws {
        let status = SFSpeechRecognizer.authorizationStatus()
        
        switch status {
        case .authorized:
            return
        case .denied, .restricted:
            throw AudioProcessingError.speechRecognitionPermissionDenied
        case .notDetermined:
            let granted = await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status == .authorized)
                }
            }
            if !granted {
                throw AudioProcessingError.speechRecognitionPermissionDenied
            }
        @unknown default:
            throw AudioProcessingError.speechRecognitionPermissionDenied
        }
    }
    
    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        // Convert buffer to float array for processing
        guard let channelData = buffer.floatChannelData else { return }
        let frameCount = Int(buffer.frameLength)
        
        for i in 0..<frameCount {
            audioBuffer.append(channelData[0][i])
        }
        
        // Keep buffer size manageable
        if audioBuffer.count > bufferSize * 10 {
            audioBuffer.removeFirst(bufferSize)
        }
        
        // Process for classification and VAD
        _ = classifyAudio(buffer)
        _ = detectVoiceActivity(buffer)
    }
    
    private func extractAudioFeatures(from buffer: AVAudioPCMBuffer) -> AudioFeatures {
        guard let channelData = buffer.floatChannelData else {
            return AudioFeatures(spectralCentroid: 0, zeroCrossingRate: 0, mfcc: [], energy: 0)
        }
        
        let frameCount = Int(buffer.frameLength)
        let samples = Array(UnsafeBufferPointer(start: channelData[0], count: frameCount))
        
        let energy = calculateEnergy(from: buffer)
        let spectralCentroid = calculateSpectralCentroid(samples: samples)
        let zeroCrossingRate = calculateZeroCrossingRate(samples: samples)
        let mfcc = calculateMFCC(samples: samples)
        let pitch = calculatePitch(samples: samples)
        
        return AudioFeatures(
            spectralCentroid: spectralCentroid,
            zeroCrossingRate: zeroCrossingRate,
            mfcc: mfcc,
            energy: energy,
            pitch: pitch
        )
    }
    
    private func classifyAudioType(features: AudioFeatures) -> (type: AudioType, confidence: Float) {
        // Simple rule-based classification - in production, use ML model
        if features.energy < 0.001 {
            return (.backgroundNoise, 0.9)
        } else if features.spectralCentroid > 2000 && features.zeroCrossingRate > 0.1 {
            return (.menuPrompt, 0.8)
        } else if features.spectralCentroid < 1000 && features.zeroCrossingRate < 0.05 {
            return (.holdMusic, 0.7)
        } else if features.energy > 0.01 {
            return (.humanVoice, 0.8)
        } else {
            return (.userInput, 0.6)
        }
    }
    
    private func calculateEnergy(from buffer: AVAudioPCMBuffer) -> Double {
        guard let channelData = buffer.floatChannelData else { return 0 }
        let frameCount = Int(buffer.frameLength)
        var sum: Float = 0
        
        for i in 0..<frameCount {
            sum += channelData[0][i] * channelData[0][i]
        }
        
        return Double(sum / Float(frameCount))
    }
    
    private func calculateSpectralCentroid(samples: [Float]) -> Double {
        // Simplified spectral centroid calculation
        let fft = performFFT(samples: samples)
        var weightedSum: Double = 0
        var magnitudeSum: Double = 0
        
        for (index, magnitude) in fft.enumerated() {
            let frequency = Double(index) * sampleRate / Double(samples.count)
            weightedSum += frequency * magnitude
            magnitudeSum += magnitude
        }
        
        return magnitudeSum > 0 ? weightedSum / magnitudeSum : 0
    }
    
    private func calculateZeroCrossingRate(samples: [Float]) -> Double {
        var crossings = 0
        for i in 1..<samples.count {
            if (samples[i] >= 0) != (samples[i-1] >= 0) {
                crossings += 1
            }
        }
        return Double(crossings) / Double(samples.count - 1)
    }
    
    private func calculateMFCC(samples: [Float]) -> [Double] {
        // Simplified MFCC calculation - in production, use proper implementation
        let fft = performFFT(samples: samples)
        let melFilters = applyMelFilters(fft: fft)
        return melFilters.map { log(max($0, 1e-10)) }
    }
    
    private func calculatePitch(samples: [Float]) -> Double? {
        // Simplified pitch calculation using autocorrelation
        let autocorrelation = calculateAutocorrelation(samples: samples)
        let maxIndex = autocorrelation.enumerated().max(by: { $0.element < $1.element })?.offset
        
        guard let index = maxIndex, index > 0 else { return nil }
        return sampleRate / Double(index)
    }
    
    private func performFFT(samples: [Float]) -> [Double] {
        // Simplified FFT - in production, use Accelerate framework
        return samples.map { Double($0) }
    }
    
    private func applyMelFilters(fft: [Double]) -> [Double] {
        // Simplified mel filter application
        return fft.prefix(13).map { $0 }
    }
    
    private func calculateAutocorrelation(samples: [Float]) -> [Float] {
        // Simplified autocorrelation calculation
        var result: [Float] = []
        let maxLag = min(samples.count / 2, 1000)
        
        for lag in 0..<maxLag {
            var sum: Float = 0
            for i in 0..<(samples.count - lag) {
                sum += samples[i] * samples[i + lag]
            }
            result.append(sum)
        }
        
        return result
    }
    
    private func applyNoiseReduction(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        // Simplified noise reduction - in production, use proper algorithm
        return buffer
    }
    
    private func normalizeAudio(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        // Simplified normalization - in production, use proper algorithm
        return buffer
    }
    
    private func applyHighPassFilter(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        // Simplified high-pass filter - in production, use proper filter
        return buffer
    }
}

// MARK: - Audio Processing Errors
enum AudioProcessingError: LocalizedError {
    case speechRecognizerNotAvailable
    case recognitionRequestCreationFailed
    case speechRecognitionPermissionDenied
    case audioEngineSetupFailed
    case bufferProcessingFailed
    
    var errorDescription: String? {
        switch self {
        case .speechRecognizerNotAvailable:
            return "Speech recognizer is not available"
        case .recognitionRequestCreationFailed:
            return "Failed to create speech recognition request"
        case .speechRecognitionPermissionDenied:
            return "Speech recognition permission denied"
        case .audioEngineSetupFailed:
            return "Failed to setup audio engine"
        case .bufferProcessingFailed:
            return "Failed to process audio buffer"
        }
    }
}
