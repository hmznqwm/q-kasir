/// Persisted POS configuration stored locally in SQLite.
class LedgerSettings {
  /// Creates a [LedgerSettings].
  const LedgerSettings({
    required this.merchantName,
    required this.shiftLabel,
    required this.terminalId,
    required this.targetKasKecilIdr,
    required this.updatedAt,
  });

  /// Store name shown across headers and receipts.
  final String merchantName;

  /// Active cashier shift label.
  final String shiftLabel;

  /// Terminal identifier string.
  final String terminalId;

  /// Target physical cash balance in Rupiah.
  final int targetKasKecilIdr;

  /// Last update timestamp string.
  final String updatedAt;
}

/// Manages local POS settings stored on device.
abstract interface class SettingsRepository {
  /// Loads the persisted [LedgerSettings] row.
  Future<LedgerSettings> fetchSettings();

  /// Updates `target_kas_kecil_idr` in local storage.
  Future<LedgerSettings> updateTargetKasKecil(int targetIdr);

  /// Updates active cashier shift label or terminal ID in local storage.
  Future<LedgerSettings> updateShift({
    String? shiftLabel,
    String? terminalId,
  });
}
