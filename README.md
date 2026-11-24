# TutorTime

**Course:** IUB CSE464, Section 1
**Project ID:** P08
**Platforms:** Android and iOS
**Stack:** Flutter/Dart, Firebase Authentication, Cloud Firestore, Firebase Cloud Functions
**State management:** Provider (`ChangeNotifier`)
**Team:** 3 members
**Editor:** VS Code / Cursor

## Project Overview

TutorTime is a peer-to-peer tutoring appointment booking application. Students can discover tutors, view availability, and book tutoring sessions. Tutors can manage their availability and appointments.

The application is being developed using Flutter and Firebase for Android and iOS.

## Project Documentation

Before starting development, review these documents:

1. `docs/requirements/PRD.md` â€“ Product requirements.
2. `docs/architecture/architecture.md` â€“ Application architecture.
3. Architecture decision records (ADRs).
4. `AGENTS.md` â€“ Development instructions.
5. `docs/planning/epics.md` â€“ Project epics.
6. `docs/planning/task-map.md` â€“ Ticket dependencies.
7. `tickets/` â€“ Individual development tickets.

Work only on tickets with status `Ready`.

## Current Development Status

### Flutter foundation

- Flutter project initialized.
- Android and iOS project structures generated.
- Dependencies installed successfully.
- Flutter environment verified.
- Dart formatting completed.
- Static analysis completed without issues.
- Automated starter widget test passed.
- Android debug APK built and installed successfully.
- Android emulator launch verified.

### Application features

The current TUT-001 foundation branch contains the Flutter starter application. The full TutorTime application features are being developed through separate tickets.

### Firebase

Firebase has not yet been configured or connected in this foundation branch.

Authentication, Firestore persistence, real-time synchronization, booking transactions, and security rules remain future implementation tasks.

## Prerequisites

Install the following tools:

- Flutter SDK (stable channel).
- Dart SDK (included with Flutter).
- Android Studio and Android SDK for Android development.
- Visual Studio Code or Cursor.
- Git.
- Xcode on macOS for iOS development.

Verify your Flutter installation:

```powershell
flutter doctor
```

## Getting Started

Clone the repository:

```powershell
git clone https://github.com/Sadnan04/TutorTime.git
cd TutorTime
```

Install dependencies:

```powershell
flutter pub get
```

Check available devices:

```powershell
flutter devices
```

Run the application:

```powershell
flutter run
```

## iOS Development

The iOS project structure is generated. Building and running on an iOS simulator requires macOS and Xcode.

## Development and Verification Commands

```powershell
dart format .
flutter analyze
flutter test
```

Run all three checks before submitting a pull request.

## Development Architecture

The planned architecture separates responsibilities into:

1. Presentation layer â€“ Flutter screens and widgets.
2. State management â€“ Provider and `ChangeNotifier`.
3. Repository/service layer â€“ Application data operations.
4. Backend layer â€“ Firebase Authentication and Cloud Firestore.

Widgets must not access Firestore directly. Database operations should go through repositories or services.

## Git Workflow

- Create a feature branch for each ticket.
- Implement the ticket scope.
- Run formatting, analysis and tests.
- Update ticket progress and verification evidence.
- Commit changes with meaningful messages.
- Open a pull request for review.
- Merge after acceptance criteria are satisfied.

## Project Requirements

The approved project documentation defines the roles, features, Provider classes, Firestore collections, scheduling rules, booking limits, cancellation rules, real-time streams and edge cases.

## Current Scope

This branch establishes the Flutter foundation for TUT-001. It does not represent a completed TutorTime application.

Subsequent tickets will implement the application features, business logic, Firebase integration, security and final testing.
