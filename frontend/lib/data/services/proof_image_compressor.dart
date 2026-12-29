import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;

/// Native compression callback signature allowing deterministic offline unit tests.
typedef CompressBytesFn = Future<Uint8List> Function(
  Uint8List bytes, {
  required int minWidth,
  required int minHeight,
  required int quality,
  required CompressFormat format,
});

/// Outcome returned by [ProofImageCompressor.compress].
class ProofCompressionResult {
  /// Creates a [ProofCompressionResult].
  const ProofCompressionResult({
    required this.bytes,
    required this.filename,
    required this.compressed,
  });

  /// Final image bytes ready for preview or local storage.
  final Uint8List bytes;

  /// Filename updated to match the encoded image format (`.jpg` when compressed).
  final String filename;

  /// True when image bytes were re-encoded and reduced.
  final bool compressed;
}

class _CompressionStep {
  const _CompressionStep(this.maxDim, this.quality);
  final int maxDim;
  final int quality;
}

/// Automatically shrinks uploaded or captured receipt photos to small KB.
class ProofImageCompressor {
  /// Creates a [ProofImageCompressor] targeting [targetMaxBytes] (default 80 KB).
  const ProofImageCompressor({
    this.targetMaxBytes = 80 * 1024,
    this.compressBytes,
  });

  /// Desired upper size bound for compressed proof photos (80 KB default).
  final int targetMaxBytes;

  /// Optional test override replacing native platform compression.
  final CompressBytesFn? compressBytes;

  static const List<_CompressionStep> _ladder = <_CompressionStep>[
    _CompressionStep(1080, 72),
    _CompressionStep(900, 56),
    _CompressionStep(720, 42),
    _CompressionStep(560, 32),
  ];

  bool get _platformSupportsPlugin {
    if (compressBytes != null) {
      return true;
    }
    if (kIsWeb) {
      return false;
    }
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  Future<Uint8List> _runStep(Uint8List bytes, _CompressionStep step) {
    final custom = compressBytes;
    if (custom != null) {
      return custom(
        bytes,
        minWidth: step.maxDim,
        minHeight: step.maxDim,
        quality: step.quality,
        format: CompressFormat.jpeg,
      );
    }
    return FlutterImageCompress.compressWithList(
      bytes,
      minWidth: step.maxDim,
      minHeight: step.maxDim,
      quality: step.quality,
    );
  }

  /// Progressively downscales and JPEG-compresses [bytes] until `<= targetMaxBytes`.
  Future<ProofCompressionResult> compress({
    required Uint8List bytes,
    required String filename,
  }) async {
    final safeName = filename.trim().isEmpty ? 'bukti.jpg' : p.basename(filename.trim());
    if (bytes.isEmpty || !_platformSupportsPlugin) {
      return ProofCompressionResult(
        bytes: bytes,
        filename: safeName,
        compressed: false,
      );
    }

    Uint8List? best;
    try {
      for (final step in _ladder) {
        final candidate = await _runStep(bytes, step);
        if (candidate.isEmpty) {
          continue;
        }
        if (best == null || candidate.length < best.length) {
          best = candidate;
        }
        if (candidate.length <= targetMaxBytes) {
          break;
        }
      }
    } on MissingPluginException {
      return ProofCompressionResult(
        bytes: bytes,
        filename: safeName,
        compressed: false,
      );
    } on UnimplementedError {
      return ProofCompressionResult(
        bytes: bytes,
        filename: safeName,
        compressed: false,
      );
    } on Exception {
      if (best == null) {
        return ProofCompressionResult(
          bytes: bytes,
          filename: safeName,
          compressed: false,
        );
      }
    }

    if (best == null || best.isEmpty) {
      return ProofCompressionResult(
        bytes: bytes,
        filename: safeName,
        compressed: false,
      );
    }

    if (bytes.length <= targetMaxBytes && best.length >= bytes.length) {
      return ProofCompressionResult(
        bytes: bytes,
        filename: safeName,
        compressed: false,
      );
    }

    final baseName = p.basenameWithoutExtension(safeName);
    final jpegName = '${baseName.isEmpty ? "bukti" : baseName}.jpg';
    return ProofCompressionResult(
      bytes: best,
      filename: jpegName,
      compressed: true,
    );
  }
}

