import Foundation

// MARK: - LLM Integration Models
struct LLMRequest {
    let prompt: String
    let context: ConversationContext
    let maxTokens: Int
    let temperature: Double
    let model: String
    
    init(prompt: String, context: ConversationContext, maxTokens: Int = 1000, temperature: Double = 0.7, model: String = "gpt-4") {
        self.prompt = prompt
        self.context = context
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.model = model
    }
}

struct ConversationContext {
    let sessionId: UUID
    let company: Company
    let userIntent: String
    let currentMenuLevel: Int
    let previousInteractions: [Interaction]
    let audioHistory: [AudioRecording]
    
    init(sessionId: UUID, company: Company, userIntent: String, currentMenuLevel: Int, previousInteractions: [Interaction] = [], audioHistory: [AudioRecording] = []) {
        self.sessionId = sessionId
        self.company = company
        self.userIntent = userIntent
        self.currentMenuLevel = currentMenuLevel
        self.previousInteractions = previousInteractions
        self.audioHistory = audioHistory
    }
}

struct Interaction {
    let id: UUID
    let timestamp: Date
    let type: InteractionType
    let input: String
    let output: String
    let confidence: Float
    
    init(type: InteractionType, input: String, output: String, confidence: Float) {
        self.id = UUID()
        self.timestamp = Date()
        self.type = type
        self.input = input
        self.output = output
        self.confidence = confidence
    }
}

enum InteractionType: String, CaseIterable, Codable {
    case menuAnalysis = "Menu Analysis"
    case intentMatching = "Intent Matching"
    case dtmfDecision = "DTMF Decision"
    case errorHandling = "Error Handling"
    case contextUpdate = "Context Update"
}

struct LLMResponse {
    let text: String
    let confidence: Float
    let action: LLMAction
    let reasoning: String
    let timestamp: Date
    
    init(text: String, confidence: Float, action: LLMAction, reasoning: String) {
        self.text = text
        self.confidence = confidence
        self.action = action
        self.reasoning = reasoning
        self.timestamp = Date()
    }
}

enum LLMAction: String, CaseIterable, Codable {
    case pressDigit = "Press Digit"
    case wait = "Wait"
    case retry = "Retry"
    case escalate = "Escalate"
    case endCall = "End Call"
    case requestClarification = "Request Clarification"
}

struct MenuAnalysisResult {
    let detectedOptions: [MenuOption]
    let confidence: Float
    let suggestedAction: LLMAction
    let reasoning: String
    let nextExpectedPrompt: String?
    
    init(detectedOptions: [MenuOption], confidence: Float, suggestedAction: LLMAction, reasoning: String, nextExpectedPrompt: String? = nil) {
        self.detectedOptions = detectedOptions
        self.confidence = confidence
        self.suggestedAction = suggestedAction
        self.reasoning = reasoning
        self.nextExpectedPrompt = nextExpectedPrompt
    }
}

struct IntentMatchingResult {
    let matchedIntent: Intent?
    let confidence: Float
    let suggestedPath: [MenuOption]
    let reasoning: String
    
    init(matchedIntent: Intent?, confidence: Float, suggestedPath: [MenuOption], reasoning: String) {
        self.matchedIntent = matchedIntent
        self.confidence = confidence
        self.suggestedPath = suggestedPath
        self.reasoning = reasoning
    }
}
