/// Direction of a cashflow entry relative to store balances.
enum TransactionDirection {
  /// Money entering cash drawer or QRIS merchant balance.
  inflow('IN'),

  /// Money leaving cash drawer or QRIS merchant balance.
  outflow('OUT');

  const TransactionDirection(this.apiValue);

  /// Backend wire representation.
  final String apiValue;

  /// Parses an API string into [TransactionDirection].
  static TransactionDirection fromApi(String value) {
    return values.firstWhere(
      (item) => item.apiValue == value,
      orElse: () => TransactionDirection.inflow,
    );
  }
}

/// Payment instrument used by a ledger entry.
enum PaymentMethod {
  /// Physical cash drawer (`CASH`).
  cash('CASH'),

  /// Static QRIS merchant wallet (`QRIS`).
  qris('QRIS');

  const PaymentMethod(this.apiValue);

  /// Backend wire representation.
  final String apiValue;

  /// Parses an API string into [PaymentMethod].
  static PaymentMethod fromApi(String value) {
    return values.firstWhere(
      (item) => item.apiValue == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

/// Date range presets supported by Riwayat Kas filters.
enum HistoryRange {
  /// Only entries on the active WIB calendar day.
  today('today', 'HARI INI'),

  /// Last 7 days including today.
  week('7d', '7 HARI'),

  /// Explicit start/end calendar dates.
  custom('custom', 'TANGGAL'),

  /// Unbounded history.
  all('all', 'SEMUA');

  const HistoryRange(this.apiValue, this.label);

  /// Backend query parameter value.
  final String apiValue;

  /// User-facing uppercase chip label.
  final String label;
}

/// Category filter tabs on the Riwayat Kas screen.
enum HistoryCategoryFilter {
  /// Every entry (IN + OUT).
  all('ALL', 'SEMUA'),

  /// Physical cash entries (`CASH`).
  cash('CASH', 'CASH'),

  /// QRIS entries (`QRIS`).
  qris('QRIS', 'QRIS'),

  /// Withdrawal / Tarik Kas Keluar entries.
  tarik('TARIK', 'TARIK');

  const HistoryCategoryFilter(this.apiValue, this.label);

  /// Backend query parameter value.
  final String apiValue;

  /// User-facing uppercase tab label.
  final String label;
}

/// SHA-256 append-only ledger hash chain verification status.
class IntegrityStatus {
  /// Creates an [IntegrityStatus].
  const IntegrityStatus({
    required this.valid,
    required this.checkedCount,
    required this.latestHash,
    this.brokenTxCode,
  });

  /// True when every entry in the chain matches its recomputed SHA-256 digest.
  final bool valid;

  /// Total rows checked during verification.
  final int checkedCount;

  /// Digest of the newest ledger entry (`GENESIS` when empty).
  final String latestHash;

  /// First broken transaction code when tampering is detected.
  final String? brokenTxCode;
}

/// Metadata returned after uploading a QRIS transfer proof image.
class ProofUploadResult {
  /// Creates a [ProofUploadResult].
  const ProofUploadResult({
    required this.filename,
    required this.originalName,
    required this.sizeBytes,
    required this.url,
  });

  /// Safe server-assigned storage filename.
  final String filename;

  /// User-facing filename captured on upload.
  final String originalName;

  /// File byte count.
  final int sizeBytes;

  /// Relative API path to retrieve the proof image.
  final String url;
}

/// Input payload for creating a manual or preset ledger entry.
class CreateTransactionInput {
  /// Creates a [CreateTransactionInput].
  const CreateTransactionInput({
    required this.direction,
    required this.method,
    this.category = 'PENJUALAN',
    required this.title,
    required this.amountIdr,
    this.note = '',
    this.proofFilename,
    this.proofOriginalName,
    this.proofSizeBytes,
    this.qrisRef,
  });

  /// Cashflow direction (`IN` or `OUT`).
  final TransactionDirection direction;

  /// Payment channel (`CASH` or `QRIS`).
  final PaymentMethod method;

  /// Category code (`PENJUALAN`, `PRESET`, or `PENGELUARAN_UMUM`).
  final String category;

  /// Concise entry title displayed in lists.
  final String title;

  /// Positive transaction amount in whole Rupiah.
  final int amountIdr;

  /// Optional cashier note.
  final String note;

  /// Uploaded QRIS proof server filename, when applicable.
  final String? proofFilename;

  /// Original proof filename chosen by the cashier.
  final String? proofOriginalName;

  /// Size of the uploaded proof in bytes.
  final int? proofSizeBytes;

  /// Optional merchant reference identifier.
  final String? qrisRef;
}

/// Single immutable cashflow entry stored in SQLite.
class CashflowTransaction {
  /// Creates a [CashflowTransaction].
  const CashflowTransaction({
    required this.id,
    required this.txCode,
    required this.direction,
    required this.method,
    required this.category,
    required this.title,
    required this.amountIdr,
    required this.note,
    this.relatedTxCode,
    this.isVoided = false,
    this.hasProof = false,
    this.proofFilename,
    this.proofOriginalName,
    this.proofSizeBytes,
    this.proofUrl,
    this.qrisRef,
    this.qrisNspn,
    required this.status,
    required this.occurredAt,
  });

  /// Database primary key.
  final int id;

  /// Human-readable transaction code (e.g. `TX-IN-20261112-0014`).
  final String txCode;

  /// Cashflow direction.
  final TransactionDirection direction;

  /// Payment channel (`CASH` or `QRIS`).
  final PaymentMethod method;

  /// Transaction category string from backend.
  final String category;

  /// Item title / customer descriptor.
  final String title;

  /// Unsigned Rupiah amount (`> 0`).
  final int amountIdr;

  /// Optional contextual note.
  final String note;

  /// Original transaction code if this row is a reversal entry.
  final String? relatedTxCode;

  /// Whether a subsequent `KOREKSI` row reversed this entry.
  final bool isVoided;

  /// True when an image proof is linked to this QRIS entry.
  final bool hasProof;

  /// Safe proof filename stored locally on device.
  final String? proofFilename;

  /// Original selected proof filename.
  final String? proofOriginalName;

  /// Proof byte size.
  final int? proofSizeBytes;

  /// Local file path to the stored QRIS proof image.
  final String? proofUrl;

  /// Merchant reference code for QRIS receipt modal.
  final String? qrisRef;

  /// NSPN code for QRIS receipt modal.
  final String? qrisNspn;

  /// Display badge status (`LUNAS`, `BELI BAHAN`, `DIBATALKAN`, etc.).
  final String status;

  /// ISO-8601 WIB timestamp string.
  final String occurredAt;
}

/// Day-grouped section shown on Riwayat Kas.
class TransactionDayGroup {
  /// Creates a [TransactionDayGroup].
  const TransactionDayGroup({
    required this.date,
    required this.label,
    required this.netTotalIdr,
    required this.items,
  });

  /// YYYY-MM-DD calendar key in WIB.
  final String date;

  /// Uppercase day header (e.g. `12 NOV 2026 • REKAP HARI INI`).
  final String label;

  /// Signed daily net cashflow (`sum(IN) - sum(OUT)`).
  final int netTotalIdr;

  /// Chronologically ordered entries (newest first) in this day.
  final List<CashflowTransaction> items;
}

/// Paginated Riwayat Kas response with integrity status.
class TransactionPage {
  /// Creates a [TransactionPage].
  const TransactionPage({
    required this.totalCount,
    required this.groups,
    required this.integrity,
  });

  /// Total matching items across filters before paging.
  final int totalCount;

  /// Grouped items returned for the requested slice.
  final List<TransactionDayGroup> groups;

  /// Live ledger hash chain verification status.
  final IntegrityStatus integrity;
}
