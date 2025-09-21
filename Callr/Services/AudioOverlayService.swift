import Foundation
import AVFoundation

// MARK: - Audio Overlay Service
@MainActor
class AudioOverlayService: ObservableObject {
    private let audioEngine = AVAudioEngine()
    private var audioPlayer: AVAudioPlayer?
    private var overlayPlayer: AVAudioPlayer?
    private var isPlaying = false
    private var currentOverlay: AudioOverlay?
    
    @Published var isOverlayActive = false
    @Published var currentPlaylist: Playlist?
    @Published var volume: Float = 0.7
    @Published var isMuted = false
    
    private var audioSession: AVAudioSession {
        return AVAudioSession.sharedInstance()
    }
    
    init() {
        setupAudioSession()
        setupAudioEngine()
    }
    
    // MARK: - Overlay Management
    func startOverlay(_ overlay: AudioOverlay) async throws {
        guard !isOverlayActive else {
            try await stopOverlay()
        }
        
        currentOverlay = overlay
        isOverlayActive = true
        
        try await playOverlay(overlay)
    }
    
    func stopOverlay() async throws {
        overlayPlayer?.stop()
        overlayPlayer = nil
        currentOverlay = nil
        isOverlayActive = false
    }
    
    func pauseOverlay() {
        overlayPlayer?.pause()
    }
    
    func resumeOverlay() {
        overlayPlayer?.play()
    }
    
    // MARK: - Playlist Management
    func startPlaylist(_ playlist: Playlist) async throws {
        currentPlaylist = playlist
        
        if playlist.overlays.isEmpty {
            throw AudioOverlayError.emptyPlaylist
        }
        
        // Start with first overlay
        let firstOverlay = playlist.shuffleMode ? playlist.overlays.randomElement()! : playlist.overlays[0]
        try await startOverlay(firstOverlay)
    }
    
    func nextTrack() async throws {
        guard let playlist = currentPlaylist else { return }
        
        // Find current overlay index
        guard let currentOverlay = currentOverlay,
              let currentIndex = playlist.overlays.firstIndex(where: { $0.id == currentOverlay.id }) else {
            return
        }
        
        let nextIndex = (currentIndex + 1) % playlist.overlays.count
        let nextOverlay = playlist.overlays[nextIndex]
        
        try await stopOverlay()
        try await startOverlay(nextOverlay)
    }
    
    func previousTrack() async throws {
        guard let playlist = currentPlaylist else { return }
        
        // Find current overlay index
        guard let currentOverlay = currentOverlay,
              let currentIndex = playlist.overlays.firstIndex(where: { $0.id == currentOverlay.id }) else {
            return
        }
        
        let previousIndex = currentIndex > 0 ? currentIndex - 1 : playlist.overlays.count - 1
        let previousOverlay = playlist.overlays[previousIndex]
        
        try await stopOverlay()
        try await startOverlay(previousOverlay)
    }
    
    // MARK: - Volume Control
    func setVolume(_ volume: Float) {
        self.volume = max(0.0, min(1.0, volume))
        overlayPlayer?.volume = self.volume
    }
    
    func mute() {
        isMuted = true
        overlayPlayer?.volume = 0.0
    }
    
    func unmute() {
        isMuted = false
        overlayPlayer?.volume = volume
    }
    
    // MARK: - Smart Ducking
    func enableSmartDucking() {
        // Implement smart ducking when menu prompts are detected
        // This would lower the overlay volume when important audio is detected
    }
    
    func disableSmartDucking() {
        // Disable smart ducking
    }
    
    // MARK: - Audio Mixing
    func mixWithOriginalAudio(_ originalAudio: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        // Mix overlay audio with original phone audio
        // This is a simplified implementation - in production, use proper audio mixing
        return originalAudio
    }
    
    // MARK: - Private Methods
    private func setupAudioSession() {
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.allowBluetooth, .allowBluetoothA2DP])
            try audioSession.setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    
    private func setupAudioEngine() {
        // Setup audio engine for real-time audio processing
        let inputNode = audioEngine.inputNode
        let outputNode = audioEngine.outputNode
        
        // Connect input to output for passthrough
        let format = inputNode.outputFormat(forBus: 0)
        audioEngine.connect(inputNode, to: outputNode, format: format)
        
        do {
            try audioEngine.start()
        } catch {
            print("Failed to start audio engine: \(error)")
        }
    }
    
    private func playOverlay(_ overlay: AudioOverlay) async throws {
        guard let url = URL(string: overlay.filePath) else {
            throw AudioOverlayError.invalidFileURL
        }
        
        do {
            overlayPlayer = try AVAudioPlayer(contentsOf: url)
            overlayPlayer?.volume = isMuted ? 0.0 : volume
            overlayPlayer?.numberOfLoops = -1 // Loop indefinitely
            overlayPlayer?.play()
            
            // Apply fade in if specified
            if overlay.fadeInDuration > 0 {
                await applyFadeIn(duration: overlay.fadeInDuration)
            }
            
        } catch {
            throw AudioOverlayError.playbackFailed
        }
    }
    
    private func applyFadeIn(duration: TimeInterval) async {
        let steps = 20
        let stepDuration = duration / Double(steps)
        let volumeStep = volume / Float(steps)
        
        overlayPlayer?.volume = 0.0
        
        for i in 1...steps {
            try? await Task.sleep(nanoseconds: UInt64(stepDuration * 1_000_000_000))
            overlayPlayer?.volume = volumeStep * Float(i)
        }
    }
    
    private func applyFadeOut(duration: TimeInterval) async {
        let steps = 20
        let stepDuration = duration / Double(steps)
        let volumeStep = volume / Float(steps)
        
        for i in (0..<steps).reversed() {
            overlayPlayer?.volume = volumeStep * Float(i)
            try? await Task.sleep(nanoseconds: UInt64(stepDuration * 1_000_000_000))
        }
    }
}

// MARK: - Audio Overlay Errors
enum AudioOverlayError: LocalizedError {
    case invalidFileURL
    case playbackFailed
    case emptyPlaylist
    case audioSessionSetupFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidFileURL:
            return "Invalid audio file URL"
        case .playbackFailed:
            return "Failed to play audio overlay"
        case .emptyPlaylist:
            return "Playlist is empty"
        case .audioSessionSetupFailed:
            return "Failed to setup audio session"
        }
    }
}
