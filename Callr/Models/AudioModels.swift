import Foundation
import AVFoundation

// MARK: - Audio Processing Models
struct AudioConfiguration {
    let sampleRate: Double
    let channels: Int
    let bitDepth: Int
    let format: AVAudioFormat
    
    static let standard = AudioConfiguration(
        sampleRate: 44100.0,
        channels: 1,
        bitDepth: 16,
        format: AVAudioFormat(standardFormatWithSampleRate: 44100.0, channels: 1)!
    )
}

struct AudioBuffer {
    let data: Data
    let timestamp: Date
    let duration: TimeInterval
    let sampleRate: Double
    let channels: Int
}

struct SpeechRecognitionResult {
    let text: String
    let confidence: Float
    let timestamp: Date
    let duration: TimeInterval
    let language: String
    
    init(text: String, confidence: Float, timestamp: Date, duration: TimeInterval, language: String = "en-US") {
        self.text = text
        self.confidence = confidence
        self.timestamp = timestamp
        self.duration = duration
        self.language = language
    }
}

struct AudioClassificationResult {
    let type: AudioType
    let confidence: Float
    let timestamp: Date
    let features: AudioFeatures
    
    init(type: AudioType, confidence: Float, timestamp: Date, features: AudioFeatures) {
        self.type = type
        self.confidence = confidence
        self.timestamp = timestamp
        self.features = features
    }
}

struct AudioFeatures {
    let spectralCentroid: Double
    let zeroCrossingRate: Double
    let mfcc: [Double]
    let energy: Double
    let pitch: Double?
    
    init(spectralCentroid: Double, zeroCrossingRate: Double, mfcc: [Double], energy: Double, pitch: Double? = nil) {
        self.spectralCentroid = spectralCentroid
        self.zeroCrossingRate = zeroCrossingRate
        self.mfcc = mfcc
        self.energy = energy
        self.pitch = pitch
    }
}

struct VoiceActivityDetectionResult {
    let isVoiceActive: Bool
    let confidence: Float
    let timestamp: Date
    let energy: Double
    
    init(isVoiceActive: Bool, confidence: Float, timestamp: Date, energy: Double) {
        self.isVoiceActive = isVoiceActive
        self.confidence = confidence
        self.timestamp = timestamp
        self.energy = energy
    }
}

// MARK: - Audio Overlay Models
struct AudioOverlay {
    let id: UUID
    let name: String
    let type: OverlayType
    let filePath: String
    let duration: TimeInterval
    let volume: Float
    let fadeInDuration: TimeInterval
    let fadeOutDuration: TimeInterval
    
    init(name: String, type: OverlayType, filePath: String, duration: TimeInterval, volume: Float = 0.7, fadeInDuration: TimeInterval = 1.0, fadeOutDuration: TimeInterval = 1.0) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.filePath = filePath
        self.duration = duration
        self.volume = volume
        self.fadeInDuration = fadeInDuration
        self.fadeOutDuration = fadeOutDuration
    }
}

enum OverlayType: String, CaseIterable, Codable {
    case music = "Music"
    case podcast = "Podcast"
    case nature = "Nature Sounds"
    case whiteNoise = "White Noise"
    case custom = "Custom"
}

struct Playlist {
    let id: UUID
    let name: String
    let overlays: [AudioOverlay]
    let shuffleMode: Bool
    let repeatMode: RepeatMode
    
    init(name: String, overlays: [AudioOverlay], shuffleMode: Bool = false, repeatMode: RepeatMode = .none) {
        self.id = UUID()
        self.name = name
        self.overlays = overlays
        self.shuffleMode = shuffleMode
        self.repeatMode = repeatMode
    }
}

enum RepeatMode: String, CaseIterable, Codable {
    case none = "None"
    case one = "One"
    case all = "All"
}
