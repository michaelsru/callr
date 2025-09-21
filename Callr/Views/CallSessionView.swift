import SwiftUI

// MARK: - Call Session View
struct CallSessionView: View {
    @EnvironmentObject var appViewModel: CallrAppViewModel
    @StateObject private var viewModel: CallSessionViewModel
    
    init() {
        // Initialize with mock services for preview
        let audioService = AudioProcessingService()
        let llmService = LLMService(apiKey: "mock-key")
        let telephonyService = TelephonyService()
        let overlayService = AudioOverlayService()
        
        self._viewModel = StateObject(wrappedValue: CallSessionViewModel(
            audioProcessingService: audioService,
            llmService: llmService,
            telephonyService: telephonyService,
            audioOverlayService: overlayService
        ))
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if let session = viewModel.currentSession {
                    CallActiveView(session: session, viewModel: viewModel)
                } else {
                    CallInactiveView()
                }
            }
            .navigationTitle("Call Session")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Call Active View
struct CallActiveView: View {
    let session: CallSession
    @ObservedObject var viewModel: CallSessionViewModel
    
    var body: some View {
        VStack(spacing: 24) {
            // Call Status Header
            CallStatusHeader(
                company: session.company,
                status: viewModel.callStatus,
                duration: session.startTime.timeIntervalSinceNow * -1
            )
            
            // Navigation Progress
            if !viewModel.navigationProgress.isEmpty {
                NavigationProgressView(progress: viewModel.navigationProgress)
            }
            
            // Audio Processing Status
            AudioProcessingStatusView(
                transcription: viewModel.lastTranscription,
                classification: viewModel.lastClassification,
                isProcessing: viewModel.isProcessing
            )
            
            // Call Controls
            CallControlsView(
                callStatus: viewModel.callStatus,
                isProcessing: viewModel.isProcessing,
                onEndCall: {
                    Task {
                        await viewModel.endCall()
                    }
                },
                onRetry: {
                    Task {
                        await viewModel.retryNavigation()
                    }
                }
            )
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Call Inactive View
struct CallInactiveView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "phone")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Active Call")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Select a company to start a call")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Call Status Header
struct CallStatusHeader: View {
    let company: Company
    let status: CallStatus
    let duration: TimeInterval
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(company.name)
                        .font(.headline)
                    
                    Text(company.phoneNumber)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    StatusBadge(status: status)
                    
                    Text(formatDuration(duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress Bar
            ProgressView(value: progressValue, total: 1.0)
                .progressViewStyle(LinearProgressViewStyle(tint: statusColor))
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
    
    private var progressValue: Double {
        switch status {
        case .initiating: return 0.2
        case .connecting: return 0.4
        case .navigating: return 0.6
        case .onHold: return 0.8
        case .connected: return 1.0
        case .failed, .completed: return 0.0
        }
    }
    
    private var statusColor: Color {
        switch status {
        case .initiating, .connecting: return .blue
        case .navigating: return .orange
        case .onHold: return .yellow
        case .connected: return .green
        case .failed: return .red
        case .completed: return .gray
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: CallStatus
    
    var body: some View {
        Text(status.rawValue)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(statusColor)
            )
            .foregroundColor(.white)
    }
    
    private var statusColor: Color {
        switch status {
        case .initiating, .connecting: return .blue
        case .navigating: return .orange
        case .onHold: return .yellow
        case .connected: return .green
        case .failed: return .red
        case .completed: return .gray
        }
    }
}

// MARK: - Navigation Progress View
struct NavigationProgressView: View {
    let progress: [MenuOption]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Navigation Progress")
                .font(.headline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(progress.enumerated()), id: \.offset) { index, option in
                        HStack(spacing: 4) {
                            Text(option.digit)
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(4)
                                .background(Circle().fill(Color.accentColor))
                                .foregroundColor(.white)
                            
                            Text(option.description)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.systemGray6))
                        )
                    }
                }
                .padding(.horizontal, 1)
            }
        }
    }
}

// MARK: - Audio Processing Status View
struct AudioProcessingStatusView: View {
    let transcription: String
    let classification: String
    let isProcessing: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Audio Processing")
                .font(.headline)
            
            if isProcessing {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Processing audio...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if !transcription.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Transcription:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Text(transcription)
                        .font(.caption)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.systemGray6))
                        )
                }
            }
            
            if !classification.isEmpty {
                HStack {
                    Text("Classification:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Text(classification)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.accentColor.opacity(0.2))
                        )
                        .foregroundColor(.accentColor)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
}

// MARK: - Call Controls View
struct CallControlsView: View {
    let callStatus: CallStatus
    let isProcessing: Bool
    let onEndCall: () -> Void
    let onRetry: () -> Void
    
    var body: some View {
        HStack(spacing: 20) {
            // Retry Button
            Button(action: onRetry) {
                Image(systemName: "arrow.clockwise")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color.orange))
            }
            .disabled(isProcessing || callStatus == .connected)
            
            // End Call Button
            Button(action: onEndCall) {
                Image(systemName: "phone.down")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Color.red))
            }
            .disabled(isProcessing)
        }
    }
}

#Preview {
    CallSessionView()
        .environmentObject(CallrAppViewModel())
}
