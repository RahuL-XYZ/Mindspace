import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/hive_database.dart';
import '../data/life_day.dart';
import '../data/life_day_repository.dart';

final lifeDayRepositoryProvider = Provider<LifeDayRepository>(
  (ref) => LifeDayRepository(HiveDatabase.lifeDayBox),
);

final lifeDayRevisionProvider = StateProvider<int>((ref) => 0);

final lifeDayProvider = Provider.family<LifeDay, String>((ref, key) {
  ref.watch(lifeDayRevisionProvider);
  return ref.watch(lifeDayRepositoryProvider).read(key);
});

Future<void> editLifeDay(
  WidgetRef ref,
  String key,
  LifeDay Function(LifeDay) edit,
) async {
  final revision = ref.read(lifeDayRevisionProvider.notifier);
  await ref.read(lifeDayRepositoryProvider).update(key, edit);
  revision.state++;
}
