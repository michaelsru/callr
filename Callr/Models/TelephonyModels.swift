import Foundation

// MARK: - Telephony Models
struct CallConfiguration {
    let phoneNumber: String
    let callerId: String
    let timeout: TimeInterval
    let retryAttempts: Int
    let audioQuality: AudioQuality
    let recordingEnabled: Bool
    
    init(phoneNumber: String, callerId: String = "", timeout: TimeInterval = 30.0, retryAttempts: Int = 3, audioQuality: AudioQuality = .high, recordingEnabled: Bool = true) {
        self.phoneNumber = phoneNumber
        self.callerId = callerId
        self.timeout = timeout
        self.retryAttempts = retryAttempts
        self.audioQuality = audioQuality
        self.recordingEnabled = recordingEnabled
    }
}

enum AudioQuality: String, CaseIterable, Codable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case ultra = "Ultra"
}

struct CallState {
    let sessionId: UUID
    let status: CallStatus
    let startTime: Date
    var endTime: Date?
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    let phoneNumber: String
    var currentMenuLevel: Int
    var lastActivity: Date
    
    init(sessionId: UUID, phoneNumber: String) {
        self.sessionId = sessionId
        self.status = .initiating
        self.startTime = Date()
        self.phoneNumber = phoneNumber
        self.currentMenuLevel = 0
        self.lastActivity = Date()
    }
}

struct DTMFSequence {
    let id: UUID
    let digits: [String]
    let timing: [TimeInterval]
    let pauseDuration: TimeInterval
    
    init(digits: [String], timing: [TimeInterval] = [], pauseDuration: TimeInterval = 0.5) {
        self.id = UUID()
        self.digits = digits
        self.timing = timing.isEmpty ? Array(repeating: 0.1, count: digits.count) : timing
        self.pauseDuration = pauseDuration
    }
}

struct CallMetrics {
    let sessionId: UUID
    let totalDuration: TimeInterval
    let navigationTime: TimeInterval
    let holdTime: TimeInterval
    let dtmfCommandsSent: Int
    let audioClassifications: Int
    let successfulNavigations: Int
    let failedAttempts: Int
    let averageResponseTime: TimeInterval
    
    init(sessionId: UUID) {
        self.sessionId = sessionId
        self.totalDuration = 0
        self.navigationTime = 0
        self.holdTime = 0
        self.dtmfCommandsSent = 0
        self.audioClassifications = 0
        self.successfulNavigations = 0
        self.failedAttempts = 0
        self.averageResponseTime = 0
    }
}

// MARK: - Multi-line Management
struct CallLine {
    let id: UUID
    let sessionId: UUID
    let phoneNumber: String
    let status: CallStatus
    let priority: Int
    let startTime: Date
    var endTime: Date?
    
    init(sessionId: UUID, phoneNumber: String, priority: Int = 1) {
        self.id = UUID()
        self.sessionId = sessionId
        self.phoneNumber = phoneNumber
        self.status = .initiating
        self.priority = priority
        self.startTime = Date()
    }
}

struct CallQueue {
    let id: UUID
    let name: String
    var activeCalls: [CallLine]
    var waitingCalls: [CallLine]
    let maxConcurrentCalls: Int
    let queueStrategy: QueueStrategy
    
    init(name: String, maxConcurrentCalls: Int = 5, queueStrategy: QueueStrategy = .fifo) {
        self.id = UUID()
        self.name = name
        self.activeCalls = []
        self.waitingCalls = []
        self.maxConcurrentCalls = maxConcurrentCalls
        self.queueStrategy = queueStrategy
    }
}

enum QueueStrategy: String, CaseIterable, Codable {
    case fifo = "First In, First Out"
    case priority = "Priority Based"
    case roundRobin = "Round Robin"
    case shortestJob = "Shortest Job First"
}
