# Mindspace

A local-first personal mental wellness app built with Flutter. Track your mood, capture and reframe anxious thoughts, write daily reflections, log sleep and habits, and optionally sync your data across devices with Firebase.

## Features

- **Mood Check-ins & History**: 5-level mood tracking with emotion tags, intensity slider, notes, and a monthly calendar view.
- **Thought Journal & CBT Reframing**: Quick capture, full thought records, triggers, evidence balancing, and a 6-step guided thought-reframing wizard.
- **Daily Journal**: Guided daily reflection prompts with search and editing.
- **Calm Your Mind**: Animated breathing exercises (Box, 4-7-8, Slow, Custom), 5-4-3-2-1 sensory grounding, and a mindful pause timer.
- **Habits & Sleep Tracker**: Daily habit streaks alongside bedtime/wake-time logging and sleep-vs-mood comparisons.
- **Insights**: Mood distribution, 7-day/period mood trends, top emotions, and trigger frequency charts.
- **Soundscapes & Reminders**: Offline ambient audio with a sleep timer, plus optional check-in reminders.
- **Optional Cloud Sync**: Sign in with Email/Password to back up and sync entries with Cloud Firestore while keeping local Hive storage primary.

## Tech Stack

- **Flutter** & **Dart** (`Material 3`, `ThemeExtension` light/dark themes)
- **Riverpod** for state management
- **GoRouter** for declarative routing and one-time onboarding guard
- **Hive** + **SharedPreferences** for offline-first local storage
- **Firebase Auth**, **Cloud Firestore**, and **Firebase Cloud Messaging** for accounts, sync, and push updates
- **fl_chart** for charts, Flutter animations for exercises, and **just_audio** with **audio_service** for playback

## Getting Started

1. **Install dependencies**
   ```bash
   flutter pub get
   ```

2. **Configure Firebase**
   `lib/firebase_options.dart` and `android/app/google-services.json` are excluded from version control. Generate them for your Firebase project using the FlutterFire CLI:
   ```bash
   flutterfire configure
   ```
   The current entry point initializes Firebase at startup. Cloud sync is optional for users. To enable it for your Firebase project, turn on **Email/Password** authentication and deploy the [Firestore rules](firestore.rules).

3. **Run the app**
   ```bash
   flutter run
   ```

4. **Run analysis & tests**
   ```bash
   flutter analyze
   flutter test
   ```
