import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../insights/data/life_analytics.dart';

/// Opt-in boundary for native health integrations (e.g. Health Connect / HealthKit).
abstract interface class HealthDataIntegration {
  Future<bool> isAvailable();
  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<int?> fetchStepsForDay(String dayKey);
}

/// Safe default fallback when no native health plugin is installed/authorized.
class UnavailableHealthIntegration implements HealthDataIntegration {
  const UnavailableHealthIntegration();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<int?> fetchStepsForDay(String dayKey) async => null;
}

/// Opt-in boundary for native digital usage integrations (e.g. Android UsageStatsManager).
abstract interface class UsageStatsIntegration {
  Future<bool> isAvailable();
  Future<bool> hasPermission();
  Future<int?> fetchScreenTimeMinutes(String dayKey);
}

class UnavailableUsageStatsIntegration implements UsageStatsIntegration {
  const UnavailableUsageStatsIntegration();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<int?> fetchScreenTimeMinutes(String dayKey) async => null;
}

/// Future AI coaching interface kept cleanly decoupled from UI and storage.
abstract interface class AiCoachInterface {
  bool get isRemoteConfigured;
  String summarizeReport(AnalyticsReport report);
}

/// Offline deterministic implementation backed by Phase 5 analytics rules.
class LocalHeuristicAiCoach implements AiCoachInterface {
  const LocalHeuristicAiCoach();

  @override
  bool get isRemoteConfigured => false;

  @override
  String summarizeReport(AnalyticsReport report) {
    final rec = report.recommendations.first;
    return '${report.accessibleSummary} Suggestion: $rec';
  }
}

/// Notification privacy & quiet-hours extension settings.
@immutable
class NotificationPrivacySettings {
  const NotificationPrivacySettings({
    this.quietHoursEnabled = false,
    this.quietStartHour = 22,
    this.quietEndHour = 7,
    this.genericLockScreenCopy = true,
  });

  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final bool genericLockScreenCopy;

  bool isQuietAtHour(int hour) {
    if (!quietHoursEnabled) return false;
    final h = hour % 24;
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour < quietEndHour) {
      return h >= quietStartHour && h < quietEndHour;
    }
    return h >= quietStartHour || h < quietEndHour;
  }

  NotificationPrivacySettings copyWith({
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? genericLockScreenCopy,
  }) => NotificationPrivacySettings(
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietStartHour: quietStartHour ?? this.quietStartHour,
    quietEndHour: quietEndHour ?? this.quietEndHour,
    genericLockScreenCopy:
        genericLockScreenCopy ?? this.genericLockScreenCopy,
  );
}

/// Compact snapshot schema for future Android AppWidget / iOS WidgetKit integration.
@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.dayKey,
    required this.habitsCompleted,
    required this.habitsEligible,
    this.waterMl,
    this.moodLabel,
  });

  final String dayKey;
  final int habitsCompleted;
  final int habitsEligible;
  final int? waterMl;
  final String? moodLabel;

  String toJson() => jsonEncode({
    'version': 1,
    'dayKey': dayKey,
    'habitsCompleted': habitsCompleted,
    'habitsEligible': habitsEligible,
    'waterMl': waterMl,
    'moodLabel': moodLabel,
  });
}
