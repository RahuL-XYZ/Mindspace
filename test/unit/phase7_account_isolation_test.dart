import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/features/sync/data/account_isolation_guard.dart';

void main() {
  test('allows first sign-in and same account', () {
    expect(
      AccountIsolationGuard.evaluate(
        recordedOwnerUid: null,
        activeUid: 'user-a',
      ).isMismatch,
      isFalse,
    );
    expect(
      AccountIsolationGuard.evaluate(
        recordedOwnerUid: 'user-a',
        activeUid: 'user-a',
      ).isMismatch,
      isFalse,
    );
  });

  test('blocks when a different account signs into existing local data', () {
    final result = AccountIsolationGuard.evaluate(
      recordedOwnerUid: 'user-a',
      activeUid: 'user-b',
    );
    expect(result.isMismatch, isTrue);
    expect(result.previousUid, 'user-a');
    expect(result.currentUid, 'user-b');
  });

  test('allows signed-out state without flagging mismatch', () {
    expect(
      AccountIsolationGuard.evaluate(
        recordedOwnerUid: 'user-a',
        activeUid: null,
      ).isMismatch,
      isFalse,
    );
  });
}
