import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// State manager for the Riwayat Kas screen, search, date filters, and audit chain.
class RiwayatViewModel extends ChangeNotifier {
  /// Creates a [RiwayatViewModel].
  RiwayatViewModel({
    required this.ledgerRepository,
    String Function(String path)? resolveProofUrl,
  }) : resolveProofUrl = resolveProofUrl ?? _identityPath;

  static String _identityPath(String path) => path;

  /// Repository fetching local ledger transactions.
  final LedgerRepository ledgerRepository;

  /// Resolves stored proof paths or local file paths for display.
  final String Function(String path) resolveProofUrl;

  TransactionPage? _page;
  String _query = '';
  HistoryRange _range = HistoryRange.today;
  DateTimeRange? _customRange;
  HistoryCategoryFilter _category = HistoryCategoryFilter.all;
  bool _isLoading = false;
  String? _errorMessage;

  /// Latest paginated response from local storage.
  TransactionPage? get page => _page;

  /// Active search text query.
  String get query => _query;

  /// Active date range mode.
  HistoryRange get range => _range;

  /// Active custom date picker range when [range] is [HistoryRange.custom].
  DateTimeRange? get customRange => _customRange;

  /// Active category filter tab.
  HistoryCategoryFilter get category => _category;

  /// True while querying local transactions.
  bool get isLoading => _isLoading;

  /// Last local storage error message, if any.
  String? get errorMessage => _errorMessage;

  /// Total count of filtered entries returned from local SQLite.
  int get totalCount => _page?.totalCount ?? 0;

  /// Day-grouped ledger entries.
  List<TransactionDayGroup> get groups =>
      _page?.groups ?? const <TransactionDayGroup>[];

  /// SHA-256 ledger integrity verification summary.
  IntegrityStatus? get integrity => _page?.integrity;

  /// Queries filtered transactions from local SQLite storage.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      String? dateFrom;
      String? dateTo;
      if (_range == HistoryRange.custom && _customRange != null) {
        dateFrom = _formatIsoDate(_customRange!.start);
        dateTo = _formatIsoDate(_customRange!.end);
      }

      _page = await ledgerRepository.fetchTransactions(
        q: _query,
        range: _range,
        dateFrom: dateFrom,
        dateTo: dateTo,
        category: _category,
      );
      _errorMessage = null;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
    } on Exception {
      _errorMessage = 'Gagal memuat riwayat transaksi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates search text [value] and reloads filtered transactions.
  Future<void> setQuery(String value) async {
    _query = value;
    await load(silent: true);
  }

  /// Updates date range filter and optional [pickedRange], then reloads.
  Future<void> setRange(
    HistoryRange nextRange, {
    DateTimeRange? pickedRange,
  }) async {
    _range = nextRange;
    if (nextRange == HistoryRange.custom && pickedRange != null) {
      _customRange = pickedRange;
    } else if (nextRange != HistoryRange.custom) {
      _customRange = null;
    }
    await load(silent: true);
  }

  /// Updates category filter tab and reloads.
  Future<void> setCategory(HistoryCategoryFilter nextCategory) async {
    _category = nextCategory;
    await load(silent: true);
  }

  /// Resolves the absolute HTTP URL for a transaction's proof image, if any.
  String? buildProofImageUrl(CashflowTransaction tx) {
    final rel = tx.proofUrl;
    if (rel == null || rel.isEmpty) {
      return null;
    }
    return resolveProofUrl(rel);
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
