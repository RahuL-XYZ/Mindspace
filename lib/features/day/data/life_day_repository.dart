import 'package:hive/hive.dart';

import '../../../core/utils/date_utils.dart';
import 'life_day.dart';

class LifeDayRepository {
  LifeDayRepository(this._box);

  final Box<Map> _box;
  final _pending = <String, Future<void>>{};
  bool _clearing = false;

  LifeDay read(String key) {
    final value = _box.get(key);
    return value == null ? const LifeDay() : LifeDay.fromMap(value);
  }

  Future<void> update(String key, LifeDay Function(LifeDay) edit) async {
    if (_clearing) throw StateError('Data erase is in progress');
    final date = AppDateUtils.parseDay(key);
    if (date == null || date.isAfter(AppDateUtils.addDays(DateTime.now(), 1))) {
      throw ArgumentError.value(key, 'day');
    }
    final previous = _pending[key];
    final write = _write(key, previous, edit);
    _pending[key] = write;
    try {
      await write;
    } finally {
      if (identical(_pending[key], write)) _pending.remove(key);
    }
  }

  Future<void> _write(
    String key,
    Future<void>? previous,
    LifeDay Function(LifeDay) edit,
  ) async {
    if (previous != null) {
      try {
        await previous;
      } catch (_) {
        // The next operation uses the last value retained by Hive.
      }
    }
    final day = edit(read(key));
    final future = AppDateUtils.parseDay(key)!
        .isAfter(AppDateUtils.dateOnly(DateTime.now()));
    if ((future &&
            (day.water.isNotEmpty ||
                day.metrics.isNotEmpty ||
                day.checkIns.isNotEmpty ||
                day.events.isNotEmpty)) ||
        day.priorities.length > 3 ||
        day.priorities.any(
          (item) => item.title.trim().isEmpty || item.title.length > 120,
        ) ||
        day.events.values.any(
          (label) => label.trim().isEmpty || label.length > 240,
        ) ||
        day.priorities.map((item) => item.id).toSet().length !=
            day.priorities.length ||
        day.water.any(
          (entry) => entry.millilitres < 1 || entry.millilitres > 10000,
        ) ||
        day.water.map((entry) => entry.id).toSet().length != day.water.length ||
        day.metrics.entries.any(
          (entry) => entry.value < 0 || entry.value > entry.key.maximum,
        )) {
      throw ArgumentError('Invalid daily record');
    }
    await _box.put(key, day.toMap());
  }

  Future<void> duringErase(Future<void> Function() erase) async {
    _clearing = true;
    try {
      await Future.wait(
        _pending.values.map((write) => write.catchError((Object _) {})),
      );
      await erase();
    } finally {
      _clearing = false;
    }
  }
}
