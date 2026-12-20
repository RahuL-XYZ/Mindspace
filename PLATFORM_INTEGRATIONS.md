# Mindspace platform integrations

## Current project configuration

| Target | Repository evidence |
| --- | --- |
| Android | Application ID `com.mindspace.mindspace`, compile SDK 37, Java 17 targets, Firebase Google Services plugin, local notification receivers, and media playback foreground service. Release uses debug signing. |
| iOS | Runner has background audio configured. The checked local Firebase configuration supplies Android only. No HealthKit or Family Controls capability is configured in the iOS runner. |
| macOS, Windows, Linux, and web | Runner projects are present. The soundscape service has native and web paths. The checked local Firebase configuration cannot bootstrap these targets through the current `main.dart`. Runner presence alone gives no runtime verification. |

[Android configuration](android/app/build.gradle.kts) · [Android manifest](android/app/src/main/AndroidManifest.xml) · [iOS configuration](ios/Runner/Info.plist) · [Startup](lib/main.dart)

## Integration evaluation

| Integration | Feasibility and fallback |
| --- | --- |
| Android Health Connect | Check availability at runtime and request only the data types selected for import. It is built into Android 14 and later and may require a separate app on supported older devices. Test importing steps, activity duration, sleep, workouts, body weight, and energy expenditure individually. Keep the corresponding manual entries available. [Health Connect availability](https://developer.android.com/health-and-fitness/health-connect/availability) |
| Apple HealthKit | Requires a HealthKit capability and per-type authorization. An empty read can also reflect restricted access. Use manual entry and show the date and source of the last successful import. [HealthKit authorization](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data) |
| Android UsageStatsManager | Most device-wide usage queries need `PACKAGE_USAGE_STATS` and a user grant in Android Settings. Validate availability, accuracy and date grouping on actual devices. Keep short-form content, user-defined usage intent, and unlock metrics manual unless the chosen API can reliably supply the specific value. [UsageStatsManager](https://developer.android.com/reference/android/app/usage/UsageStatsManager.html) |
| iOS Screen Time | Evaluate FamilyControls authorization and DeviceActivity extensions with real provisioning. Apple requires approval for Family Controls distribution and its relevant extensions. The specific `DeviceActivityData.activityData` export API requires an additional entitlement and documents EU device and Apple Account availability for customer installations. Retain manual usage everywhere. [Family Controls distribution](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement) · [DeviceActivityData](https://developer.apple.com/documentation/deviceactivity/deviceactivitydata/activitydata%28filteredby%3Ausing%3A%29) |
| Notifications | Reuse the local scheduler, timezone detection, and reminder preferences. Check OS authorization and quiet hours, and test rescheduling across timezone changes and reboot. A user can still open Today and complete opted-in routines manually. [Notification service](lib/core/services/notification_service.dart) |
| Home widgets | Evaluate native Android App Widgets and iOS WidgetKit with small user-selected summaries. Verify target setup, refresh cadence, and the privacy of content visible outside the app. [WidgetKit](https://developer.apple.com/documentation/widgetkit) |
| Data export | The existing `share_plus` dependency can hand off files on supported targets. Validate versioned JSON and structured CSV first. Evaluate PDF generation against chart, accessibility, and platform needs. |

Phase 6 should verify package maintenance and compatibility against the pinned SDK and native targets before adding dependencies. Use stable source IDs for imported records. Test overlap with manual entries, revoked access, offline use, and empty results. Each capability needs device-level evidence before automatic collection is exposed to users.
