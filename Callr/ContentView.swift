import SwiftUI

// MARK: - Main Content View
struct ContentView: View {
    @StateObject private var appViewModel = CallrAppViewModel()
    
    var body: some View {
        Group {
            if appViewModel.isInitialized {
                MainTabView()
                    .environmentObject(appViewModel)
            } else {
                LoadingView()
            }
        }
        .alert("Error", isPresented: .constant(appViewModel.errorMessage != nil)) {
            Button("OK") {
                appViewModel.clearError()
            }
        } message: {
            Text(appViewModel.errorMessage ?? "")
        }
    }
}

// MARK: - Main Tab View
struct MainTabView: View {
    @EnvironmentObject var appViewModel: CallrAppViewModel
    
    var body: some View {
        TabView(selection: $appViewModel.currentView) {
            CompanySelectionView()
                .tabItem {
                    Image(systemName: "building.2")
                    Text("Companies")
                }
                .tag(AppView.companySelection)
            
            CallSessionView()
                .tabItem {
                    Image(systemName: "phone")
                    Text("Call")
                }
                .tag(AppView.callSession)
            
            AudioOverlayView()
                .tabItem {
                    Image(systemName: "music.note")
                    Text("Music")
                }
                .tag(AppView.audioOverlay)
            
            CallHistoryView()
                .tabItem {
                    Image(systemName: "clock")
                    Text("History")
                }
                .tag(AppView.callHistory)
        }
    }
}

// MARK: - Loading View
struct LoadingView: View {
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Initializing Callr...")
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

#Preview {
    ContentView()
}
