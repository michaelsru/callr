import SwiftUI

// MARK: - Audio Overlay View
struct AudioOverlayView: View {
    @EnvironmentObject var appViewModel: CallrAppViewModel
    @StateObject private var viewModel: AudioOverlayViewModel
    
    init() {
        // Initialize with mock service for preview
        let overlayService = AudioOverlayService()
        self._viewModel = StateObject(wrappedValue: AudioOverlayViewModel(audioOverlayService: overlayService))
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Current Playing
                if let currentOverlay = viewModel.currentOverlay {
                    CurrentPlayingView(
                        overlay: currentOverlay,
                        isPlaying: viewModel.isPlaying,
                        currentTime: viewModel.currentTime,
                        duration: viewModel.duration,
                        volume: viewModel.volume,
                        isMuted: viewModel.isMuted,
                        onPlayPause: {
                            if viewModel.isPlaying {
                                viewModel.pauseOverlay()
                            } else {
                                viewModel.resumeOverlay()
                            }
                        },
                        onStop: {
                            Task {
                                await viewModel.stopOverlay()
                            }
                        },
                        onVolumeChange: viewModel.setVolume,
                        onMuteToggle: {
                            if viewModel.isMuted {
                                viewModel.unmute()
                            } else {
                                viewModel.mute()
                            }
                        }
                    )
                }
                
                // Playlists Section
                PlaylistsSectionView(
                    playlists: viewModel.playlists,
                    currentPlaylist: viewModel.currentPlaylist,
                    onPlaylistSelected: { playlist in
                        Task {
                            await viewModel.playPlaylist(playlist)
                        }
                    }
                )
                
                // Available Overlays
                AvailableOverlaysSectionView(
                    overlays: viewModel.availableOverlays,
                    onOverlaySelected: { overlay in
                        Task {
                            await viewModel.playOverlay(overlay)
                        }
                    }
                )
            }
            .navigationTitle("Audio Overlay")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Current Playing View
struct CurrentPlayingView: View {
    let overlay: AudioOverlay
    let isPlaying: Bool
    let currentTime: TimeInterval
    let duration: TimeInterval
    let volume: Float
    let isMuted: Bool
    let onPlayPause: () -> Void
    let onStop: () -> Void
    let onVolumeChange: (Float) -> Void
    let onMuteToggle: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            // Overlay Info
            VStack(spacing: 8) {
                Text(overlay.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(overlay.type.rawValue)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Progress Bar
            VStack(spacing: 8) {
                ProgressView(value: currentTime, total: duration)
                    .progressViewStyle(LinearProgressViewStyle(tint: .accentColor))
                
                HStack {
                    Text(formatTime(currentTime))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(formatTime(duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Controls
            HStack(spacing: 20) {
                // Stop Button
                Button(action: onStop) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.red))
                }
                
                // Play/Pause Button
                Button(action: onPlayPause) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title)
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(Circle().fill(Color.accentColor))
                }
                
                // Mute Button
                Button(action: onMuteToggle) {
                    Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.gray))
                }
            }
            
            // Volume Slider
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "speaker.fill")
                        .foregroundColor(.secondary)
                    
                    Slider(value: Binding(
                        get: { volume },
                        set: onVolumeChange
                    ), in: 0...1)
                    .accentColor(.accentColor)
                    
                    Image(systemName: "speaker.wave.3.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemGray6))
        )
        .padding(.horizontal)
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - Playlists Section View
struct PlaylistsSectionView: View {
    let playlists: [Playlist]
    let currentPlaylist: Playlist?
    let onPlaylistSelected: (Playlist) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Playlists")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button("New") {
                    // Create new playlist
                }
                .font(.caption)
                .foregroundColor(.accentColor)
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(playlists) { playlist in
                        PlaylistCardView(
                            playlist: playlist,
                            isSelected: currentPlaylist?.id == playlist.id,
                            onTap: {
                                onPlaylistSelected(playlist)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}

// MARK: - Playlist Card View
struct PlaylistCardView: View {
    let playlist: Playlist
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "music.note.list")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                    
                    Spacer()
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(playlist.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Text("\(playlist.overlays.count) tracks")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        if playlist.shuffleMode {
                            Image(systemName: "shuffle")
                                .font(.caption)
                        }
                        
                        if playlist.repeatMode != .none {
                            Image(systemName: "repeat")
                                .font(.caption)
                        }
                    }
                    .foregroundColor(.secondary)
                }
            }
            .padding()
            .frame(width: 160, height: 120)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Available Overlays Section View
struct AvailableOverlaysSectionView: View {
    let overlays: [AudioOverlay]
    let onOverlaySelected: (AudioOverlay) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Available Audio")
                .font(.headline)
                .fontWeight(.semibold)
                .padding(.horizontal)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(overlays) { overlay in
                    OverlayCardView(
                        overlay: overlay,
                        onTap: {
                            onOverlaySelected(overlay)
                        }
                    )
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
    }
}

// MARK: - Overlay Card View
struct OverlayCardView: View {
    let overlay: AudioOverlay
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: iconForType(overlay.type))
                        .font(.title2)
                        .foregroundColor(.accentColor)
                    
                    Spacer()
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(overlay.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Text(overlay.type.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(formatDuration(overlay.duration))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func iconForType(_ type: OverlayType) -> String {
        switch type {
        case .music: return "music.note"
        case .podcast: return "headphones"
        case .nature: return "leaf"
        case .whiteNoise: return "waveform"
        case .custom: return "music.note.house"
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    AudioOverlayView()
        .environmentObject(CallrAppViewModel())
}
