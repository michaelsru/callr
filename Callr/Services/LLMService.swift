import Foundation

// MARK: - LLM Service
@MainActor
class LLMService: ObservableObject {
    private let apiKey: String
    private let baseURL: String
    private let session: URLSession
    
    @Published var isProcessing = false
    @Published var lastResponse: LLMResponse?
    @Published var errorMessage: String?
    
    init(apiKey: String, baseURL: String = "https://api.openai.com/v1") {
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.session = URLSession.shared
    }
    
    // MARK: - Menu Analysis
    func analyzeMenuPrompt(_ prompt: String, context: ConversationContext) async throws -> MenuAnalysisResult {
        isProcessing = true
        defer { isProcessing = false }
        
        let systemPrompt = createMenuAnalysisPrompt(context: context)
        let userPrompt = "Analyze this menu prompt: \"\(prompt)\""
        
        let request = LLMRequest(
            prompt: userPrompt,
            context: context,
            maxTokens: 500,
            temperature: 0.3
        )
        
        let response = try await sendRequest(request, systemPrompt: systemPrompt)
        return parseMenuAnalysisResponse(response, context: context)
    }
    
    // MARK: - Intent Matching
    func matchIntent(_ userInput: String, context: ConversationContext) async throws -> IntentMatchingResult {
        isProcessing = true
        defer { isProcessing = false }
        
        let systemPrompt = createIntentMatchingPrompt(context: context)
        let userPrompt = "Match this user input to an intent: \"\(userInput)\""
        
        let request = LLMRequest(
            prompt: userPrompt,
            context: context,
            maxTokens: 300,
            temperature: 0.2
        )
        
        let response = try await sendRequest(request, systemPrompt: systemPrompt)
        return parseIntentMatchingResponse(response, context: context)
    }
    
    // MARK: - Decision Making
    func makeNavigationDecision(_ menuOptions: [MenuOption], context: ConversationContext) async throws -> LLMResponse {
        isProcessing = true
        defer { isProcessing = false }
        
        let systemPrompt = createDecisionMakingPrompt(context: context)
        let optionsText = menuOptions.map { "\($0.digit): \($0.description)" }.joined(separator: "\n")
        let userPrompt = "Given these menu options:\n\(optionsText)\n\nWhat should I do next?"
        
        let request = LLMRequest(
            prompt: userPrompt,
            context: context,
            maxTokens: 200,
            temperature: 0.1
        )
        
        return try await sendRequest(request, systemPrompt: systemPrompt)
    }
    
    // MARK: - Error Handling
    func handleError(_ error: Error, context: ConversationContext) async throws -> LLMResponse {
        isProcessing = true
        defer { isProcessing = false }
        
        let systemPrompt = createErrorHandlingPrompt(context: context)
        let userPrompt = "Handle this error: \(error.localizedDescription)"
        
        let request = LLMRequest(
            prompt: userPrompt,
            context: context,
            maxTokens: 300,
            temperature: 0.5
        )
        
        return try await sendRequest(request, systemPrompt: systemPrompt)
    }
    
    // MARK: - Private Methods
    private func sendRequest(_ request: LLMRequest, systemPrompt: String) async throws -> LLMResponse {
        let url = URL(string: "\(baseURL)/chat/completions")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = ChatCompletionRequest(
            model: request.model,
            messages: [
                ChatMessage(role: "system", content: systemPrompt),
                ChatMessage(role: "user", content: request.prompt)
            ],
            maxTokens: request.maxTokens,
            temperature: request.temperature
        )
        
        urlRequest.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await session.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw LLMServiceError.requestFailed
        }
        
        let chatResponse = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        
        guard let message = chatResponse.choices.first?.message else {
            throw LLMServiceError.invalidResponse
        }
        
        return LLMResponse(
            text: message.content,
            confidence: 0.8, // Would be extracted from response in production
            action: parseAction(from: message.content),
            reasoning: extractReasoning(from: message.content)
        )
    }
    
    private func createMenuAnalysisPrompt(context: ConversationContext) -> String {
        return """
        You are an AI assistant that analyzes phone menu prompts to extract structured options.
        
        Company: \(context.company.name)
        User Intent: \(context.userIntent)
        Current Menu Level: \(context.currentMenuLevel)
        
        Extract menu options from the prompt and identify which option best matches the user's intent.
        Return a JSON response with detected options and suggested action.
        """
    }
    
    private func createIntentMatchingPrompt(context: ConversationContext) -> String {
        return """
        You are an AI assistant that matches user intents to available menu options.
        
        Company: \(context.company.name)
        Available Intents: \(context.company.supportedIntents.map { $0.name }.joined(separator: ", "))
        
        Match the user input to the most appropriate intent and suggest a navigation path.
        """
    }
    
    private func createDecisionMakingPrompt(context: ConversationContext) -> String {
        return """
        You are an AI assistant that makes navigation decisions in phone menus.
        
        Company: \(context.company.name)
        User Intent: \(context.userIntent)
        Current Menu Level: \(context.currentMenuLevel)
        
        Choose the best option based on the user's intent and current context.
        Consider previous interactions and menu patterns.
        """
    }
    
    private func createErrorHandlingPrompt(context: ConversationContext) -> String {
        return """
        You are an AI assistant that handles errors in phone navigation.
        
        Company: \(context.company.name)
        User Intent: \(context.userIntent)
        Current Menu Level: \(context.currentMenuLevel)
        
        Provide a recovery strategy for the given error.
        """
    }
    
    private func parseMenuAnalysisResponse(_ response: LLMResponse, context: ConversationContext) -> MenuAnalysisResult {
        // Parse JSON response to extract menu options
        // This is a simplified implementation - in production, use proper JSON parsing
        let detectedOptions = context.company.menuPatterns.first?.options ?? []
        let suggestedAction = response.action
        let reasoning = response.reasoning
        
        return MenuAnalysisResult(
            detectedOptions: detectedOptions,
            confidence: response.confidence,
            suggestedAction: suggestedAction,
            reasoning: reasoning
        )
    }
    
    private func parseIntentMatchingResponse(_ response: LLMResponse, context: ConversationContext) -> IntentMatchingResult {
        // Parse response to match intent
        let matchedIntent = context.company.supportedIntents.first { intent in
            intent.keywords.contains { keyword in
                response.text.lowercased().contains(keyword.lowercased())
            }
        }
        
        let suggestedPath = matchedIntent?.expectedMenuPath ?? []
        
        return IntentMatchingResult(
            matchedIntent: matchedIntent,
            confidence: response.confidence,
            suggestedPath: suggestedPath,
            reasoning: response.reasoning
        )
    }
    
    private func parseAction(from text: String) -> LLMAction {
        let lowercased = text.lowercased()
        
        if lowercased.contains("press") || lowercased.contains("digit") {
            return .pressDigit
        } else if lowercased.contains("wait") || lowercased.contains("hold") {
            return .wait
        } else if lowercased.contains("retry") || lowercased.contains("try again") {
            return .retry
        } else if lowercased.contains("escalate") || lowercased.contains("human") {
            return .escalate
        } else if lowercased.contains("end") || lowercased.contains("hang up") {
            return .endCall
        } else {
            return .wait
        }
    }
    
    private func extractReasoning(from text: String) -> String {
        // Extract reasoning from response text
        // This is a simplified implementation
        return text
    }
}

// MARK: - API Models
private struct ChatCompletionRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let maxTokens: Int
    let temperature: Double
}

private struct ChatMessage: Codable {
    let role: String
    let content: String
}

private struct ChatCompletionResponse: Codable {
    let choices: [Choice]
}

private struct Choice: Codable {
    let message: ChatMessage
}

// MARK: - LLM Service Errors
enum LLMServiceError: LocalizedError {
    case requestFailed
    case invalidResponse
    case apiKeyMissing
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .requestFailed:
            return "LLM API request failed"
        case .invalidResponse:
            return "Invalid response from LLM API"
        case .apiKeyMissing:
            return "LLM API key is missing"
        case .networkError:
            return "Network error occurred"
        }
    }
}
