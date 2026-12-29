import 'package:flutter/foundation.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';

/// State manager for the Dashboard tab.
class DashboardViewModel extends ChangeNotifier {
  /// Creates a [DashboardViewModel].
  DashboardViewModel({
    required this.ledgerRepository,
    required this.settingsRepository,
  });

  /// Repository fetching local dashboard metrics.
  final LedgerRepository ledgerRepository;

  /// Repository persisting local ledger settings changes.
  final SettingsRepository settingsRepository;

  DashboardSummary? _summary;
  bool _isLoading = false;
  bool _isSavingTarget = false;
  String? _errorMessage;

  /// Latest fetched dashboard summary, or `null` before first successful load.
  DashboardSummary? get summary => _summary;

  /// True while fetching dashboard metrics.
  bool get isLoading => _isLoading;

  /// True while persisting target kas kecil.
  bool get isSavingTarget => _isSavingTarget;

  /// Most recent local ledger failure message, if any.
  String? get errorMessage => _errorMessage;

  /// Loads dashboard summary from local SQLite storage.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _summary = await ledgerRepository.fetchDashboard();
      _errorMessage = null;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
    } on Exception {
      _errorMessage = 'Gagal memuat ringkasan dashboard.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates `target_kas_kecil_idr` in local SQLite storage and refreshes dashboard state.
  Future<bool> updateTargetKasKecil(int newTargetIdr) async {
    if (newTargetIdr < 0) {
      _errorMessage = 'Target kas kecil tidak boleh negatif.';
      notifyListeners();
      return false;
    }
    _isSavingTarget = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await settingsRepository.updateTargetKasKecil(newTargetIdr);
      _summary = await ledgerRepository.fetchDashboard();
      return true;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage = 'Gagal menyimpan target kas kecil.';
      return false;
    } finally {
      _isSavingTarget = false;
      notifyListeners();
    }
  }
}
