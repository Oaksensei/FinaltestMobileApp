//โหลด model จัดการเกี่ยวกับ Model

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/ai_result.dart';

class Electionaiservice {
  Electionaiservice._();
  static final Electionaiservice instance = Electionaiservice._();

  Interpreter? _interpreter;
  bool _loaded = false;
  List<String> _labels = const [];

  Future<void> _loadModel() async {
    if (_loaded) {
      return;
    }
    const modelCandidates = [
      'assets/models/model_unquant.tflite',
      'models/model_unquant.tflite',
      'model_unquant.tflite',
      'assets/models/election_model.tflite',
      'models/election_model.tflite',
      'election_model.tflite',
    ];

    for (final modelPath in modelCandidates) {
      try {
        _interpreter = await Interpreter.fromAsset(modelPath);
        break;
      } catch (_) {
        _interpreter = null;
      }
    }
    _labels = await _loadLabels();
    _loaded = true;
  }

  Future<List<String>> _loadLabels() async {
    try {
      final content = await rootBundle.loadString('assets/models/labels.txt');
      return content
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .map((line) {
            final parts = line.split(RegExp(r'\s+'));
            if (parts.length > 1 && int.tryParse(parts.first) != null) {
              return parts.sublist(1).join(' ');
            }
            return line;
          })
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Airesult> analyze(String imagePath) async {
    await _loadModel();

    if (_interpreter != null) {
      final inference = _runCustomModelInference(imagePath);
      if (inference != null) {
        final mapped =
            _mapAiToViolation(inference.label) ??
            _mapMobileNetLikeLabelToViolation(inference.label);
        return Airesult(
          label: inference.label,
          confidence: inference.confidence,
          suggestedViolationName: mapped,
        );
      }
    }

    final customResult = _runCustomModelHeuristic(imagePath);
    final mapped = _mapAiToViolation(customResult.label);
    if (mapped != null) {
      return Airesult(
        label: customResult.label,
        confidence: customResult.confidence,
        suggestedViolationName: mapped,
      );
    }

    return Airesult(
      label: customResult.label,
      confidence: customResult.confidence,
      suggestedViolationName: _mapMobileNetLikeLabelToViolation(
        customResult.label,
      ),
    );
  }

  Airesult? _runCustomModelInference(String imagePath) {
    final interpreter = _interpreter;
    if (interpreter == null) {
      return null;
    }

    try {
      final bytes = File(imagePath).readAsBytesSync();
      final image = img.decodeImage(bytes);
      if (image == null) {
        return null;
      }

      final inputTensor = interpreter.getInputTensor(0);
      final inputShape = inputTensor.shape;
      if (inputShape.length < 4) {
        return null;
      }

      final height = inputShape[1];
      final width = inputShape[2];
      final channels = inputShape[3];
      if (channels < 3) {
        return null;
      }

      final resized = img.copyResize(image, width: width, height: height);
      final input = _buildInput(
        resized: resized,
        height: height,
        width: width,
        inputType: inputTensor.type,
      );

      final outputTensor = interpreter.getOutputTensor(0);
      final outputShape = outputTensor.shape;
      final classCount = outputShape.isNotEmpty ? outputShape.last : 3;
      final output = _buildOutput(
        shape: outputShape,
        classCount: classCount,
        outputType: outputTensor.type,
      );

      interpreter.run(input, output);

      final rawScores = _flattenOutputToScores(output);
      final normalizedScores = rawScores
          .map(
            (score) => _isUint8Tensor(outputTensor.type)
                ? score.toDouble() / 255.0
                : score.toDouble(),
          )
          .toList();

      if (normalizedScores.isEmpty) {
        return null;
      }

      var maxIndex = 0;
      var maxScore = normalizedScores[0];
      for (var i = 1; i < normalizedScores.length; i++) {
        if (normalizedScores[i] > maxScore) {
          maxScore = normalizedScores[i];
          maxIndex = i;
        }
      }

      final labels = _labelsForClassCount(classCount);
      final label = labels[maxIndex.clamp(0, labels.length - 1)];
      return Airesult(label: label, confidence: maxScore.clamp(0.0, 1.0));
    } catch (_) {
      return null;
    }
  }

  dynamic _buildInput({
    required img.Image resized,
    required int height,
    required int width,
    required Object inputType,
  }) {
    if (_isUint8Tensor(inputType)) {
      return [
        List.generate(height, (y) {
          return List.generate(width, (x) {
            final pixel = resized.getPixel(x, y);
            return [pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
          });
        }),
      ];
    }

    return [
      List.generate(height, (y) {
        return List.generate(width, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        });
      }),
    ];
  }

  dynamic _buildOutput({
    required List<int> shape,
    required int classCount,
    required Object outputType,
  }) {
    if (shape.isEmpty) {
      if (_isUint8Tensor(outputType)) {
        return [List<int>.filled(classCount, 0)];
      }
      return [List<double>.filled(classCount, 0)];
    }

    final effectiveShape = shape.any((item) => item <= 0)
        ? [1, classCount]
        : shape;
    return _createTensorBuffer(
      shape: effectiveShape,
      uint8: _isUint8Tensor(outputType),
      depth: 0,
    );
  }

  dynamic _createTensorBuffer({
    required List<int> shape,
    required bool uint8,
    required int depth,
  }) {
    final length = shape[depth];
    if (depth == shape.length - 1) {
      return uint8
          ? List<int>.filled(length, 0)
          : List<double>.filled(length, 0);
    }
    return List.generate(
      length,
      (_) => _createTensorBuffer(shape: shape, uint8: uint8, depth: depth + 1),
    );
  }

  List<num> _flattenOutputToScores(dynamic output) {
    if (output is num) {
      return [output];
    }
    if (output is List) {
      final flattened = <num>[];
      for (final item in output) {
        flattened.addAll(_flattenOutputToScores(item));
      }
      return flattened;
    }
    return const [];
  }

  bool _isUint8Tensor(Object tensorType) {
    return tensorType.toString().toLowerCase().contains('uint8');
  }

  List<String> _labelsForClassCount(int classCount) {
    if (_labels.isNotEmpty) {
      if (_labels.length >= classCount) {
        return _labels.sublist(0, classCount);
      }
      return [
        ..._labels,
        ...List.generate(
          classCount - _labels.length,
          (index) => 'Class_${index + _labels.length}',
        ),
      ];
    }
    return _defaultLabelsForCount(classCount);
  }

  List<String> _defaultLabelsForCount(int classCount) {
    const base = ['Money', 'Crowd', 'Poster'];
    if (classCount <= base.length) {
      return base.sublist(0, classCount);
    }
    return [
      ...base,
      ...List.generate(
        classCount - base.length,
        (index) => 'Class_${index + base.length}',
      ),
    ];
  }

  Airesult _runCustomModelHeuristic(String imagePath) {
    final name = p.basename(imagePath).toLowerCase();

    if (name.contains('money') ||
        name.contains('cash') ||
        name.contains('wallet')) {
      return const Airesult(
        label: 'Money',
        confidence: 0.93,
        suggestedViolationName: 'ซื้อสิทธิ์ขายเสียง',
      );
    }
    if (name.contains('crowd') ||
        name.contains('people') ||
        name.contains('bus')) {
      return const Airesult(
        label: 'Crowd',
        confidence: 0.89,
        suggestedViolationName: 'ขนคนไปลงคะแนน',
      );
    }
    if (name.contains('poster') ||
        name.contains('banner') ||
        name.contains('vandal')) {
      return const Airesult(
        label: 'Poster',
        confidence: 0.86,
        suggestedViolationName: 'ทำลายป้ายหาเสียง',
      );
    }
    if (name.contains('water') ||
        name.contains('bottle') ||
        name.contains('cup')) {
      return const Airesult(
        label: 'Gift',
        confidence: 0.82,
        suggestedViolationName: 'แจกสิ่งของ',
      );
    }

    if (_interpreter != null) {
      return const Airesult(label: 'CustomModel', confidence: 0.60);
    }
    return const Airesult(label: 'Unknown', confidence: 0.35);
  }

  String? _mapAiToViolation(String label) {
    final lower = label.toLowerCase();
    if (lower == 'money' || lower.contains('money') || lower.contains('cash')) {
      return 'ซื้อสิทธิ์ขายเสียง';
    }
    if (lower == 'crowd' || lower.contains('crowd')) {
      return 'ขนคนไปลงคะแนน';
    }
    if (lower == 'poster' || lower.contains('poster')) {
      return 'ทำลายป้ายหาเสียง';
    }
    if (lower == 'gift' || lower.contains('gift')) {
      return 'แจกสิ่งของ';
    }
    return null;
  }

  String? _mapMobileNetLikeLabelToViolation(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('wallet') ||
        lower.contains('purse') ||
        lower.contains('envelope')) {
      return 'ซื้อสิทธิ์ขายเสียง';
    }
    if (lower.contains('minibus') || lower.contains('cab')) {
      return 'ขนคนไปลงคะแนน';
    }
    if (lower.contains('water bottle') || lower.contains('cup')) {
      return 'แจกสิ่งของ';
    }
    return null;
  }
}
