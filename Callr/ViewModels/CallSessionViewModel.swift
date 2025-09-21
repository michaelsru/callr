import Foundation
import Combine

// MARK: - Call Session ViewModel
@MainActor
class CallSessionViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentSession: CallSession?
    @Published var callStatus: CallStatus = .initiating
    @Published var isCallActive = false
    @Published var currentMenuLevel = 0
    @Published var navigationProgress: [MenuOption] = []
    @Published var lastTranscription = ""
    @Published var lastClassification = ""
    @Published var errorMessage: String?
    @Published var isProcessing = false
    
    // MARK: - Services
    private let audioProcessingService: AudioProcessingService
    private let llmService: LLMService
    private let telephonyService: TelephonyService
    private let audioOverlayService: AudioOverlayService
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private var conversationContext: ConversationContext?
    
    // MARK: - Initialization
    init(
        audioProcessingService: AudioProcessingService,
        llmService: LLMService,
        telephonyService: TelephonyService,
        audioOverlayService: AudioOverlayService
    ) {
        self.audioProcessingService = audioProcessingService
        self.llmService = llmService
        self.telephonyService = telephonyService
        self.audioOverlayService = audioOverlayService
        
        setupBindings()
    }
    
    // MARK: - Public Methods
    func startCall(company: Company, userIntent: String) async {
        do {
            isProcessing = true
            errorMessage = nil
            
            // Create call session
            let session = CallSession(
                company: company,
                userIntent: userIntent,
                phoneNumber: company.phoneNumber
            )
            
            currentSession = session
            callStatus = .initiating
            isCallActive = true
            
            // Setup conversation context
            conversationContext = ConversationContext(
                sessionId: session.id,
                company: company,
                userIntent: userIntent,
                currentMenuLevel: 0
            )
            
            // Start audio processing
            try await audioProcessingService.startSpeechRecognition()
            
            // Initiate call
            let callConfiguration = CallConfiguration(phoneNumber: company.phoneNumber)
            _ = try await telephonyService.initiateCall(to: company.phoneNumber, configuration: callConfiguration)
            
            callStatus = .connecting
            
            // Start audio overlay if configured
            if let overlay = getDefaultOverlay() {
                try await audioOverlayService.startOverlay(overlay)
            }
            
            // Start call monitoring
            await startCallMonitoring()
            
        } catch {
            errorMessage = error.localizedDescription
            callStatus = .failed
            isCallActive = false
        }
        
        isProcessing = false
    }
    
    func endCall() async {
        guard let session = currentSession else { return }
        
        isProcessing = true
        
        // Stop audio processing
        audioProcessingService.stopSpeechRecognition()
        
        // Stop audio overlay
        try? await audioOverlayService.stopOverlay()
        
        // End call
        await telephonyService.endCall(sessionId: session.id)
        
        // Update session
        currentSession?.status = .completed
        currentSession?.endTime = Date()
        
        // Reset state
        currentSession = nil
        callStatus = .completed
        isCallActive = false
        currentMenuLevel = 0
        navigationProgress = []
        conversationContext = nil
        
        isProcessing = false
    }
    
    func sendDTMF(_ digit: String) async {
        guard let session = currentSession else { return }
        
        do {
            let dtmfCommand = DTMFCommand(
                digit: digit,
                menuLevel: currentMenuLevel,
                reason: "User initiated"
            )
            
            let sequence = DTMFSequence(digits: [digit])
            try await telephonyService.sendDTMF(sessionId: session.id, sequence: sequence)
            
            // Update navigation progress
            if let option = findMenuOption(for: digit) {
                navigationProgress.append(option)
            }
            
            currentMenuLevel += 1
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func retryNavigation() async {
        guard let session = currentSession else { return }
        
        isProcessing = true
        
        do {
            // Analyze current audio for menu options
            if let transcription = audioProcessingService.lastRecognitionResult?.text {
                let analysis = try await llmService.analyzeMenuPrompt(transcription, context: conversationContext!)
                
                if let suggestedAction = analysis.detectedOptions.first {
                    await sendDTMF(suggestedAction.digit)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isProcessing = false
    }
    
    // MARK: - Private Methods
    private func setupBindings() {
        // Bind audio processing results
        audioProcessingService.$lastRecognitionResult
            .sink { [weak self] result in
                if let result = result {
                    self?.lastTranscription = result.text
                    self?.processTranscription(result)
                }
            }
            .store(in: &cancellables)
        
        audioProcessingService.$lastClassificationResult
            .sink { [weak self] result in
                if let result = result {
                    self?.lastClassification = result.type.rawValue
                    self?.processAudioClassification(result)
                }
            }
            .store(in: &cancellables)
        
        // Bind LLM processing state
        llmService.$isProcessing
            .sink { [weak self] isProcessing in
                self?.isProcessing = isProcessing
            }
            .store(in: &cancellables)
    }
    
    private func processTranscription(_ result: SpeechRecognitionResult) {
        Task {
            guard let context = conversationContext else { return }
            
            do {
                // Analyze menu prompt
                let analysis = try await llmService.analyzeMenuPrompt(result.text, context: context)
                
                // Make navigation decision
                let decision = try await llmService.makeNavigationDecision(analysis.detectedOptions, context: context)
                
                // Execute decision
                await executeNavigationDecision(decision, options: analysis.detectedOptions)
                
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func processAudioClassification(_ result: AudioClassificationResult) {
        switch result.type {
        case .menuPrompt:
            // Menu prompt detected, start processing
            break
        case .holdMusic:
            // Hold music detected, ensure overlay is playing
            Task {
                if !audioOverlayService.isOverlayActive {
                    if let overlay = getDefaultOverlay() {
                        try? await audioOverlayService.startOverlay(overlay)
                    }
                }
            }
        case .humanVoice:
            // Human voice detected, stop overlay and connect user
            Task {
                try? await audioOverlayService.stopOverlay()
                callStatus = .connected
                // In a real implementation, this would bridge the call to the user
            }
        case .userInput, .backgroundNoise:
            // Handle other audio types
            break
        }
    }
    
    private func executeNavigationDecision(_ decision: LLMResponse, options: [MenuOption]) {
        Task {
            switch decision.action {
            case .pressDigit:
                if let option = options.first {
                    await sendDTMF(option.digit)
                }
            case .wait:
                // Wait for next prompt
                break
            case .retry:
                await retryNavigation()
            case .escalate:
                // Try to reach human
                await sendDTMF("0")
            case .endCall:
                await endCall()
            case .requestClarification:
                // Handle clarification request
                break
            }
        }
    }
    
    private func startCallMonitoring() async {
        // Monitor call status and handle timeouts
        while isCallActive {
            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            
            // Check for call timeout
            if let session = currentSession,
               Date().timeIntervalSince(session.startTime) > 300 { // 5 minutes
                await endCall()
                break
            }
        }
    }
    
    private func findMenuOption(for digit: String) -> MenuOption? {
        guard let context = conversationContext else { return nil }
        
        // Find menu option in current context
        return context.company.menuPatterns.first?.options.first { $0.digit == digit }
    }
    
    private func getDefaultOverlay() -> AudioOverlay? {
        // Return default overlay based on user preferences
        return AudioOverlay(
            name: "Default Music",
            type: .music,
            filePath: "default_music.mp3",
            duration: 180.0
        )
    }
}
