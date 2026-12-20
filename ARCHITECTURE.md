# Mindspace architecture

## Existing application

| Layer | Implementation |
| --- | --- |
| Bootstrap | `main.dart` initializes Firebase, SharedPreferences, Hive, and notifications. `MindspaceApp` takes router and appearance state from Riverpod. The working tree currently awaits push initialization before mounting Flutter UI. |
| Presentation | Feature screens and widgets use `ConsumerWidget` and `ConsumerStatefulWidget`. Shared widgets include `AppCard`, `AppButton`, `AppTextField`, `SectionHeader`, `EmptyState`, `AdaptiveCardGrid`, and `ConfirmDialog`. |
| Navigation | A provider-owned GoRouter uses an indexed shell, a SharedPreferences-backed onboarding guard, and standalone auth, form, player, and detail routes. Phase 1 tabs are Today, Track, Journal, Insights, and Profile. Calm is reachable from Today and Track. Playback controls live in the shell and on the standalone Calm screen. |
| UI identity | Material 3, Manrope with Roboto and Arial fallback, and the `MindspaceColors` light and dark theme extension. Reuse warm neutral or deep dark surfaces, theme-aware mood accents, the pill selection style, `AppDimensions` spacing and radii, 48-pixel touch targets, and the 680-pixel shell content width. Existing reduced-motion handling comes from `AppDimensions.transition`. |
| State and data | Feature Riverpod notifiers expose mutations and refresh repository-backed lists. Hive opens the six legacy typed boxes and three daily-life boxes. SharedPreferences holds appearance, onboarding, user name, reminders, soundscape and Today preferences, and recovery flags for data deletion. |
| Cloud | Firebase Auth provides email/password, password reset, and sign-out. Firestore sync maps six record types under `/users/{uid}`. Local notifiers write first and can queue background cloud writes. Full sync reads collections and reconciles by record ID. |
| Audio | `SoundscapesNotifier` uses the `SoundscapeAudioEngine` interface. The production engine uses `just_audio`, `audio_session`, and `audio_service` for bundled loops, focus changes, and native background controls where supported. The web URI helper is platform-specific. The sleep timer tracks a deadline in the notifier. |
| Reporting | `InsightsCalculator` derives reports from mood, thought, journal, sleep, habits, and completions. The existing `fl_chart` and shared mood and frequency widgets provide chart patterns. |

Source entry points include [router](lib/core/router/app_router.dart), [theme](lib/core/theme/app_theme.dart), [Hive registry](lib/core/database/hive_database.dart), [sync controller](lib/features/sync/providers/sync_provider.dart), and [soundscape engine](lib/features/soundscapes/services/soundscape_audio_service.dart).

## Phase 1 extension

- `features/day` owns local-calendar records, routine and dashboard preferences, daily priorities, manual metrics, hydration, and the Life Calendar. A selected day is a validated `YYYY-MM-DD` identifier. Date-aware entry routes reuse the mood, sleep, and journal screens, including editing existing mood and sleep records in the calendar.
- `features/habits` now supports effective-dated schedules and local overlays for existing habits. The same progress calculation drives the habit screen, Today, and the Life Calendar. A linked habit reads from its corresponding metric or legacy repository, so a water log or completed priority contributes without a second entry.
- A Hive day record is written as a single operation. Same-day writes serialize through its repository. The Firestore sync service uses the legacy habit repositories, while the app reads the effective view of both stores. Personal data deletion drains daily writes before clearing the stores and refreshing their providers. [Database schema](DATABASE_SCHEMA.md)

## Further extension

- Keep feature repositories and forms responsible for their own records. Expand `features/habits` in place. Keep the central category IDs stable and add dedicated routine, priority, and calendar code only where the existing features have no matching responsibility.
- Expose date-range and day-key queries at the repository boundary. Riverpod providers should derive compact daily and calendar views and watch the data each section uses. Use existing lists for small stores, measure large histories, and add lazy rendering and incremental queries or indexes when the measurements justify them.
- Represent a recorded local day separately from a UTC instant. Store the chosen day for a historical entry and UTC start and end times for timed events. Reconstruct elapsed time from timestamps and accumulated pause state when adding focus and detox timers. Keep timezone and day-key conversion out of widgets. [Database schema](DATABASE_SCHEMA.md)
- Keep a single source per metric. A linked hydration habit derives its day value from water records. Today, the calendar, and Insights consume the same value. Routine drafts hold either an unsaved answer or a link to the saved source. Use stable write IDs on retries.
- Keep optional native integrations behind capability checks in the corresponding feature. Place import deduplication in the repository. Favor local writes and local reports. Review ownership and consent before expanding existing cloud mappings.
- Reuse shared navigation and components. Keep Today scannable with grouped sections and visible quick actions. Color and icons supplement text and accessible values. Cover empty, loading, and persistence error states on the normal app routes.

## Limits to measure

Existing providers often read full boxes and allocate or sort lists. Today now reads sleep from the selected day and displays an unrecorded value when that day has no session. Full Firestore collections and long local histories still warrant profiling. The eight bundled audio files total 102.4 MiB. [Feature matrix](FEATURE_MATRIX.md) · [Privacy and security](PRIVACY_AND_SECURITY.md)
