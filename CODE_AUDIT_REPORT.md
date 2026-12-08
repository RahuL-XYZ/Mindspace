# Mindspace code audit

Audit date **8 December 2026**. Validation used Flutter 3.50.1 and Dart 3.14.0 on Windows.

The audit covered the application, platform runners, Firebase configuration, dependency graph, assets, and tests. The implementation focused on account and notification privacy, redundant code, input and lifecycle handling, and targeted usability changes. Account ownership and release signing remain open production gates.

## Scope

| Area | Files reviewed |
| --- | --- |
| Entry point and core | `lib/main.dart`, `lib/app.dart`, and `lib/core/`, including routing, Hive initialization, notification services, date and validation utilities, theme tokens, and shared widgets. |
| Features | `lib/features/` for authentication, exercises, habits and sleep, home, insights, daily journaling, mood, onboarding, profile, soundscapes, sync, and the thought journal. The review covered all screen groups and followed their Riverpod state, models, repositories, and persistence paths. |
| Platforms | `android/`, `ios/`, `macos/`, `linux/`, `windows/`, and `web/`, including launch resources, build and signing configuration, permissions, entitlements, plugin registration, and web install metadata. |
| Backend and configuration | `firestore.rules`, `firebase.json`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore`, and Flutter project metadata. Firebase client configuration files were checked for presence and ignore status. |
| Assets and documentation | App and launcher branding, Manrope and its license, the soundscape catalog and media, the asset documentation, and the project README. |
| Tests | All 11 Dart test files under `test/`, including repository CRUD, personal data deletion, navigation, theme persistence, responsive layouts, analytics, reminders, and soundscape playback state. |

The baseline contained 290 tracked files, including 109 Dart source files under `lib/`. The working tree already contained a change to `lib/main.dart` and untracked `portfolio-screenshots/`. Both were preserved.

## Findings and disposition

| Priority | Finding | Disposition |
| --- | --- | --- |
| Critical | Hive wellness boxes are shared across account sessions. Signing out leaves the local records available, and signing into another account can copy those records to that account during the initial two-way sync. Firestore owner rules enforce access to the destination account but cannot determine the source account for local records. | Approve account-scoped storage and a migration policy for existing local records. Include an explicit choice before importing device records into a cloud account. Validate account switching and sign-out with two test accounts. |
| High | The Android release variant uses the debug signing configuration. | Configure a release signing identity and verify a signed release artifact before distribution. This audit validated the debug build path. |
| High | Wellness boxes are opened without an application-level encryption key. Android backup behavior also needs a privacy decision because the app does not declare explicit backup exclusions for its stores. | Approve a key-management and migration plan and define backup and restore behavior for sensitive records. [Android Auto Backup documentation](https://developer.android.com/identity/data/autobackup?hl=en) |
| High | The two-way merge lacks a durable deletion marker. An offline device can retain a deleted record and upload it again during a later sync. Habit conflicts also lack timestamps for comparing changes across devices. | Approve a versioned sync contract and test that deletion survives reconnect, concurrent edits, and recovery after a partial sync. |
| Medium | Push registration identifiers were printed in debug logs. Foreground message payload casts could throw, and a failed topic subscription could prevent foreground listeners from being installed. A token request could also finish after the account changed. | Removed identifier and raw exception logging. Bound token fetch and persistence waits, registered listeners first, accepted only string payload values, and checked the account captured before the token request. |
| Medium | A prior user's Firestore document can retain a push token after sign-out. A single token field also represents only one installation per user. | Review server-side delivery and ownership of registrations. Migrating the installed Firebase Messaging SDK to `register()` and `onRegistered` changes the identifier to a Firebase Installation ID and requires backend coordination. |
| Medium | The app entry point requires generated Firebase options and awaits push initialization before displaying the first screen. A clean checkout needs the Firebase client configuration. | Corrected setup documentation and bounded push network waits. Preserved the existing startup change. A fully offline bootstrap and push permission timing require separate validation and an explicit product decision. |
| Medium | Reminder scheduling used 24-hour offsets on local calendar dates. The existing reminder unit test exercised a separate calculator from the one used by the app. | Unified the daily and Sunday calculation in the notification service and added a DST regression check against the production scheduler. |
| Medium | The sleep tracker duplicated its time-window logic, allowed repeat save taps while a write was in flight, and rescanned all moods for each sleep log. Habit streaks also stepped between days with fixed 24-hour durations. | Shared a calendar-based sleep window, guarded saves, handled write errors and late picker results, indexed mood scores by day, and made streak steps calendar-based. |
| Medium | The root app rebuilt on unrelated preferences, and the router and static navigator key were shared beyond the owning provider lifecycle. | Selected only the appearance preference at the app root and scoped the navigator key and router disposal to the provider. |
| Medium | Onboarding used multiple glow layers and continuously animated even with reduced motion enabled. Soundscape card actions had 36–40 logical pixel touch targets. | Simplified the onboarding artwork, stopped repeating motion when requested, isolated its repaint area, and used the shared 48-pixel touch target. |
| Medium | Cloud sync reads entire collections. Sleep history and other long lists still build substantial UI in one pass. Eight offline recordings total 102.4 MiB before packaging. | Profile representative data volumes before adding pagination or changing media encoding. Any media changes should preserve offline playback and be checked for loop quality. |
| Medium | The reminders settings can persist an enabled reminder when OS notification permission is denied. Device permission, delivery, and background behavior are only partly covered by automated tests. | Validate the denied-permission flow, scheduled delivery, and background audio on the Android and Apple platform versions targeted for release. |
| Low | Duplicate aliases existed for spacing and form fields. Two getters had no callers, and Soundscape padding used a conditional with identical branches. | Removed the aliases and unused getters, migrated callers to existing components, and removed the redundant conditional. |
| Low | The asset manifest bundled the launcher-only source icon and two Markdown files at runtime. The web app used template branding, and the README listed an animation dependency absent from the project. | Declared runtime assets explicitly, kept source artwork and documentation for their build and maintenance uses, branded the web metadata, and corrected the README. |
| Low | Static analysis reports existing deprecations and a constructor style lint. | Kept the current Material and Firebase client interfaces. Resolve framework and messaging migrations together with their compatibility checks. |

## Implementation

- **Cleanup and architecture** — The two spacing and text-field aliases now resolve directly to `AppDimensions` and `AppTextField`. Changes reuse the current widgets, theme, routing, and Riverpod state. The analyzer configuration retains its existing exclusions and Flutter lint set.
- **UX and accessibility** — Reduced the ornament and animation overhead in onboarding, enlarged Soundscape card controls, and simplified reminder and playback error copy. The sleep form shows progress while saving and surfaces a clear error if persistence fails. Web launcher metadata uses the Mindspace name and theme colors.
- **Performance and lifecycle** — The app rebuilds for appearance changes only at its root. Sleep-to-mood comparisons index check-ins once per day instead of scanning the full collection for each entry. Habit seeding and orphan completion deletion use Hive bulk writes with their existing keys. Authentication starts sync and token registration concurrently after sign-in.
- **Security and reliability** — Removed FCM registration identifiers from logs, captured account identity for async token lookup, avoided showing raw Firebase exception text in authentication, and bounded push network calls. The cloud document paths, Firestore field names, and Hive adapter IDs remain compatible with existing data.

### Modified files

| Area | Paths |
| --- | --- |
| Project | `README.md`, `analysis_options.yaml`, `pubspec.yaml`, `assets/images/soundscapes/ASSETS_MANIFEST.md`, `web/index.html`, `web/manifest.json` |
| Core | `lib/app.dart`, `lib/core/router/app_router.dart`, `lib/core/services/notification_service.dart`, `lib/core/theme/app_colors.dart` |
| Auth | `lib/features/auth/presentation/screens/auth_screen.dart`, `lib/features/auth/providers/auth_provider.dart` |
| Exercises | `lib/features/exercises/presentation/screens/thought_reframe_screen.dart` |
| Habits and sleep | `lib/features/habits/data/repositories/habit_repository.dart`, `lib/features/habits/presentation/screens/habits_screen.dart`, `lib/features/habits/presentation/screens/sleep_tracker_screen.dart` |
| Journal | `lib/features/journal/presentation/screens/journal_form_screen.dart`, `lib/features/thought_journal/presentation/screens/thought_form_screen.dart`, `lib/features/thought_journal/presentation/widgets/emotion_selector.dart`, `lib/features/thought_journal/presentation/widgets/trigger_selector.dart` |
| Onboarding | `lib/features/onboarding/presentation/screens/onboarding_screen.dart`, `lib/features/onboarding/presentation/widgets/onboarding_illustration.dart`, `lib/features/onboarding/presentation/widgets/onboarding_page_view.dart` |
| Profile | `lib/features/profile/presentation/screens/notification_settings_screen.dart`, `lib/features/profile/providers/notification_settings_provider.dart`, `lib/features/profile/providers/settings_provider.dart` |
| Soundscapes | `lib/features/soundscapes/presentation/widgets/soundscape_card.dart`, `lib/features/soundscapes/services/soundscape_audio_service.dart` |
| Tests | `test/unit/phase3_test.dart` |

Added `CODE_AUDIT_REPORT.md`. Deleted `lib/core/theme/app_spacing.dart` and `lib/core/widgets/custom_text_field.dart`.

**Dependency removals** — None. Each runtime dependency has an import or build integration. `flutter_launcher_icons` remains in use as a development tool. The resolved dependency lockfile did not change.

**Asset removals** — The launcher generation source `assets/images/app_logo_icon.png` and both soundscape Markdown files were excluded from the runtime bundle. The original files remain in the repository. The runtime bundle retains the auth wordmark, Manrope and its license, and all eight soundscape recordings and images.

**Items flagged for follow-up** — The tracked Gradle diagnostic report under `android/build/reports/` is generated. The native launcher assets and splash resources have platform or tooling references. Keep them until the platform workflow has been checked.

## Validation

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed. Dependencies resolved with the existing lockfile. |
| `dart format` | Passed on all 23 Dart files modified by this audit. |
| `flutter analyze --no-pub` | Exit 1 with the same 91 informational findings as the baseline. These are 88 Material import deprecations, two Firebase Messaging API deprecations, and one initializing-formal lint. No analyzer errors or warnings. |
| `flutter analyze --no-pub --no-fatal-infos` | Passed with the same informational findings. |
| `flutter test --no-pub --reporter expanded` | Passed. 48 tests, up from 47 at baseline. The additional test checks daily and weekly reminders across a daylight-saving change. |
| `flutter build apk --debug --no-pub` | Passed. The 333.3 MiB APK is at [build/app/outputs/flutter-apk/app-debug.apk](build/app/outputs/flutter-apk/app-debug.apk). ZIP inspection confirmed the 16 soundscape media files are bundled and the launcher source icon and soundscape Markdown files are excluded. |
| Android runtime smoke test | Installed the APK on a read-only API 35 emulator. Android killed the first debug process for low memory on the 2 GB configuration. On the 4 GB emulator using Flutter's software renderer, the app rendered onboarding in airplane mode after notification permission was denied. Skipping onboarding opened Home, and the Android accessibility hierarchy confirmed selection of all five tabs. |
| Asset and configuration checks | Web and Firebase JSON parsed successfully. All 16 catalog media paths map to bundled files. |
| Credential scan | Tracked source and configuration had no matches for the reviewed private-key, service account, and common access-token fingerprints. |
| Dependency advisories | OSV returned zero matches for 125 hosted packages and exact versions in `pubspec.lock`. Native dependencies and advisories outside the OSV Pub ecosystem are outside this result. [Dart package security advisories](https://dart.dev/tools/pub/security-advisories) |
| `git diff --check` | Passed. |

Widget tests exercise local data entry, onboarding and navigation across the five tabs, light and dark themes, large text at narrow widths, and the auth and sync controller flow with test doubles. The Firestore and Firebase Messaging production integrations were reviewed in source. Live cloud writes, push delivery, and native Apple, Linux, and Windows runtime behavior require platform or staging verification.
