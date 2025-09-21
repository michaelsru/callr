import Foundation
import Combine

// MARK: - Audio Overlay ViewModel
@MainActor
class AudioOverlayViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var availableOverlays: [AudioOverlay] = []
    @Published var playlists: [Playlist] = []
    @Published var currentPlaylist: Playlist?
    @Published var currentOverlay: AudioOverlay?
    @Published var isPlaying = false
    @Published var volume: Float = 0.7
    @Published var isMuted = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var shuffleMode = false
    @Published var repeatMode: RepeatMode = .none
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Services
    private let audioOverlayService: AudioOverlayService
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?
    
    // MARK: - Initialization
    init(audioOverlayService: AudioOverlayService) {
        self.audioOverlayService = audioOverlayService
        setupBindings()
        loadOverlays()
        loadPlaylists()
    }
    
    // MARK: - Public Methods
    func playOverlay(_ overlay: AudioOverlay) async {
        do {
            currentOverlay = overlay
            try await audioOverlayService.startOverlay(overlay)
            isPlaying = true
            startTimer()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func pauseOverlay() {
        audioOverlayService.pauseOverlay()
        isPlaying = false
        stopTimer()
    }
    
    func resumeOverlay() {
        audioOverlayService.resumeOverlay()
        isPlaying = true
        startTimer()
    }
    
    func stopOverlay() async {
        try? await audioOverlayService.stopOverlay()
        currentOverlay = nil
        isPlaying = false
        currentTime = 0
        stopTimer()
    }
    
    func playPlaylist(_ playlist: Playlist) async {
        do {
            currentPlaylist = playlist
            shuffleMode = playlist.shuffleMode
            repeatMode = playlist.repeatMode
            try await audioOverlayService.startPlaylist(playlist)
            isPlaying = true
            startTimer()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func nextTrack() async {
        do {
            try await audioOverlayService.nextTrack()
            updateCurrentOverlay()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func previousTrack() async {
        do {
            try await audioOverlayService.previousTrack()
            updateCurrentOverlay()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func setVolume(_ volume: Float) {
        self.volume = volume
        audioOverlayService.setVolume(volume)
    }
    
    func mute() {
        isMuted = true
        audioOverlayService.mute()
    }
    
    func unmute() {
        isMuted = false
        audioOverlayService.unmute()
    }
    
    func toggleShuffle() {
        shuffleMode.toggle()
        // Update current playlist if playing
        if let playlist = currentPlaylist {
            var updatedPlaylist = playlist
            updatedPlaylist = Playlist(
                name: playlist.name,
                overlays: playlist.overlays,
                shuffleMode: shuffleMode,
                repeatMode: playlist.repeatMode
            )
            currentPlaylist = updatedPlaylist
        }
    }
    
    func setRepeatMode(_ mode: RepeatMode) {
        repeatMode = mode
        // Update current playlist if playing
        if let playlist = currentPlaylist {
            var updatedPlaylist = playlist
            updatedPlaylist = Playlist(
                name: playlist.name,
                overlays: playlist.overlays,
                shuffleMode: playlist.shuffleMode,
                repeatMode: mode
            )
            currentPlaylist = updatedPlaylist
        }
    }
    
    func createPlaylist(name: String, overlays: [AudioOverlay]) {
        let playlist = Playlist(
            name: name,
            overlays: overlays,
            shuffleMode: shuffleMode,
            repeatMode: repeatMode
        )
        playlists.append(playlist)
        savePlaylists()
    }
    
    func deletePlaylist(_ playlist: Playlist) {
        playlists.removeAll { $0.id == playlist.id }
        if currentPlaylist?.id == playlist.id {
            currentPlaylist = nil
        }
        savePlaylists()
    }
    
    func addOverlayToPlaylist(_ overlay: AudioOverlay, to playlist: Playlist) {
        if let index = playlists.firstIndex(where: { $0.id == playlist.id }) {
            var updatedPlaylist = playlists[index]
            var overlays = updatedPlaylist.overlays
            overlays.append(overlay)
            updatedPlaylist = Playlist(
                name: updatedPlaylist.name,
                overlays: overlays,
                shuffleMode: updatedPlaylist.shuffleMode,
                repeatMode: updatedPlaylist.repeatMode
            )
            playlists[index] = updatedPlaylist
            
            if currentPlaylist?.id == playlist.id {
                currentPlaylist = updatedPlaylist
            }
            
            savePlaylists()
        }
    }
    
    func removeOverlayFromPlaylist(_ overlay: AudioOverlay, from playlist: Playlist) {
        if let index = playlists.firstIndex(where: { $0.id == playlist.id }) {
            var updatedPlaylist = playlists[index]
            var overlays = updatedPlaylist.overlays
            overlays.removeAll { $0.id == overlay.id }
            updatedPlaylist = Playlist(
                name: updatedPlaylist.name,
                overlays: overlays,
                shuffleMode: updatedPlaylist.shuffleMode,
                repeatMode: updatedPlaylist.repeatMode
            )
            playlists[index] = updatedPlaylist
            
            if currentPlaylist?.id == playlist.id {
                currentPlaylist = updatedPlaylist
            }
            
            savePlaylists()
        }
    }
    
    // MARK: - Private Methods
    private func setupBindings() {
        // Bind service state
        audioOverlayService.$isOverlayActive
            .sink { [weak self] isActive in
                if !isActive {
                    self?.isPlaying = false
                    self?.currentOverlay = nil
                    self?.stopTimer()
                }
            }
            .store(in: &cancellables)
        
        audioOverlayService.$currentPlaylist
            .sink { [weak self] playlist in
                self?.currentPlaylist = playlist
            }
            .store(in: &cancellables)
        
        audioOverlayService.$volume
            .sink { [weak self] volume in
                self?.volume = volume
            }
            .store(in: &cancellables)
    }
    
    private func loadOverlays() {
        isLoading = true
        
        // Load overlays from local storage or create sample data
        availableOverlays = createSampleOverlays()
        
        isLoading = false
    }
    
    private func loadPlaylists() {
        // Load playlists from UserDefaults or create default
        if let data = UserDefaults.standard.data(forKey: "SavedPlaylists"),
           let playlists = try? JSONDecoder().decode([Playlist].self, from: data) {
            self.playlists = playlists
        } else {
            playlists = createDefaultPlaylists()
        }
    }
    
    private func savePlaylists() {
        if let data = try? JSONEncoder().encode(playlists) {
            UserDefaults.standard.set(data, forKey: "SavedPlaylists")
        }
    }
    
    private func createSampleOverlays() -> [AudioOverlay] {
        return [
            AudioOverlay(name: "Classical Music", type: .music, filePath: "classical_music.mp3", duration: 180.0),
            AudioOverlay(name: "Jazz", type: .music, filePath: "jazz_music.mp3", duration: 240.0),
            AudioOverlay(name: "Nature Sounds", type: .nature, filePath: "nature_sounds.mp3", duration: 300.0),
            AudioOverlay(name: "White Noise", type: .whiteNoise, filePath: "white_noise.mp3", duration: 600.0),
            AudioOverlay(name: "Podcast Episode", type: .podcast, filePath: "podcast_episode.mp3", duration: 1800.0)
        ]
    }
    
    private func createDefaultPlaylists() -> [Playlist] {
        return [
            Playlist(
                name: "Relaxing Music",
                overlays: availableOverlays.filter { $0.type == .music || $0.type == .nature },
                shuffleMode: false,
                repeatMode: .all
            ),
            Playlist(
                name: "Background Sounds",
                overlays: availableOverlays.filter { $0.type == .whiteNoise || $0.type == .nature },
                shuffleMode: true,
                repeatMode: .all
            )
        ]
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateCurrentTime()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateCurrentTime() {
        // Update current time based on overlay duration
        if let overlay = currentOverlay {
            currentTime += 1.0
            if currentTime >= overlay.duration {
                // Handle end of track
                handleTrackEnd()
            }
        }
    }
    
    private func handleTrackEnd() {
        switch repeatMode {
        case .none:
            if let playlist = currentPlaylist {
                // Move to next track or stop
                Task {
                    await nextTrack()
                }
            } else {
                Task {
                    await stopOverlay()
                }
            }
        case .one:
            // Repeat current track
            currentTime = 0
        case .all:
            // Repeat playlist
            if let playlist = currentPlaylist {
                Task {
                    await nextTrack()
                }
            } else {
                currentTime = 0
            }
        }
    }
    
    private func updateCurrentOverlay() {
        // Update current overlay from service
        // This would be called when track changes
    }
}
