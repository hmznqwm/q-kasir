import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/ui/core/shell_scaffold.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:quick_cashflow_ledger/ui/features/onboarding/views/onboarding_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Root Material application configuring Stitch Light & Dark themes and offline POS shell.
class QuickCashflowApp extends StatelessWidget {
  /// Creates a [QuickCashflowApp].
  const QuickCashflowApp({
    super.key,
    required this.themeController,
    required this.ledgerRepository,
    required this.settingsRepository,
    this.useGoogleFonts = false,
    this.proofPicker,
    this.preferences,
  });

  /// Theme persistence and mode toggle controller.
  final ThemeController themeController;

  /// Offline SQLite repository shared by all POS screens.
  final LedgerRepository ledgerRepository;

  /// Local POS configuration repository.
  final SettingsRepository settingsRepository;

  /// Optional typography toggle retained for widget tests.
  final bool useGoogleFonts;

  /// Optional proof image picker override for widget tests.
  final ProofFilePicker? proofPicker;

  final SharedPreferences? preferences;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        final overlayStyle = AppTheme.systemOverlayStyle(
          isDark: themeController.isDark,
        );
        SystemChrome.setSystemUIOverlayStyle(overlayStyle);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: MaterialApp(
            title: 'Q-Kasir',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
            darkTheme: AppTheme.dark(useGoogleFonts: useGoogleFonts),
            themeMode: themeController.themeMode,
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: child ?? const SizedBox.shrink(),
            ),
            home: _FirstLaunchGate(
              preferences: preferences,
              child: ShellScaffold(
                themeController: themeController,
                ledgerRepository: ledgerRepository,
                settingsRepository: settingsRepository,
                proofPicker: proofPicker,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FirstLaunchGate extends StatefulWidget {
  const _FirstLaunchGate({required this.preferences, required this.child});

  final SharedPreferences? preferences;
  final Widget child;

  @override
  State<_FirstLaunchGate> createState() => _FirstLaunchGateState();
}

class _FirstLaunchGateState extends State<_FirstLaunchGate> {
  static const _completedKey = 'q_kasir_onboarding_completed';
  late bool _showOnboarding =
      widget.preferences != null &&
      widget.preferences!.getBool(_completedKey) != true;

  Future<void> _complete() async {
    if (!await widget.preferences!.setBool(_completedKey, true)) {
      throw StateError('Could not save onboarding completion');
    }
    if (mounted) setState(() => _showOnboarding = false);
  }

  @override
  Widget build(BuildContext context) {
    return _showOnboarding
        ? OnboardingScreen(onComplete: _complete)
        : widget.child;
  }
}
