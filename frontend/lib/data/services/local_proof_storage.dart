import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:quick_cashflow_ledger/data/services/proof_image_compressor.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Safe local device storage manager for QRIS transfer proof images.
class LocalProofStorage {
  /// Creates a [LocalProofStorage] storing images inside [proofsDir].
  LocalProofStorage(
    this.proofsDir, {
    this.maxBytes = 5 * 1024 * 1024,
    this.compressor = const ProofImageCompressor(),
  });

  /// Directory in device app memory where proof files are stored.
  final Directory proofsDir;

  /// Maximum allowed image file size in bytes (default 5 MB).
  final int maxBytes;

  /// Image compressor shrinking uploaded proofs to small KB automatically.
  final ProofImageCompressor compressor;

  static final RegExp _safeFilenameRe = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,120}$');
  static const Set<String> _allowedExtensions = <String>{
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.heic',
    '.heif',
  };
  static int _sequence = 0;

  /// Validates [bytes] magic signature, compresses large photos, and persists locally.
  Future<ProofUploadResult> saveProof({
    required String originalName,
    required Uint8List bytes,
  }) async {
    final trimmedName = p.basename(originalName.trim());
    var cleanName = trimmedName.isEmpty ? 'bukti.png' : trimmedName;
    final ext = p.extension(cleanName).toLowerCase();

    if (ext.isNotEmpty && !_allowedExtensions.contains(ext)) {
      throw const LedgerException(
        'Format bukti tidak didukung. Gunakan PNG, JPG, atau WEBP.',
        code: 'INVALID_PROOF',
      );
    }
    if (bytes.isEmpty) {
      throw const LedgerException('File bukti kosong.', code: 'INVALID_PROOF');
    }

    var effectiveBytes = bytes;
    if (effectiveBytes.length > compressor.targetMaxBytes ||
        ext == '.heic' ||
        ext == '.heif') {
      final compressed = await compressor.compress(
        bytes: effectiveBytes,
        filename: cleanName,
      );
      effectiveBytes = compressed.bytes;
      cleanName = compressed.filename;
    }

    if (effectiveBytes.length > maxBytes) {
      throw const LedgerException(
        'Ukuran file bukti maksimal 5 MB.',
        code: 'PROOF_TOO_LARGE',
      );
    }

    final detectedExt = _detectMagicExtension(effectiveBytes);
    if (detectedExt == null) {
      throw const LedgerException(
        'Isi file bukan gambar PNG/JPG/WEBP yang valid.',
        code: 'INVALID_PROOF',
      );
    }

    if (!await proofsDir.exists()) {
      await proofsDir.create(recursive: true);
    }

    _sequence += 1;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final nonce = Random().nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
    final storedFilename = 'qris_${stamp}_${_sequence}_$nonce$detectedExt';
    final targetFile = File(p.join(proofsDir.path, storedFilename));
    await targetFile.writeAsBytes(effectiveBytes, flush: true);

    return ProofUploadResult(
      filename: storedFilename,
      originalName: cleanName,
      sizeBytes: effectiveBytes.length,
      url: targetFile.path,
    );
  }

  /// Resolves a stored proof file safely inside [proofsDir], throwing if invalid.
  Future<File> resolveSafeFile(String filename) async {
    if (filename.isEmpty ||
        !_safeFilenameRe.hasMatch(filename) ||
        filename.contains('..')) {
      throw const LedgerException(
        'Nama file bukti tidak valid.',
        code: 'INVALID_PROOF',
      );
    }

    final baseDirPath = p.canonicalize(proofsDir.path);
    final candidatePath = p.canonicalize(p.join(baseDirPath, filename));
    if (p.dirname(candidatePath) != baseDirPath) {
      throw const LedgerException(
        'Lokasi file bukti tidak valid.',
        code: 'INVALID_PROOF',
      );
    }

    final file = File(candidatePath);
    if (!await file.exists()) {
      throw const LedgerException(
        'Bukti pembayaran tidak ditemukan di memori perangkat.',
        code: 'PROOF_NOT_FOUND',
      );
    }
    return file;
  }

  /// Returns an existing local file path for [filename], or `null` when unavailable.
  String? resolvePathSync(String? filename) {
    if (filename == null ||
        filename.isEmpty ||
        !_safeFilenameRe.hasMatch(filename) ||
        filename.contains('..')) {
      return null;
    }
    final candidatePath = p.join(proofsDir.path, filename);
    return File(candidatePath).existsSync() ? candidatePath : null;
  }

  String? _detectMagicExtension(Uint8List data) {
    if (data.length >= 8 &&
        data[0] == 0x89 &&
        data[1] == 0x50 &&
        data[2] == 0x4E &&
        data[3] == 0x47 &&
        data[4] == 0x0D &&
        data[5] == 0x0A &&
        data[6] == 0x1A &&
        data[7] == 0x0A) {
      return '.png';
    }
    if (data.length >= 3 &&
        data[0] == 0xFF &&
        data[1] == 0xD8 &&
        data[2] == 0xFF) {
      return '.jpg';
    }
    if (data.length >= 12 &&
        data[0] == 0x52 &&
        data[1] == 0x49 &&
        data[2] == 0x46 &&
        data[3] == 0x46 &&
        data[8] == 0x57 &&
        data[9] == 0x45 &&
        data[10] == 0x42 &&
        data[11] == 0x50) {
      return '.webp';
    }
    return null;
  }
}

