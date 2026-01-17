# Matrix Chat

A modern, minimalist desktop Matrix client built with Flutter.

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Matrix](https://img.shields.io/badge/Matrix-%23000000.svg?style=for-the-badge&logo=matrix&logoColor=white)
![Dart](https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)

## Features

- **Multi-protocol Login**: Connect to any Matrix homeserver.
- **SSO Support**: Secure login via Single Sign-On.
- **Real-time Messaging**: Instant message delivery and receipt.
- **Room Management**: Browse rooms, search, and create new chats.
- **Media Support**: Send and view images and files.
- **VoIP**: Voice and Video call support (Beta).
- **Persistence**: Secure session storage using Drift (SQLite).
- **UI/UX**: Material 3 design with dark mode support.

## Getting Started

### Prerequisites

- Flutter SDK (latest stable)
- Dart SDK
- For Linux: `libsqlite3-dev`, `libnm-dev`, `libpulse-dev`

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/matrix_chat.git
   cd matrix_chat
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the application:
   ```bash
   flutter run -d linux
   ```

## Project Structure

- `lib/services`: Core logic for Matrix protocol and storage.
- `lib/screens`: UI screens for Login, Room List, and Chat.
- `lib/widgets`: Reusable UI components.
- `lib/models`: Data models and database schemas.

## Tech Stack

- **Matrix SDK**: [matrix_dart_sdk](https://pub.dev/packages/matrix)
- **Database**: [drift](https://pub.dev/packages/drift)
- **State Management**: [provider](https://pub.dev/packages/provider)
- **VoIP**: [flutter_webrtc](https://pub.dev/packages/flutter_webrtc)

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.