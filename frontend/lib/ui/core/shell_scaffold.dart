import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/widgets/ledger_app_bar.dart';
import 'package:quick_cashflow_ledger/core/widgets/ledger_bottom_nav.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/views/pencatatan_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/view_models/riwayat_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/views/riwayat_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/view_models/tarik_uang_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/widgets/sukses_tarik_uang_dialog.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/widgets/tarik_uang_sheet.dart';

/// Main 3-tab application shell coordinating Dashboard, Pencatatan, Riwayat, and Tarik Uang flows.
class ShellScaffold extends StatefulWidget {
  /// Creates a [ShellScaffold].
  const ShellScaffold({
    super.key,
    required this.themeController,
    required this.ledgerRepository,
    required this.settingsRepository,
    this.proofPicker,
  });

  /// Theme state controller driving Light/Dark switching.
  final ThemeController themeController;

  /// Local SQLite ledger repository shared across all tabs.
  final LedgerRepository ledgerRepository;

  /// Local POS configuration repository storing target kas kecil.
  final SettingsRepository settingsRepository;

  /// Optional proof image picker override for tests.
  final ProofFilePicker? proofPicker;

  @override
  State<ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends State<ShellScaffold> {
  static const List<String> _tabTitles = <String>[
    'DASHBOARD',
    'PENCATATAN',
    'RIWAYAT',
  ];

  int _currentIndex = 0;

  late final DashboardViewModel _dashboardVm;
  late final PencatatanViewModel _pencatatanVm;
  late final RiwayatViewModel _riwayatVm;

  @override
  void initState() {
    super.initState();
    _dashboardVm = DashboardViewModel(
      ledgerRepository: widget.ledgerRepository,
      settingsRepository: widget.settingsRepository,
    );
    _pencatatanVm = PencatatanViewModel(
      ledgerRepository: widget.ledgerRepository,
      proofPicker: widget.proofPicker,
      onDataMutated: () => _refreshSiblingTabs(fromTab: 1),
    );
    _riwayatVm = RiwayatViewModel(
      ledgerRepository: widget.ledgerRepository,
    );

    Future.microtask(() async {
      await Future.wait<void>(<Future<void>>[
        _dashboardVm.load(),
        _pencatatanVm.load(),
        _riwayatVm.load(),
      ]);
    });
  }

  @override
  void dispose() {
    _dashboardVm.dispose();
    _pencatatanVm.dispose();
    _riwayatVm.dispose();
    super.dispose();
  }

  void _refreshSiblingTabs({required int fromTab}) {
    if (fromTab != 0) {
      _dashboardVm.load(silent: true);
    }
    if (fromTab != 1) {
      _pencatatanVm.load(silent: true);
    }
    if (fromTab != 2) {
      _riwayatVm.load(silent: true);
    }
  }

  Future<void> _refreshAll({bool silent = true}) async {
    await Future.wait<void>(<Future<void>>[
      _dashboardVm.load(silent: silent),
      _pencatatanVm.load(silent: silent),
      _riwayatVm.load(silent: silent),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LedgerAppBar(
        title: _tabTitles[_currentIndex],
        isDark: widget.themeController.isDark,
        onToggleTheme: widget.themeController.toggleTheme,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardScreen(
            viewModel: _dashboardVm,
            onTapTarikUang: () => _openTarikUangFlow(context),
          ),
          PencatatanScreen(viewModel: _pencatatanVm),
          RiwayatScreen(viewModel: _riwayatVm),
        ],
      ),
      bottomNavigationBar: LedgerBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 0) {
            _dashboardVm.load(silent: true);
          } else if (index == 1) {
            _pencatatanVm.load(silent: true);
          } else {
            _riwayatVm.load(silent: true);
          }
        },
      ),
    );
  }

  Future<void> _openTarikUangFlow(BuildContext context) async {
    final currentCash = _dashboardVm.summary?.drawerCashIdr ?? 0;
    final currentQris = _dashboardVm.summary?.qrisBalanceIdr ?? 0;
    final withdrawVm = TarikUangViewModel(
      ledgerRepository: widget.ledgerRepository,
      initialDrawerCashIdr: currentCash,
      initialQrisBalanceIdr: currentQris,
    );

    final receipt = await showModalBottomSheet<WithdrawalReceipt>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              child: TarikUangSheet(
                viewModel: withdrawVm,
                onCancel: () => Navigator.of(sheetContext).pop(),
                onSubmitted: (res) => Navigator.of(sheetContext).pop(res),
              ),
            ),
          ),
        );
      },
    );

    final selectedCategory = withdrawVm.selectedCategory;
    withdrawVm.dispose();

    if (receipt == null || !mounted) {
      return;
    }

    await _refreshAll();
    if (!context.mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return SuksesTarikUangDialog(
          receipt: receipt,
          category: selectedCategory,
          onBackToDashboard: () {
            Navigator.of(dialogContext).pop();
            if (mounted) {
              setState(() {
                _currentIndex = 0;
              });
            }
          },
          onOpenRiwayat: () {
            Navigator.of(dialogContext).pop();
            if (mounted) {
              setState(() {
                _currentIndex = 2;
              });
            }
          },
        );
      },
    );
  }
}
