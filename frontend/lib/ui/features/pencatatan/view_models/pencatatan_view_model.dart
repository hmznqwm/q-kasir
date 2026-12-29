import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/services/proof_image_compressor.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// In-memory payload of a selected QRIS transfer proof image.
class PickedProofFile {
  /// Creates a [PickedProofFile].
  const PickedProofFile({
    required this.filename,
    required this.bytes,
  });

  /// Original or compressed filename selected on disk.
  final String filename;

  /// Compressed binary bytes ready for preview and local storage.
  final Uint8List bytes;
}

/// Abstraction over platform image picking so modal forms are testable offline.
abstract interface class ProofFilePicker {
  /// Opens a gallery/file chooser returning a compressed image payload, or `null`.
  Future<PickedProofFile?> pickImage();
}

/// Optional camera capture capability implemented alongside [ProofFilePicker].
abstract interface class CameraProofPicker {
  /// Opens the device camera returning a compressed image payload, or `null`.
  Future<PickedProofFile?> captureImage();
}

/// Default `image_picker` + `file_selector` picker with automatic small-KB compression.
class FileSelectorProofPicker implements ProofFilePicker, CameraProofPicker {
  /// Creates a [FileSelectorProofPicker].
  const FileSelectorProofPicker({
    this.compressor = const ProofImageCompressor(),
  });

  /// Compressor shrinking selected or captured photos down to small KB.
  final ProofImageCompressor compressor;

  Future<PickedProofFile?> _compressAndWrap(
    String filename,
    Uint8List rawBytes,
  ) async {
    if (rawBytes.isEmpty) {
      return null;
    }
    final compressed = await compressor.compress(
      bytes: rawBytes,
      filename: filename,
    );
    return PickedProofFile(
      filename: compressed.filename,
      bytes: compressed.bytes,
    );
  }

  Future<PickedProofFile?> _pickViaFileSelector() async {
    const group = XTypeGroup(
      label: 'Gambar Bukti Transfer',
      extensions: <String>['png', 'jpg', 'jpeg', 'webp', 'heic'],
    );
    final file = await openFile(acceptedTypeGroups: <XTypeGroup>[group]);
    if (file == null) {
      return null;
    }
    final bytes = await file.readAsBytes();
    return _compressAndWrap(file.name, bytes);
  }

  @override
  Future<PickedProofFile?> pickImage() async {
    final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (isMobile) {
      try {
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
        );
        if (picked == null) {
          return null;
        }
        final bytes = await picked.readAsBytes();
        return _compressAndWrap(picked.name, bytes);
      } on MissingPluginException {
        return _pickViaFileSelector();
      } on UnimplementedError {
        return _pickViaFileSelector();
      } on PlatformException {
        return _pickViaFileSelector();
      }
    }
    return _pickViaFileSelector();
  }

  @override
  Future<PickedProofFile?> captureImage() async {
    final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!isMobile) {
      return _pickViaFileSelector();
    }
    try {
      final captured = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (captured == null) {
        return null;
      }
      final bytes = await captured.readAsBytes();
      return _compressAndWrap(captured.name, bytes);
    } on MissingPluginException {
      return _pickViaFileSelector();
    } on UnimplementedError {
      return _pickViaFileSelector();
    } on PlatformException {
      return null;
    }
  }
}

/// State manager for the Pencatatan Kas screen and manual input sheet.
class PencatatanViewModel extends ChangeNotifier {
  /// Creates a [PencatatanViewModel].
  PencatatanViewModel({
    required this.ledgerRepository,
    ProofFilePicker? proofPicker,
    this.onDataMutated,
  }) : _proofPicker = proofPicker ?? const FileSelectorProofPicker();

  /// Local SQLite ledger repository.
  final LedgerRepository ledgerRepository;

  /// Optional callback notifying parent shell to refresh sibling tabs.
  final VoidCallback? onDataMutated;

  final ProofFilePicker _proofPicker;

  PencatatanSummary? _summary;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  CashflowTransaction? _lastCommittedPresetTx;

  /// Latest shift pencatatan state.
  PencatatanSummary? get summary => _summary;

  /// True while initial/explicit refresh is running.
  bool get isLoading => _isLoading;

  /// True while a preset commit, void, or manual transaction save is in flight.
  bool get isSubmitting => _isSubmitting;

  /// Most recent user-visible error message, if any.
  String? get errorMessage => _errorMessage;

  /// Most recently created 1-tap preset entry eligible for quick void (`BATAL`).
  CashflowTransaction? get lastCommittedPresetTx => _lastCommittedPresetTx;

  /// Whether a quick void (`BATAL`) is currently available.
  bool get canVoidLastPreset => _lastCommittedPresetTx != null;

  /// Loads today's shift summary, presets, and recent entries.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _summary = await ledgerRepository.fetchPencatatan();
      _errorMessage = null;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
    } on Exception {
      _errorMessage = 'Gagal memuat data pencatatan kasir.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Opens gallery / file picker and auto-compresses the selected proof image.
  Future<PickedProofFile?> pickProofImage() => _proofPicker.pickImage();

  /// Opens camera (when supported) and auto-compresses the captured proof image.
  Future<PickedProofFile?> captureProofImage() {
    final picker = _proofPicker;
    if (picker is CameraProofPicker) {
      return (picker as CameraProofPicker).captureImage();
    }
    return picker.pickImage();
  }

  /// Immediately records a 1-tap quick preset entry (`PRESET`).
  Future<CashflowTransaction?> commitPreset(QuickPreset preset) async {
    if (_isSubmitting) {
      return null;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await ledgerRepository.createTransaction(
        CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: preset.defaultMethod,
          category: 'PRESET',
          title: preset.label,
          amountIdr: preset.amountIdr,
          note: 'Input cepat 1-tap',
        ),
      );
      _lastCommittedPresetTx = created;
      _summary = await ledgerRepository.fetchPencatatan();
      onDataMutated?.call();
      return created;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
      return null;
    } on Exception {
      _errorMessage = 'Gagal menyimpan preset transaksi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Voids the last 1-tap preset entry via an audit-safe `KOREKSI` row.
  Future<bool> voidLastTransaction() async {
    final target = _lastCommittedPresetTx;
    if (target == null || _isSubmitting) {
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ledgerRepository.voidTransaction(target.id);
      _lastCommittedPresetTx = null;
      _summary = await ledgerRepository.fetchPencatatan();
      onDataMutated?.call();
      return true;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Exception {
      _errorMessage = 'Gagal membatalkan transaksi.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Saves optional proof image locally and commits a manual transaction entry.
  Future<CashflowTransaction?> submitManualTransaction({
    required TransactionDirection direction,
    required PaymentMethod method,
    required int amountIdr,
    required String title,
    String note = '',
    bool attachProof = false,
    PickedProofFile? proofFile,
  }) async {
    if (_isSubmitting) {
      return null;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      ProofUploadResult? uploaded;
      if (attachProof && proofFile != null) {
        uploaded = await ledgerRepository.uploadProof(
          filename: proofFile.filename,
          bytes: proofFile.bytes,
        );
      }

      final category = direction == TransactionDirection.inflow
          ? 'PENJUALAN'
          : 'PENGELUARAN_UMUM';

      final created = await ledgerRepository.createTransaction(
        CreateTransactionInput(
          direction: direction,
          method: method,
          category: category,
          title: title.trim(),
          amountIdr: amountIdr,
          note: note.trim(),
          proofFilename: uploaded?.filename,
          proofOriginalName: uploaded?.originalName,
          proofSizeBytes: uploaded?.sizeBytes,
        ),
      );
      _lastCommittedPresetTx = null;
      _summary = await ledgerRepository.fetchPencatatan();
      onDataMutated?.call();
      return created;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
      return null;
    } on Exception {
      _errorMessage = 'Gagal menyimpan transaksi manual.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
