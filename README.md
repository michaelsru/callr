# Callr - Automated Phone Navigation App

A Swift iOS app that automates phone navigation using AI to understand menu prompts and navigate to the right department.

## Architecture Overview

This app follows the MVVM (Model-View-ViewModel) pattern with a clean separation of concerns:

### Core Components

#### 1. **Models** (`/Models/`)
- **CallSession.swift** - Call session management and state tracking
- **Company.swift** - Company data, intents, and menu patterns
- **AudioModels.swift** - Audio processing and overlay models
- **LLMModels.swift** - AI/LLM integration models
- **TelephonyModels.swift** - Call management and telephony models

#### 2. **Services** (`/Services/`)
- **AudioProcessingService.swift** - Speech recognition, audio classification, and VAD
- **LLMService.swift** - AI-powered menu analysis and decision making
- **TelephonyService.swift** - Call initiation, DTMF sending, and call management
- **AudioOverlayService.swift** - Music replacement and audio mixing

#### 3. **ViewModels** (`/ViewModels/`)
- **CallrAppViewModel.swift** - Main app coordination and state management
- **CallSessionViewModel.swift** - Call session logic and audio processing coordination
- **CompanySelectionViewModel.swift** - Company search and selection logic
- **AudioOverlayViewModel.swift** - Audio overlay and playlist management

#### 4. **Views** (`/Views/`)
- **ContentView.swift** - Main app container and tab navigation
- **CompanySelectionView.swift** - Company search and selection interface
- **CallSessionView.swift** - Active call monitoring and controls
- **AudioOverlayView.swift** - Music/audio overlay management
- **CallHistoryView.swift** - Call history and analytics

#### 5. **Utils** (`/Utils/`)
- **Constants.swift** - App-wide constants and configuration
- **Extensions.swift** - Swift extensions for common functionality

## Key Features

### 🎯 **Intelligent Menu Navigation**
- Real-time speech recognition using Apple's Speech framework
- AI-powered menu prompt analysis using OpenAI GPT-4
- Automatic DTMF generation based on user intent
- Context-aware decision making across menu levels

### 🎵 **Audio Overlay System**
- Replace hold music with custom audio (music, podcasts, nature sounds)
- Smart ducking when important audio is detected
- Playlist management with shuffle and repeat modes
- Real-time audio mixing and volume control

### 📞 **Advanced Call Management**
- Multi-line call queue management
- Call recording and transcription
- Real-time call status monitoring
- Comprehensive call history and analytics

### 🎨 **Modern UI/UX**
- Clean, intuitive interface following iOS design guidelines
- Real-time status updates and progress indicators
- Search and filtering capabilities
- Responsive design with proper error handling

## Data Flow

```
User Input → Company Selection → Intent Input → Call Initiation
     ↓
Audio Processing → Speech Recognition → LLM Analysis → DTMF Generation
     ↓
Telephony Service → Call Navigation → Audio Overlay → Human Connection
     ↓
Call Completion → History Storage → Analytics
```

## Technology Stack

- **SwiftUI** - Modern declarative UI framework
- **Combine** - Reactive programming and data binding
- **Speech Framework** - Speech recognition
- **AVFoundation** - Audio processing and playback
- **CallKit** - Native call integration
- **OpenAI API** - AI-powered menu analysis
- **Twilio** - Telephony infrastructure (integration ready)

## Setup Instructions

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd callr
   ```

2. **Configure API Keys**
   - Add your OpenAI API key to `LLMService.swift`
   - Configure Twilio credentials in `TelephonyService.swift`

3. **Add Required Permissions**
   - Microphone access for audio processing
   - Speech recognition permissions
   - Call permissions

4. **Build and Run**
   - Open `Callr.xcodeproj` in Xcode
   - Select your target device
   - Build and run the project

## Usage

### Starting a Call
1. Select a company from the searchable list
2. Enter your intent (e.g., "Cancel service", "Get technical support")
3. Tap "Start Call" to begin automated navigation

### Managing Audio Overlay
1. Go to the "Music" tab
2. Select from available playlists or individual tracks
3. Control playback, volume, and settings
4. Audio will automatically play during hold times

### Viewing Call History
1. Go to the "History" tab
2. View past calls with status and duration
3. Filter by status or search by company/intent

## Customization

### Adding New Companies
1. Add company data to `CompanySelectionViewModel.createSampleCompanies()`
2. Define supported intents and menu patterns
3. Configure phone numbers and categories

### Custom Audio Overlays
1. Add audio files to the app bundle
2. Create `AudioOverlay` instances with file paths
3. Add to playlists or use individually

### LLM Integration
1. Modify prompts in `LLMService.swift`
2. Adjust confidence thresholds and decision logic
3. Add support for different AI models

## Architecture Benefits

- **Scalable**: Easy to add new features and services
- **Testable**: Clear separation allows for unit testing
- **Maintainable**: Well-organized code with clear responsibilities
- **Extensible**: Simple to integrate new AI models or telephony providers
- **Reactive**: Real-time updates using Combine framework

## Future Enhancements

- [ ] Multi-language support
- [ ] Custom AI model training
- [ ] Advanced analytics dashboard
- [ ] Integration with more telephony providers
- [ ] Voice cloning for custom responses
- [ ] Machine learning for improved accuracy

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.
