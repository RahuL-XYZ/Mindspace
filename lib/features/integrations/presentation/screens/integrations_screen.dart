import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/database/hive_database.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/providers/life_day_provider.dart';
import '../../../life_finance/providers/finance_provider.dart';
import '../../../productivity/providers/productivity_provider.dart';
import '../../../profile/providers/settings_provider.dart';
import '../../../wellness/providers/wellness_provider.dart';
import '../../data/export_backup_service.dart';

class IntegrationsScreen extends ConsumerStatefulWidget {
  const IntegrationsScreen({super.key});

  @override
  ConsumerState<IntegrationsScreen> createState() => _IntegrationsScreenState();
}

class _IntegrationsScreenState extends ConsumerState<IntegrationsScreen> {
  static const _quietEnabledKey = 'notif_quiet_enabled';
  static const _quietStartKey = 'notif_quiet_start';
  static const _quietEndKey = 'notif_quiet_end';
  static const _genericLockKey = 'notif_generic_lock_copy';

  final _backupService = ExportBackupService();

  Map<String, Box<Map>> _localBoxes() => {
    HiveDatabase.lifeDayBoxName: HiveDatabase.lifeDayBox,
    HiveDatabase.wellnessBoxName: HiveDatabase.wellnessBox,
    HiveDatabase.productivityBoxName: HiveDatabase.productivityBox,
    HiveDatabase.financeBoxName: HiveDatabase.financeBox,
  };

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final quietEnabled = prefs.getBool(_quietEnabledKey) ?? false;
    final quietStart = prefs.getInt(_quietStartKey) ?? 22;
    final quietEnd = prefs.getInt(_quietEndKey) ?? 7;
    final genericLock = prefs.getBool(_genericLockKey) ?? true;

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Backup & integrations'),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          const SectionHeader(title: 'Export & restore'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export JSON backup'),
                  subtitle: const Text(
                    'Versioned backup of local daily, wellness, productivity, and finance records',
                  ),
                  onTap: _exportJson,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Export CSV summary'),
                  subtitle: const Text(
                    'Finance transactions in safe RFC-4180 CSV format',
                  ),
                  onTap: _exportFinanceCsv,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Restore from JSON'),
                  subtitle: const Text(
                    'Validates schema version and skips existing keys safely',
                  ),
                  onTap: _showRestoreDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Notification privacy'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Generic lock-screen copy'),
                  subtitle: const Text(
                    'Avoid showing private mood, journal, or finance text on locked screens',
                  ),
                  value: genericLock,
                  onChanged: (v) async {
                    await prefs.setBool(_genericLockKey, v);
                    if (mounted) setState(() {});
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Quiet hours'),
                  subtitle: Text(
                    quietEnabled
                        ? 'Paused from $quietStart:00 to $quietEnd:00'
                        : 'Disabled',
                  ),
                  value: quietEnabled,
                  onChanged: (v) async {
                    await prefs.setBool(_quietEnabledKey, v);
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Platform & AI boundaries'),
          const AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.health_and_safety_outlined),
                  title: Text('Health Connect / HealthKit'),
                  subtitle: Text(
                    'Unavailable in this build. Manual logging remains active.',
                  ),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.screen_lock_portrait_outlined),
                  title: Text('Automatic screen time'),
                  subtitle: Text(
                    'Requires native OS usage permission. Use manual Digital Usage log.',
                  ),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.widgets_outlined),
                  title: Text('Home screen widgets'),
                  subtitle: Text(
                    'Snapshot schema ready for Android AppWidget / iOS WidgetKit.',
                  ),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.auto_awesome_outlined),
                  title: Text('AI coach interface'),
                  subtitle: Text(
                    'Running offline local heuristics. No remote AI key configured.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportJson() async {
    try {
      final json = _backupService.exportJson(_localBoxes());
      await SharePlus.instance.share(
        ShareParams(text: json, subject: 'Mindspace backup (v1)'),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export JSON backup.')),
        );
      }
    }
  }

  Future<void> _exportFinanceCsv() async {
    try {
      final txs = ref.read(financeRepositoryProvider).getAllTransactions();
      final csv = ExportBackupService.encodeCsv(
        ['dayKey', 'type', 'category', 'title', 'amountMinor', 'currency'],
        [
          for (final tx in txs)
            [
              tx.dayKey,
              tx.type.name,
              tx.category.name,
              tx.title,
              tx.amountMinor,
              tx.currencyCode,
            ],
        ],
      );
      await SharePlus.instance.share(
        ShareParams(text: csv, subject: 'Mindspace finance export'),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export CSV summary.')),
        );
      }
    }
  }

  Future<void> _showRestoreDialog() async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from JSON'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste Mindspace v1 backup JSON...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      final result = await _backupService.restoreJson(raw, _localBoxes());
      ref.read(lifeDayRevisionProvider.notifier).state++;
      ref.read(wellnessRevisionProvider.notifier).state++;
      ref.read(productivityRevisionProvider.notifier).state++;
      ref.read(financeRevisionProvider.notifier).state++;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored ${result.restoredCount} records '
              '(${result.skippedCount} skipped).',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid backup: ${e.message}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restore failed. Existing data kept.')),
        );
      }
    }
  }
}
