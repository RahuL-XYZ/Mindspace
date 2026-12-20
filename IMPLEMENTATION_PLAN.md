# Mindspace Personal Life OS implementation plan

## Phase 0 findings

Mindspace is a feature-organized Flutter app. Riverpod connects screens and typed Hive repositories. GoRouter provides five stateful tabs and standalone detail routes. Firebase Auth and Firestore provide existing account and sync features. The existing app already has mood history, two journals, guided exercises, sleep, habits, reminders, and a complete offline soundscape player. [Architecture](ARCHITECTURE.md) · [Feature inventory](FEATURE_MATRIX.md)

The first gap is the daily recording workflow. Home summarizes several existing records, but only part of the screen follows the date picker. Habit tracking is binary and daily. There is no shared daily plan, routine draft, or timeline across features. The next largest gap is account ownership. Legacy local boxes are device-wide and can be uploaded when a different account signs in. [Privacy and security](PRIVACY_AND_SECURITY.md)

## Phase 1 navigation

| Tab | Changes and existing access |
| --- | --- |
| Today | Keep `/` and grow `HomeScreen` into the date-driven dashboard. Keep mood and Calm quick actions and add priorities, routines, and quick logging. |
| Track | Add `/track` with Physical Health, Mental Wellness, Digital Discipline, Career and Productivity, Financial Wellness, Relationships and Happiness, and Personal Development. Keep `/habits`, `/sleep`, `/mood/history`, `/exercises`, and `/soundscapes` reachable. Show logging actions when the corresponding feature is implemented. |
| Journal | Keep `/journal`, its thought and daily tabs, and existing create, detail, and edit paths. Extend the journal in later phases. |
| Insights | Keep `/insights` and its wellness reports. Add an entry to the shared Life Calendar at `/calendar`, also accessible from Today. |
| Profile | Keep `/profile`, `/auth`, and `/profile/notifications`. Place dashboard and routine preferences here. |

Keep the indexed shell, onboarding guard, and shell-level soundscape mini-player. Update tab selection and scroll behavior together with the route changes. Preserve standalone routes for existing deep links and verify navigation back to the originating tab.

## Phase 1 delivery order

1. Capture legacy Hive fixtures and define a local calendar-day key. Extend the existing habit domain and persistence boundary using the [migration strategy](DATABASE_SCHEMA.md). Verify that sync and personal data erase respect the new storage boundary.
2. Add scheduling, quantitative and reduction targets, skip and rest-day states, historical edit operations, and current and best streaks. Derive progress from dated records. Keep unscheduled, paused, and planned rest days out of the denominator and distinguish unknown readings from logged zeroes.
3. Add the seven category definitions, Track navigation, and date-driven Today summaries. Persist dashboard section visibility and order. Reuse existing mood, sleep, and journal forms where they meet the selected-date workflow. Introduce canonical quick-log records for Phase 1 inputs that lack a repository, including water.
4. Add date-keyed morning and evening drafts with optional questions, per-question skips, completion state, and persisted question preferences. Keep the daily intention, achievements, and reflection attached to their source records. Use one daily priority store for Today and both routines. Validate the three-item limit and allow edits and completion. Link routines to existing source records or create one dated source record when the user chooses to log it.
5. Assemble a monthly, weekly, and daily calendar using the available repositories. Link rows to the existing editors and route new or historical logs through the selected day. Show mood and habit indicators independently. Verify cold restart, offline recording, light and dark themes, and legacy feature regressions before requesting Phase 1 review.

More detailed task recurrence, measurements, session timers, and reports belong to their roadmap phases. Today should read those metrics when their sources exist. An unrecorded or unavailable value should never appear as zero or inherit a different day's reading.

The Phase 1 implementation follows this order. The new manual health and productivity values are day summaries. Task recurrence and subtasks, sleep and water goals, background timers, and per-habit notification delivery remain scheduled for later phases. [Implementation progress](IMPLEMENTATION_PROGRESS.md) · [Testing report](TESTING_REPORT.md)

## Phase roadmap

| Phase | Delivery | Review evidence |
| --- | --- | --- |
| 0 · Baseline | Repository inventory, compatibility and risk review, schema proposal, test and build baseline | Current verification in [Testing report](TESTING_REPORT.md) |
| 1 · Daily foundation | Habits, seven categories, Today, Track, quick logs, both routines, three daily priorities, Life Calendar, and offline storage | Legacy fixture readable. Drafts, history edits, and progress survive restart. Existing routes and audio stay reachable. |
| 2 · Mental and physical wellness | Mood and thought journal enhancements, gratitude, sleep and hydration goals and history, nutrition and saved meals, workouts and records, body measurements, meditation history and goals, soundscape session history | Cross-midnight sleep, separate estimated and verified nutrition, labeled missing data, and native audio controls verified |
| 3 · Productivity and digital discipline | Task management and recurrence, focus and detox timers, digital usage, learning, goals, reading, and challenges | Timer resumes from persisted state after pause, backgrounding, and restart. Tests cover task occurrence IDs and manual usage logging. |
| 4 · Finance and personal life | Expenses, income, savings, budgets, planned purchases, financial summaries, relationships, memories, and personal growth | Exact currency arithmetic, explicit currency grouping, date-filtered summaries, and privacy checks |
| 5 · Analytics | Reports from daily through yearly with quarterly and custom ranges, charts, consistency, life balance, and optional recommendations | Aggregate fixtures, accessible chart summaries, and sample-size and missing-data checks |
| 6 · Automation and integrations | Opt-in health and supported usage integrations, notification extensions, home widgets, export and restore, and a future AI interface | Permission and unavailability fallback, import idempotency, restore recovery, and device verification. [Platform integrations](PLATFORM_INTEGRATIONS.md) |
| 7 · Production readiness | Account isolation, storage protection and app lock, dependency and license review, accessibility, profiling, and release verification. Address privacy gates before expanding cloud access. | Release signing, staging account and sync tests, platform regression matrix, and production build evidence |

Use the phase review gates from the brief. Each phase records changed files, migrations, dependencies, executed checks, limitations, and manual verification steps in [Implementation progress](IMPLEMENTATION_PROGRESS.md).

## Dependencies and constraints

Phase 1 can use the installed Riverpod, GoRouter, Hive, SharedPreferences, intl, uuid, timezone, fl_chart, and Flutter test toolchain. Use Hive for personal records and SharedPreferences for small UI preferences. Keep the current audio libraries, notification service, and Firebase setup. Add the Flutter SDK integration test package when the Phase 1 device workflow warrants it and can be run. Secure storage and local authentication, native health and usage, widgets, and optional PDF generation require a compatibility and license review in their delivery phase. The app already uses `share_plus`, which can provide an export handoff when the file formats are implemented.

Phase 1 depends on proving that new records stay local and that legacy data survives upgrades and partial writes. Later production gates cover account ownership, sync deletion conflicts, offline bootstrap, signing, and native permissions. The debug build and widget tests cover different surfaces, so both results belong in each applicable review. [Privacy and security](PRIVACY_AND_SECURITY.md) · [Testing report](TESTING_REPORT.md)
