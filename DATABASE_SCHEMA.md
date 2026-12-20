# Mindspace database schema and migration

## Existing storage

| Hive box | Type ID | Record and key |
| --- | --- | --- |
| `mood_entries` | 0 | `MoodEntry`, keyed by entry ID. Stores level, tags, optional notes, intensity, and creation time. |
| `thought_entries` | 1 | `ThoughtEntry`, keyed by entry ID. Stores triggers, emotions, intensity, reflection and evidence, with creation and update times. |
| `journal_entries` | 2 | `JournalEntry`, keyed by entry ID. Stores content, optional guided reflections including gratitude, and creation and update times. |
| `habits` | 3 | `Habit`, keyed by habit ID. Stores name, active flag, and creation time. |
| `habit_completions` | 4 | `HabitCompletion`, keyed by `<habitId>_<yyyyMMdd>`. Stores habit ID, date, and completion flag. |
| `sleep_entries` | 5 | `SleepEntry`, keyed by entry ID. Stores bedtime, wake time, duration in hours, quality, and the date assigned by the sleep tracker. |

The current Hive initializer registers the adapters and opens the boxes before rendering the app. It can seed six defaults when the habits box is empty, except when the personal-data deletion marker instructs it to skip seeding. Firestore mirrors legacy records through its own mapping, using timestamp fields in milliseconds. SharedPreferences is used for app settings and the personal-data deletion marker. [Hive registry](lib/core/database/hive_database.dart) · [Habit repository](lib/features/habits/data/repositories/habit_repository.dart) · [Firestore service](lib/features/sync/data/firestore_sync_service.dart)

## Phase 1 records

| Record | Identity and content |
| --- | --- |
| Life category | Stable IDs for the seven built-in categories. Local display preferences refer to those IDs. |
| Habit | Extend `Habit` with description, category, icon and color references, valid dates, schedule, type, direction, target and unit, lifecycle history, reminder preference, optional notes, and an optional link to a compatible metric. Preserve legacy IDs. |
| Habit entry | One dated record per habit. Store an explicit status and a nullable measurement, with edits retaining the same date key. Legacy `true` means completed. Legacy `false` remains incomplete without inventing a numeric reading. |
| Daily routines | One draft per day and routine type. Store answers, skipped question IDs, links to canonical records, and draft or completed state. Record the selected day even if the draft finishes after midnight. |
| Priorities | One day record with at most three ordered tasks and stable item IDs. Keep summary and completion state in this shared source. Give later task management a reference to each task so a priority remains an assignment for a specific day. |
| Quick water entries | Stable record ID, calendar day, entry instant, and positive integer millilitres. Compute the day total from entries and reuse it in Phase 2. |
| Dashboard and routine preferences | Small settings for section order, visibility, and enabled questions. Keep personal answers and notes in typed records. |
| Manual metrics and life events | Energy, stress, sunlight, activity, focus, screen time, and personal events are stored in the selected day. A recorded zero is preserved. Tomorrow may carry priorities in advance. |

Phase 1 uses `life_habits_v1` for habit definitions and optional overlays, `life_habit_entries_v1` for new or locally enhanced entries, and `life_days_v1` for versioned maps keyed by `YYYY-MM-DD`. The habit adapters append fields under existing type IDs 3 and 4. There is no bulk rewrite. The day record is the atomic write unit for hydration, metrics, priorities, routine text and statuses, and events. The app derives routine values such as sleep and mood from their existing sources on the selected day, and it shares tomorrow's priority list with the corresponding Today view.

## Compatibility and recovery

1. Keep box names, Hive type IDs `0`–`5`, existing adapter field numbers, legacy completion keys, and cloud field names. Reserve unused IDs for new adapters in the registry. Add fields with explicit compatibility defaults. Keep pre-upgrade fixture files for all six boxes in the test workflow.
2. Open versioned local-only boxes for the new trackers, including new habits and their entries. Use the same habit models and shared logic across legacy and local-only boxes. For an existing habit, store private schedule or measurement extensions keyed by its stable IDs. The existing definition and binary completion remain readable through the existing stores. The repository resolves one habit and one effective daily value from these sources. Legacy Firestore reads, pushes, and full backfills use only the existing syncable stores, never the local-only boxes or extended fields.
3. Treat legacy active habits as daily binary habits when they have no configured schedule. Preserve inactive habits as paused and preserve recorded history even when legacy records predate inferred schedule bounds. Store effective dates for later schedule and lifecycle edits so past eligibility does not silently change. Link a dedicated tracker by explicit configuration, using stable IDs for known defaults where appropriate and avoiding guesses based on an editable name.
4. Store a version marker for new writes. Prefer additive reads and lazy defaults. Any materialized migration must use stable keys, validate converted records, and mark completion only after the target writes succeed. Leave original records in place. Test interruption before the marker, idempotent replay, and downgrade behavior for the legacy data. Stop on unknown newer versions without rewriting records.
5. Phase 1 writes a single day aggregate for routine and priority changes. Existing mood, sleep, and journal forms still write their own source record. Hive provides no general cross-box transaction. Personal-data erase clears the new boxes through the existing retryable erase flow. Future workflows that require a multi-box commit will need a recoverable operation design.

## Day and progress semantics

Use a validated local calendar-day key such as `YYYY-MM-DD` for the day the user chose. Store UTC timestamps for actual events and the recorded offset or timezone when needed to reconstruct local boundaries. Step by calendar day across DST and year boundaries. Attribute overnight sleep to its recorded wake day and calculate elapsed time from the two instants. Pin the legacy day from its existing date or completion key when interpreting old records. Test travelling across zones and a clock changing between capture and save.

Daily completion is the count of completed eligible habits divided by eligible scheduled habits. Paused, archived, out-of-range, unscheduled, and planned rest days are excluded. Keep elective skips visible and distinct from planned rest. Report unknown measurements separately and show an empty state when there are no eligible habits. A maximum-limit habit is complete only when an actual recorded value is within the limit, including a deliberately recorded zero. Show quantitative partial progress separately from the completed-habit percentage. Use the same eligibility function for the calendar and streaks.

Future imports require a unique source-and-record key, provenance, and an overlap policy for manual versus imported data. Finance should use integer minor units and an explicit currency code, with no implicit aggregation across currencies. Analytics and exports derive from raw source records. [Implementation plan](IMPLEMENTATION_PLAN.md)
