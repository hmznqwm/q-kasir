import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/thousands_separator_input_formatter.dart';
import 'package:quick_cashflow_ledger/data/services/theme_storage_service.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats zero, standard, and 12-digit Rupiah values cleanly', () {
      expect(CurrencyFormatter.formatIdr(0), 'Rp 0');
      expect(CurrencyFormatter.formatIdr(450000), 'Rp 450.000');
      expect(CurrencyFormatter.formatIdr(1850000), 'Rp 1.850.000');
      expect(
        CurrencyFormatter.formatIdr(999999999999),
        'Rp 999.999.999.999',
      );
    });

    test('formats signed amounts with explicit + or - prefix', () {
      expect(CurrencyFormatter.formatSignedIdr(50000), '+ Rp 50.000');
      expect(CurrencyFormatter.formatSignedIdr(-50000), '- Rp 50.000');
      expect(CurrencyFormatter.formatSignedIdr(0), 'Rp 0');
    });

    test('parses numeric digits from formatted input safely', () {
      expect(CurrencyFormatter.parseDigits('Rp 125.000'), 125000);
      expect(CurrencyFormatter.parseDigits('abc'), 0);
      expect(CurrencyFormatter.formatThousands(1500000), '1.500.000');
      expect(CurrencyFormatter.formatCompactIdr(1850000), 'Rp 1.85M');
      expect(CurrencyFormatter.formatCompactIdr(85000), 'Rp 85K');
    });

    test('ThousandsSeparatorInputFormatter formats live with accurate cursor placement', () {
      final formatter = ThousandsSeparatorInputFormatter();

      final initial = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '100000',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(initial.text, '100.000');
      expect(initial.selection.baseOffset, 7);

      // Mid-string insertion: 1|00.000 -> type '5' -> 1.500.000 with cursor after 5
      final midInsert = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '100.000',
          selection: TextSelection.collapsed(offset: 1),
        ),
        const TextEditingValue(
          text: '1500.000',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(midInsert.text, '1.500.000');
      expect(midInsert.selection.baseOffset, 3);

      // Backspace right after dot (`12.|345` -> OS removes `.` -> `12345` at 2)
      final backspaceDot = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '12.345',
          selection: TextSelection.collapsed(offset: 3),
        ),
        const TextEditingValue(
          text: '12345',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(backspaceDot.text, '1.345');
      expect(backspaceDot.selection.baseOffset, 1);

      // Strips leading zeroes cleanly
      final leadingZero = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '05000',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(leadingZero.text, '5.000');
      expect(leadingZero.selection.baseOffset, 5);
    });
  });

  group('DateFormatter', () {
    test('formats Indonesian uppercase dates and WIB time', () {
      final sample = DateTime(2025, 5, 24, 14, 22);
      expect(DateFormatter.formatHeaderDate(sample), 'SABTU, 24 MEI 2025');
      expect(DateFormatter.formatShortDay(sample), 'SAB');
      expect(
        DateFormatter.formatTimeWib('2026-11-12T14:22:00+07:00'),
        '14:22 WIB',
      );
    });
  });

  group('ThemeController & AppTheme', () {
    test('persists and toggles Light/Dark theme mode cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = ThemeStorageService(prefs);
      final controller = ThemeController(storage);

      await controller.load();
      expect(controller.themeMode, ThemeMode.light);
      expect(controller.isDark, isFalse);

      await controller.toggleTheme();
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.isDark, isTrue);

      final reloaded = ThemeController(storage);
      await reloaded.load();
      expect(reloaded.themeMode, ThemeMode.dark);
    });

    test('resolves KasirKu-inspired Light & Dark LedgerPalette tokens and system nav bar styles', () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();

      expect(light.scaffoldBackgroundColor, const Color(0xFFF8FAFC));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0F172A));

      final lightPalette = light.extension<LedgerPalette>()!;
      final darkPalette = dark.extension<LedgerPalette>()!;
      expect(lightPalette.primaryAction, const Color(0xFF2563EB));
      expect(darkPalette.primaryAction, const Color(0xFF3B82F6));
      expect(lightPalette.navBg, const Color(0xFFFFFFFF));
      expect(darkPalette.navBg, const Color(0xFF000000));

      final sampleAmountStyle = AppTypography.monoStyle(
        color: lightPalette.textPrimary,
      );
      expect(sampleAmountStyle.fontFamily, 'Segoe UI');
      expect(light.textTheme.bodyMedium?.fontFamily, 'Segoe UI');

      final lightOverlay = AppTheme.systemOverlayStyle(isDark: false);
      expect(lightOverlay.systemNavigationBarColor, const Color(0xFFFFFFFF));
      expect(lightOverlay.systemNavigationBarIconBrightness, Brightness.dark);
      expect(lightOverlay.systemNavigationBarContrastEnforced, isFalse);

      final darkOverlay = AppTheme.systemOverlayStyle(isDark: true);
      expect(darkOverlay.systemNavigationBarColor, const Color(0xFF000000));
      expect(darkOverlay.systemNavigationBarIconBrightness, Brightness.light);
      expect(darkOverlay.systemNavigationBarContrastEnforced, isFalse);
    });
  });
}
