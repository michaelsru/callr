import Foundation

// MARK: - Company Models
struct Company: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let phoneNumber: String
    let category: CompanyCategory
    let supportedIntents: [Intent]
    let menuPatterns: [MenuPattern]
    let averageWaitTime: TimeInterval
    let isActive: Bool
    
    init(name: String, phoneNumber: String, category: CompanyCategory, supportedIntents: [Intent], menuPatterns: [MenuPattern] = [], averageWaitTime: TimeInterval = 0) {
        self.id = UUID()
        self.name = name
        self.phoneNumber = phoneNumber
        self.category = category
        self.supportedIntents = supportedIntents
        self.menuPatterns = menuPatterns
        self.averageWaitTime = averageWaitTime
        self.isActive = true
    }
}

enum CompanyCategory: String, CaseIterable, Codable {
    case telecommunications = "Telecommunications"
    case banking = "Banking"
    case insurance = "Insurance"
    case utilities = "Utilities"
    case retail = "Retail"
    case healthcare = "Healthcare"
    case government = "Government"
    case other = "Other"
}

struct Intent: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let description: String
    let keywords: [String]
    let expectedMenuPath: [MenuOption]
    
    init(name: String, description: String, keywords: [String], expectedMenuPath: [MenuOption] = []) {
        self.id = UUID()
        self.name = name
        self.description = description
        self.keywords = keywords
        self.expectedMenuPath = expectedMenuPath
    }
}

struct MenuPattern: Identifiable, Codable {
    let id: UUID
    let level: Int
    let prompt: String
    let options: [MenuOption]
    let audioSignature: AudioSignature?
    
    init(level: Int, prompt: String, options: [MenuOption], audioSignature: AudioSignature? = nil) {
        self.id = UUID()
        self.level = level
        self.prompt = prompt
        self.options = options
        self.audioSignature = audioSignature
    }
}

struct MenuOption: Identifiable, Codable, Hashable {
    let id: UUID
    let digit: String
    let description: String
    let keywords: [String]
    let nextLevel: Int?
    
    init(digit: String, description: String, keywords: [String], nextLevel: Int? = nil) {
        self.id = UUID()
        self.digit = digit
        self.description = description
        self.keywords = keywords
        self.nextLevel = nextLevel
    }
}

struct AudioSignature: Codable {
    let frequency: Double
    let duration: TimeInterval
    let pattern: [Double]
}
