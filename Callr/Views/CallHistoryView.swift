import SwiftUI

// MARK: - Call History View
struct CallHistoryView: View {
    @EnvironmentObject var appViewModel: CallrAppViewModel
    @State private var callHistory: [CallSession] = []
    @State private var selectedFilter: CallStatus?
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter and Search
                VStack(spacing: 12) {
                    // Search Bar
                    SearchBar(text: $searchText)
                        .padding(.horizontal)
                    
                    // Status Filter
                    StatusFilterView(selectedFilter: $selectedFilter)
                        .padding(.horizontal)
                }
                .padding(.vertical, 8)
                
                // Call History List
                if callHistory.isEmpty {
                    EmptyHistoryView()
                } else {
                    CallHistoryListView(
                        calls: filteredCalls,
                        onCallSelected: { call in
                            // Handle call selection
                        }
                    )
                }
            }
            .navigationTitle("Call History")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                loadCallHistory()
            }
        }
    }
    
    private var filteredCalls: [CallSession] {
        var calls = callHistory
        
        // Filter by status
        if let filter = selectedFilter {
            calls = calls.filter { $0.status == filter }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            calls = calls.filter { call in
                call.company.name.localizedCaseInsensitiveContains(searchText) ||
                call.userIntent.localizedCaseInsensitiveContains(searchText) ||
                call.phoneNumber.contains(searchText)
            }
        }
        
        // Sort by date (most recent first)
        return calls.sorted { $0.startTime > $1.startTime }
    }
    
    private func loadCallHistory() {
        // Load call history from UserDefaults or Core Data
        // This is a simplified implementation with sample data
        callHistory = createSampleCallHistory()
    }
    
    private func createSampleCallHistory() -> [CallSession] {
        let companies = [
            Company(name: "Verizon Wireless", phoneNumber: "1-800-922-0204", category: .telecommunications, supportedIntents: []),
            Company(name: "Bank of America", phoneNumber: "1-800-432-1000", category: .banking, supportedIntents: []),
            Company(name: "Comcast", phoneNumber: "1-800-934-6489", category: .utilities, supportedIntents: [])
        ]
        
        return [
            CallSession(
                company: companies[0],
                userIntent: "Cancel service",
                phoneNumber: companies[0].phoneNumber
            ),
            CallSession(
                company: companies[1],
                userIntent: "Check account balance",
                phoneNumber: companies[1].phoneNumber
            ),
            CallSession(
                company: companies[2],
                userIntent: "Report service outage",
                phoneNumber: companies[2].phoneNumber
            )
        ]
    }
}

// MARK: - Status Filter View
struct StatusFilterView: View {
    @Binding var selectedFilter: CallStatus?
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                StatusFilterButton(
                    title: "All",
                    isSelected: selectedFilter == nil
                ) {
                    selectedFilter = nil
                }
                
                ForEach(CallStatus.allCases, id: \.self) { status in
                    StatusFilterButton(
                        title: status.rawValue,
                        isSelected: selectedFilter == status
                    ) {
                        selectedFilter = status
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Status Filter Button
struct StatusFilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isSelected ? Color.accentColor : Color(.systemGray5))
                )
                .foregroundColor(isSelected ? .white : .primary)
        }
    }
}

// MARK: - Call History List View
struct CallHistoryListView: View {
    let calls: [CallSession]
    let onCallSelected: (CallSession) -> Void
    
    var body: some View {
        List(calls) { call in
            CallHistoryRowView(call: call) {
                onCallSelected(call)
            }
        }
        .listStyle(PlainListStyle())
    }
}

// MARK: - Call History Row View
struct CallHistoryRowView: View {
    let call: CallSession
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Company Icon
                VStack {
                    Image(systemName: iconForCategory(call.company.category))
                        .font(.title2)
                        .foregroundColor(.accentColor)
                }
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(Color.accentColor.opacity(0.1))
                )
                
                // Call Details
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(call.company.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        StatusBadge(status: call.status)
                    }
                    
                    Text(call.userIntent)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    
                    HStack {
                        Text(call.phoneNumber)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(formatDate(call.startTime))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // Duration
                if let endTime = call.endTime {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(formatDuration(call.startTime.timeIntervalSince(endTime)))
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                        
                        Text("duration")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func iconForCategory(_ category: CompanyCategory) -> String {
        switch category {
        case .telecommunications: return "antenna.radiowaves.left.and.right"
        case .banking: return "banknote"
        case .insurance: return "shield"
        case .utilities: return "bolt"
        case .retail: return "bag"
        case .healthcare: return "cross"
        case .government: return "building.2"
        case .other: return "building"
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Empty History View
struct EmptyHistoryView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Call History")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Your call history will appear here after you make your first call")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    CallHistoryView()
        .environmentObject(CallrAppViewModel())
}
