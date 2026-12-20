/// Pure guard that detects when a different account signs into a device
/// that already has local wellness data owned by a previous account.
///
/// Prevents silent cross-account uploads until explicit user confirmation
/// or local-data erasure occurs.
enum AccountOwnershipStatus {
  /// No previous owner recorded, or the signed-in user matches the owner.
  allowed,

  /// A different user signed in than the recorded local data owner.
  accountMismatch,
}

class AccountOwnershipResult {
  const AccountOwnershipResult({
    required this.status,
    this.previousUid,
    this.currentUid,
  });

  final AccountOwnershipStatus status;
  final String? previousUid;
  final String? currentUid;

  bool get isMismatch => status == AccountOwnershipStatus.accountMismatch;
}

class AccountIsolationGuard {
  const AccountIsolationGuard._();

  static const String prefsKeyLastOwnerUid = 'mindspace_local_owner_uid';

  static AccountOwnershipResult evaluate({
    required String? recordedOwnerUid,
    required String? activeUid,
  }) {
    if (recordedOwnerUid == null ||
        recordedOwnerUid.isEmpty ||
        activeUid == null ||
        activeUid.isEmpty ||
        recordedOwnerUid == activeUid) {
      return AccountOwnershipResult(
        status: AccountOwnershipStatus.allowed,
        previousUid: recordedOwnerUid,
        currentUid: activeUid,
      );
    }
    return AccountOwnershipResult(
      status: AccountOwnershipStatus.accountMismatch,
      previousUid: recordedOwnerUid,
      currentUid: activeUid,
    );
  }
}
