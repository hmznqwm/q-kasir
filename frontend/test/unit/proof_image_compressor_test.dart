import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quick_cashflow_ledger/data/services/local_proof_storage.dart';
import 'package:quick_cashflow_ledger/data/services/proof_image_compressor.dart';

Uint8List _fakeJpegOfSize(int size) {
  final data = Uint8List(size);
  data[0] = 0xFF;
  data[1] = 0xD8;
  data[2] = 0xFF;
  return data;
}

Uint8List _fakePngOfSize(int size) {
  final data = Uint8List(size);
  data.setRange(0, 8, <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  return data;
}

void main() {
  group('ProofImageCompressor', () {
    test('steps down quality & dimension until compressed bytes <= targetMaxBytes',
        () async {
      final qualitiesSeen = <int>[];
      final compressor = ProofImageCompressor(
        compressBytes: (
          bytes, {
          required minWidth,
          required minHeight,
          required quality,
          required format,
        }) async {
          qualitiesSeen.add(quality);
          if (quality >= 70) {
            return _fakeJpegOfSize(140 * 1024);
          }
          if (quality >= 55) {
            return _fakeJpegOfSize(95 * 1024);
          }
          return _fakeJpegOfSize(62 * 1024);
        },
      );

      final result = await compressor.compress(
        bytes: _fakePngOfSize(2 * 1024 * 1024),
        filename: 'IMG_20261112_210000.png',
      );

      expect(result.compressed, isTrue);
      expect(result.bytes.length, 62 * 1024);
      expect(result.bytes.length, lessThanOrEqualTo(80 * 1024));
      expect(result.filename, 'IMG_20261112_210000.jpg');
      expect(qualitiesSeen.length, 3);
    });

    test('falls back gracefully on MissingPluginException without losing image',
        () async {
      final original = _fakePngOfSize(24 * 1024);
      final compressor = ProofImageCompressor(
        compressBytes: (
          bytes, {
          required minWidth,
          required minHeight,
          required quality,
          required format,
        }) async {
          throw MissingPluginException('No plugin on VM test');
        },
      );

      final result = await compressor.compress(
        bytes: original,
        filename: 'struk.png',
      );

      expect(result.compressed, isFalse);
      expect(result.bytes.length, original.length);
      expect(result.filename, 'struk.png');
    });

    test('LocalProofStorage auto-compresses large uploads before saving',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('proof_comp_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final compressor = ProofImageCompressor(
        compressBytes: (
          bytes, {
          required minWidth,
          required minHeight,
          required quality,
          required format,
        }) async =>
            _fakeJpegOfSize(48 * 1024),
      );
      final storage = LocalProofStorage(tempDir, compressor: compressor);

      // 6 MB photo should be compressed to 48 KB instead of throwing > 5 MB error
      final saved = await storage.saveProof(
        originalName: 'kamera_48mp.png',
        bytes: _fakePngOfSize(6 * 1024 * 1024),
      );

      expect(saved.sizeBytes, 48 * 1024);
      expect(saved.filename.endsWith('.jpg'), isTrue);
      expect(File(p.join(tempDir.path, saved.filename)).lengthSync(), 48 * 1024);
    });
  });
}

