# FocusMind

AI-powered study analysis app that helps students manage their study sessions, reduce distractions, and understand their focus patterns.

## Features

- 📱 Auto-detect study-related apps
- 🚫 Smart distraction warnings (non-blocking)
- ⏱️ Customizable study sessions with breaks
- 📊 AI-powered behavior analysis
- 📈 Focus Index (0-100) tracking
- 🔔 Motivational notifications
- 🔒 Privacy-first (local-only data storage)

## Tech Stack

- **Framework**: Flutter
- **State Management**: Riverpod
- **Database**: SQLite (sqflite)
- **ML Models**: TensorFlow Lite (Isolation Forest + LSTM with Attention)
- **Background Tasks**: WorkManager
- **Charts**: FL Chart

## Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Android SDK (API level 21+)

### Installation

1. Clone the repository
2. Run `flutter pub get`
3. Run `flutter run`

## Privacy

FocusMind is designed with privacy as a priority:
- All data stored locally on device
- No personal information collected
- Only app usage metadata tracked
- GDPR compliant
- Optional cloud sync (anonymized data only)

## License

MIT License
