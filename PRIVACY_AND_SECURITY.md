# Mindspace privacy and security

## Current findings

| Finding | Impact and planned work |
| --- | --- |
| Device-wide Hive boxes and automatic sync after sign-in | A second account on a shared device can receive legacy records from the first account through initial sync. Firestore rules restrict access to the destination UID but cannot establish where a local record came from. Define guest and account storage ownership and explicit adoption of legacy records before expanding sync. |
| Local boxes have no application-supplied encryption key | Review local storage, device backup and recovery, and keys before production. Define platform-backed key storage, app lock behavior, and a recoverable upgrade for existing data. |
| Single-record cloud deletes leave no durable deletion marker | A stale client can upload older records after reconnect. Add versioned deletion and conflict handling and test interrupted sync before making stronger cloud guarantees. |
| Personal data erasure exists but is distinct from account deletion | The current flow drains sync, tracks a pending request bound to the account, and clears records in the existing stores. Include every new store and any attachment files in the local erase path. Implement account deletion and reauthentication in a future phase. |
| Firebase and push initialization precede first UI in this working tree | Generated Firebase configuration and network-dependent initialization are part of startup. Test cold launch without network or permissions. Review push timing with the existing startup change in place. |
| Push registration and Android release setup need review | The current registration model stores a token for an account and can retain it after sign-out. Review installation ownership and token revocation. Android release currently uses the debug key, and backup exclusions require a decision before release. |

[Previous code audit](CODE_AUDIT_REPORT.md) · [Auth provider](lib/features/auth/providers/auth_provider.dart) · [Sync controller](lib/features/sync/providers/sync_provider.dart) · [Firestore rules](firestore.rules) · [Android build setup](android/app/build.gradle.kts)

## Phase 1 privacy behavior

- New habit definitions, local habit settings and measurements, check-in drafts, intentions, priorities, and timeline events use local boxes. Firestore full sync uses its own legacy-only habit repository. Saving an existing mood, sleep, or journal form from Today or a routine uses that form's existing cloud settings.
- Personal-data erasure clears the three new stores and refreshes the app's daily data providers. Erase tests use only temporary fixture data. Use a separate test installation or isolated data directory when checking release upgrades and erasure manually.
- Keep notes, journals, finance, and health data out of logs, crash breadcrumbs, telemetry, and lock-screen notifications. Store only small preferences in SharedPreferences. Ask for optional permissions from the feature that needs them.
- Make future export and restore user-initiated. Preview the included categories and dates, validate the complete import before writing, and require explicit confirmation for destructive replacement. Scope exports to the active local profile when profile isolation exists.

Before distributing sensitive features, verify ownership by switching between two staging accounts, simulate a stale client reconnecting after deletion, exercise denied permissions and offline startup, and review app-lock recovery and local backup policy. Any optional future AI integration requires informed consent before external transfer of private data. Phase 0 used repository inspection and local test doubles for privacy findings. [Testing report](TESTING_REPORT.md) · [Platform integrations](PLATFORM_INTEGRATIONS.md)
