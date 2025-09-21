import Foundation

// MARK: - App Constants
struct AppConstants {
    // MARK: - API Configuration
    struct API {
        static let openAIBaseURL = "https://api.openai.com/v1"
        static let whisperBaseURL = "https://api.openai.com/v1"
        static let defaultModel = "gpt-4"
        static let maxTokens = 1000
        static let temperature = 0.7
    }
    
    // MARK: - Audio Configuration
    struct Audio {
        static let sampleRate: Double = 44100.0
        static let channels: Int = 1
        static let bitDepth: Int = 16
        static let bufferSize = 1024
        static let vadThreshold: Double = 0.01
        static let noiseThreshold: Double = 0.001
    }
    
    // MARK: - Call Configuration
    struct Call {
        static let defaultTimeout: TimeInterval = 30.0
        static let maxRetryAttempts = 3
        static let maxCallDuration: TimeInterval = 300.0 // 5 minutes
        static let dtmfPauseDuration: TimeInterval = 0.5
        static let maxConcurrentCalls = 5
    }
    
    // MARK: - UI Configuration
    struct UI {
        static let animationDuration: Double = 0.3
        static let cornerRadius: CGFloat = 12.0
        static let shadowRadius: CGFloat = 4.0
        static let padding: CGFloat = 16.0
    }
    
    // MARK: - UserDefaults Keys
    struct UserDefaultsKeys {
        static let savedPlaylists = "SavedPlaylists"
        static let callHistory = "CallHistory"
        static let userPreferences = "UserPreferences"
        static let apiKey = "APIKey"
    }
    
    // MARK: - Notification Names
    struct Notifications {
        static let callStatusChanged = Notification.Name("CallStatusChanged")
        static let audioClassificationChanged = Notification.Name("AudioClassificationChanged")
        static let transcriptionUpdated = Notification.Name("TranscriptionUpdated")
        static let callCompleted = Notification.Name("CallCompleted")
    }
}

// MARK: - Error Messages
struct ErrorMessages {
    static let networkError = "Network connection error. Please check your internet connection."
    static let apiKeyMissing = "API key is missing. Please configure your API key in settings."
    static let permissionDenied = "Permission denied. Please enable required permissions in Settings."
    static let callFailed = "Call failed. Please try again."
    static let audioProcessingFailed = "Audio processing failed. Please check your microphone."
    static let llmProcessingFailed = "AI processing failed. Please try again."
}

// MARK: - Success Messages
struct SuccessMessages {
    static let callConnected = "Call connected successfully"
    static let callCompleted = "Call completed successfully"
    static let audioOverlayStarted = "Audio overlay started"
    static let audioOverlayStopped = "Audio overlay stopped"
    static let playlistSaved = "Playlist saved successfully"
}
