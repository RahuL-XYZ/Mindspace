# Mindspace testing report

## Phase 0 baseline · 20 December 2026

Validation used Flutter 3.50.1 and Dart 3.14.0 on Windows against the existing working tree, including the local `lib/main.dart` change. Flutter SDK access required running the checks with the installed SDK and Java outside the default sandbox. The Flutter subcommands below ran through the installed Flutter tool snapshot. The dependency lockfile and Dart sources were left as found.

| Check | Result |
| --- | --- |
| `flutter analyze --no-pub --no-fatal-infos` | Exit 0. 91 informational findings, with zero warnings or errors. The findings are Material and Firebase Messaging deprecations and an initializing-formal lint. |
| `flutter test --no-pub --reporter expanded` | Exit 0. All 48 tests across 11 test files passed. |
| `flutter build apk --debug --no-pub` | Exit 0. Gradle `assembleDebug` succeeded in the existing build tree. The APK retained its pre-existing modification timestamp. This run establishes an incremental build baseline. [Debug APK](build/app/outputs/flutter-apk/app-debug.apk) |
| APK contents | Archive inspection found all eight images and all eight recordings declared for soundscapes. |
| `dart format --output=none --set-exit-if-changed lib test` | Exit 1. The formatter identified existing differences in 16 of 119 checked files. This was a read-only check. |

Existing tests cover repository CRUD, an overnight sleep calculation, binary habits and streaks, wellness analytics, DST-safe reminders, theme switching and persistence, onboarding and navigation, narrow screens at large text sizes, journaling, local data erasure and recovery, and audio catalog and playback state using test doubles. [Test directory](test)

No fresh device run, live Firebase writes, push delivery, release signing, Apple build, or browser/desktop runtime check was performed in this phase. The previous audit records an Android emulator smoke test against the earlier build. [Previous code audit](CODE_AUDIT_REPORT.md)

## Manual baseline verification

1. On a clean Android test installation, deny notification permission and launch in airplane mode. Verify that onboarding reaches Home and observe the time to first screen. Confirm each tab opens and the system back action returns from detail screens.
2. Use sample records to log mood, edit a daily journal entry, complete a habit, and add an overnight sleep session. Restart the app and verify each record is present, then check mood history, sleep history, and Insights. Switch between light, dark, and system appearance and increase text size.
3. Open Calm and start a bundled soundscape offline. Switch tabs, use the mini-player, and check favorites, looping, and the sleep timer. Test headset or system media interruptions on a supported device.

## Phase 1 verification coverage

| Check | Result |
| --- | --- |
| Phase 0 regression before changes | All 48 existing tests passed. |
| Targeted formatting | `dart format --output=none --set-exit-if-changed` passed on 44 Phase 1 Dart files. |
| `flutter analyze --no-pub --no-fatal-infos` | Exit 0. 105 informational findings with zero warnings or errors. |
| `flutter test --no-pub --reporter expanded` | Exit 0. All 55 tests passed across 12 files. |
| `flutter build apk --debug --no-pub` | Exit 0. Android Gradle `assembleDebug` rebuilt the debug APK. [Debug APK](build/app/outputs/flutter-apk/app-debug.apk) |
| APK contents | The rebuilt package contains all eight bundled soundscape images and eight audio tracks. |

| Test layer | Cases |
| --- | --- |
| Unit | Daily and selected-weekday schedules, date bounds, missed and rest days, unknown and explicit zero values, partial and maximum goals, streaks, and day keys across DST and month/year boundaries. |
| Repository and migration | Reopen fixtures from the current boxes, preserve IDs and old data, retry interrupted writes, prevent duplicate logging on retries, isolate local-only records from remote sync, and verify new records participate in personal-data erase. |
| Widget | Today and Track navigation, selected date applied throughout, theme and large text, quick logging, routine drafts and skipped questions, priority limits, empty states, and persistence errors. |
| App-flow widgets | Create and complete a local habit, quick-log water, reopen the same day in the calendar, save a morning draft, and complete an evening routine. Existing tests exercise navigation to Calm, legacy journals, appearance, small screens, and soundscape playback state. |

Later-phase coverage includes nutrition totals and provenance, exact money and currency handling, timer recovery, analytics aggregation, validated backup and restore, and permission-denied operation on supported devices. [Implementation plan](IMPLEMENTATION_PLAN.md)

## Manual Phase 1 verification

1. Install the debug build on an emulator or test phone. Enable airplane mode, deny the Android notification prompt if shown, and finish onboarding. Verify Today, Track, Journal, Insights, and Profile. Open Calm from Today, play a bundled soundscape, then return to Today and check that the mini-player remains usable.
2. Select yesterday in Today and log water, mood, and sleep on that day. Confirm the records appear under yesterday in Life Calendar and that today's sleep remains unrecorded when it has no session. Try editing yesterday's water and mood from the calendar detail list.
3. In Track, create a 500 mL minimum habit with Water as the source. Add 250 mL twice from Today and verify the habit advances from partial to complete. Create a 30-minute maximum screen time habit, confirm an empty day is unrecorded, then log zero explicitly. Set a different habit's day to rest and verify its exclusion from daily totals.
4. Save a morning draft with an intention, skip a question, and complete the evening routine. Add a priority for tomorrow. Restart offline and verify today's draft can resume, the evening remains complete, and tomorrow's priority appears when the date changes.
5. In Profile → Daily preferences, hide and reorder Today sections and disable a check-in question. Switch between light, dark, and system themes. Verify the preferences survive restart and the forms and calendar remain usable at larger text sizes.
6. If testing erasure, use synthetic records on a disposable installation. Confirm local erasure clears both the legacy and Phase 1 stores across restart, while appearance preferences are retained. Test live cloud behavior only in a separately configured staging environment.
