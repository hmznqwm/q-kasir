import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quick_cashflow_ledger/app.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/data/repositories/sqlite_ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/sqlite_settings_repository.dart';
import 'package:quick_cashflow_ledger/data/services/local_database.dart';
import 'package:quick_cashflow_ledger/data/services/local_proof_storage.dart';
import 'package:quick_cashflow_ledger/data/services/theme_storage_service.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Application entrypoint wiring offline SQLite database, local proof storage, and UI root.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = ThemeStorageService(prefs);
  final themeController = ThemeController(storage);
  await themeController.load();

  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.systemOverlayStyle(isDark: themeController.isDark),
  );

  final localDatabase = await LocalDatabase.openDefault();
  final supportDir = await getApplicationSupportDirectory();
  final proofStorage = LocalProofStorage(
    Directory(p.join(supportDir.path, 'proofs')),
  );

  final ledgerRepository = SqliteLedgerRepository(
    database: localDatabase,
    proofStorage: proofStorage,
  );
  final settingsRepository = SqliteSettingsRepository(database: localDatabase);

  runApp(
    QuickCashflowApp(
      themeController: themeController,
      preferences: prefs,
      ledgerRepository: ledgerRepository,
      settingsRepository: settingsRepository,
    ),
  );
}
