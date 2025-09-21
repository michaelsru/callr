import Foundation

// MARK: - Call Session Models
struct CallSession: Identifiable, Codable {
    let id: UUID
    let company: Company
    let userIntent: String
    let phoneNumber: String
    let startTime: Date
    var endTime: Date?
    var status: CallStatus
    var currentMenuLevel: Int
    var navigationPath: [MenuOption]
    var audioRecordings: [AudioRecording]
    var dtmfSequence: [DTMFCommand]
    
    init(company: Company, userIntent: String, phoneNumber: String) {
        self.id = UUID()
        self.company = company
        self.userIntent = userIntent
        self.phoneNumber = phoneNumber
        self.startTime = Date()
        self.status = .initiating
        self.currentMenuLevel = 0
        self.navigationPath = []
        self.audioRecordings = []
        self.dtmfSequence = []
    }
}

enum CallStatus: String, CaseIterable, Codable {
    case initiating = "Initiating"
    case connecting = "Connecting"
    case navigating = "Navigating"
    case onHold = "On Hold"
    case connected = "Connected"
    case failed = "Failed"
    case completed = "Completed"
}

struct AudioRecording: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let duration: TimeInterval
    let audioType: AudioType
    let filePath: String
    let transcription: String?
    
    init(audioType: AudioType, filePath: String, duration: TimeInterval) {
        self.id = UUID()
        self.timestamp = Date()
        self.duration = duration
        self.audioType = audioType
        self.filePath = filePath
        self.transcription = nil
    }
}

enum AudioType: String, CaseIterable, Codable {
    case menuPrompt = "Menu Prompt"
    case holdMusic = "Hold Music"
    case humanVoice = "Human Voice"
    case userInput = "User Input"
    case backgroundNoise = "Background Noise"
}

struct DTMFCommand: Identifiable, Codable {
    let id: UUID
    let digit: String
    let timestamp: Date
    let menuLevel: Int
    let reason: String
    
    init(digit: String, menuLevel: Int, reason: String) {
        self.id = UUID()
        self.digit = digit
        self.timestamp = Date()
        self.menuLevel = menuLevel
        self.reason = reason
    }
}
