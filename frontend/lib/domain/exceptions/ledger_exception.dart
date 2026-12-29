/// Domain or local-storage exception surfaced by repositories and services.
class LedgerException implements Exception {
  /// Creates a [LedgerException].
  const LedgerException(this.message, {this.code});

  /// Human-readable error message shown to the user.
  final String message;

  /// Optional diagnostic category code (e.g. `INTEGRITY_LOCK`, `INSUFFICIENT_BALANCE`).
  final String? code;

  @override
  String toString() =>
      code == null ? 'LedgerException: $message' : 'LedgerException($code): $message';
}

