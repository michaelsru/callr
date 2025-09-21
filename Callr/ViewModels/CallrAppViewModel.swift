import Foundation
import Combine

// MARK: - Main App ViewModel
@MainActor
class CallrAppViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentView: AppView = .companySelection
    @Published var isInitialized = false
    @Published var errorMessage: String?
    
    // MARK: - Child ViewModels
    @Published var companySelectionViewModel: CompanySelectionViewModel
    @Published var callSessionViewModel: CallSessionViewModel
    @Published var audioOverlayViewModel: AudioOverlayViewModel
    
    // MARK: - Services
    private let audioProcessingService: AudioProcessingService
    private let llmService: LLMService
    private let telephonyService: TelephonyService
    private let audioOverlayService: AudioOverlayService
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    init() {
        // Initialize services
        self.audioProcessingService = AudioProcessingService()
        self.llmService = LLMService(apiKey: "your-api-key-here") // Replace with actual API key
        self.telephonyService = TelephonyService()
        self.audioOverlayService = AudioOverlayService()
        
        // Initialize view models
        self.companySelectionViewModel = CompanySelectionViewModel()
        self.callSessionViewModel = CallSessionViewModel(
            audioProcessingService: audioProcessingService,
            llmService: llmService,
            telephonyService: telephonyService,
            audioOverlayService: audioOverlayService
        )
        self.audioOverlayViewModel = AudioOverlayViewModel(audioOverlayService: audioOverlayService)
        
        setupBindings()
        initializeApp()
    }
    
    // MARK: - Public Methods
    func startCall(company: Company, userIntent: String) async {
        do {
            // Validate selection
            guard !userIntent.isEmpty else {
                errorMessage = "Please enter your intent"
                return
            }
            
            // Switch to call view
            currentView = .callSession
            
            // Start the call
            await callSessionViewModel.startCall(company: company, userIntent: userIntent)
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func endCall() async {
        await callSessionViewModel.endCall()
        currentView = .companySelection
    }
    
    func showAudioOverlaySettings() {
        currentView = .audioOverlay
    }
    
    func showCallHistory() {
        currentView = .callHistory
    }
    
    func goBackToCompanySelection() {
        currentView = .companySelection
    }
    
    func clearError() {
        errorMessage = nil
    }
    
    // MARK: - Private Methods
    private func setupBindings() {
        // Bind call session state
        callSessionViewModel.$callStatus
            .sink { [weak self] status in
                if status == .completed || status == .failed {
                    // Auto-return to company selection after call ends
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self?.currentView = .companySelection
                    }
                }
            }
            .store(in: &cancellables)
        
        // Bind error messages
        callSessionViewModel.$errorMessage
            .sink { [weak self] error in
                self?.errorMessage = error
            }
            .store(in: &cancellables)
        
        audioOverlayViewModel.$errorMessage
            .sink { [weak self] error in
                self?.errorMessage = error
            }
            .store(in: &cancellables)
    }
    
    private func initializeApp() {
        Task {
            // Perform any necessary initialization
            // Check permissions, load configuration, etc.
            
            await MainActor.run {
                isInitialized = true
            }
        }
    }
}

// MARK: - App Views
enum AppView: String, CaseIterable {
    case companySelection = "Company Selection"
    case callSession = "Call Session"
    case audioOverlay = "Audio Overlay"
    case callHistory = "Call History"
    case settings = "Settings"
}
