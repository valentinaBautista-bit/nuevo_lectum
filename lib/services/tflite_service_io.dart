import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class TfliteService {
  TfliteService._();
  static final TfliteService instance = TfliteService._();

  Interpreter? _interpreter;
  Map<String, int>? _wordIndex;
  String? _modelLoadError;
  String? _tokenizerLoadError;

  Future<void> loadModel() async {
    if (_interpreter != null) return;
    _modelLoadError = null;
    _tokenizerLoadError = null;

    // Try several possible asset paths to be robust across packaging differences.
    final modelCandidates = [
      'assets/models/model.tflite',
      'models/model.tflite',
      'model.tflite',
    ];
    final modelErrors = <String>[];
    for (final p in modelCandidates) {
      try {
        final ByteData byteData = await rootBundle.load(p);
        final Uint8List buffer = byteData.buffer.asUint8List();
        _interpreter = Interpreter.fromBuffer(buffer);
        break;
      } catch (e) {
        modelErrors.add('$p: $e');
      }
    }
    _modelLoadError = modelErrors.isEmpty ? null : modelErrors.join(' | ');

    // Load tokenizer JSON, try multiple paths as well.
    final tokenizerCandidates = [
      'assets/models/tokenizer.json',
      'models/tokenizer.json',
      'tokenizer.json',
    ];
    Map<String, dynamic>? jsonMap;
    final tokenizerErrors = <String>[];
    for (final p in tokenizerCandidates) {
      try {
        final jsonStr = await rootBundle.loadString(p);
        jsonMap = json.decode(jsonStr) as Map<String, dynamic>;
        break;
      } catch (e) {
        tokenizerErrors.add('$p: $e');
      }
    }
    _tokenizerLoadError = tokenizerErrors.isEmpty ? null : tokenizerErrors.join(' | ');
    if (jsonMap != null) {
      if (jsonMap.containsKey('word_index')) {
        final raw = Map<String, dynamic>.from(jsonMap['word_index']);
        _wordIndex = raw.map((k, v) => MapEntry(k, (v as num).toInt()));
      } else {
        final raw = Map<String, dynamic>.from(jsonMap);
        _wordIndex = raw.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
    } else {
      _wordIndex = null;
    }
  }

  Future<Map<String, dynamic>> predict(String text) async {
    try {
      await loadModel();
      final normalized = text
          .toLowerCase()
          .replaceAll(RegExp(r"[^\w\sáéíóúñü]+"), ' ')
          .trim();

      if (_interpreter == null || _wordIndex == null) {
        return _predictHeuristic(normalized);
      }

      const seqLen = 100;

      List<int> seq = List.filled(seqLen, 0);

      final tokens = normalized.split(RegExp(r'\s+'));
      var i = 0;
      for (final t in tokens) {
        if (i >= seqLen) break;
        seq[i++] = _wordIndex![t] ?? 0;
      }

      final input = [List<double>.generate(seqLen, (idx) => seq[idx].toDouble())];
      final output = List.generate(1, (_) => List.filled(3, 0.0));

      _interpreter!.run(input, output);

      // Convierte la salida cruda a dobles y valida su forma.
      final rawOutput = (output[0] as List).map((e) => (e as num).toDouble()).toList();
      if (rawOutput.length < 3) {
        return {
          'label': 'Error',
          'percentage': 0.0,
          'raw': rawOutput,
          'probs': [],
          'error': 'Model output unexpected shape: ${rawOutput.length}'
        };
      }

      // Depuración: imprime los logits crudos.
      // ignore: avoid_print
      print('TFLite raw output: $rawOutput');

      // Aplica softmax estable numéricamente para convertir logits en probabilidades.
      final maxVal = rawOutput.reduce(math.max);
      final exps = rawOutput.map((v) => math.exp(v - maxVal)).toList();
      final sumExps = exps.reduce((a, b) => a + b);
      final probs = exps.map((e) => e / sumExps).toList();

      // Depuración: imprime las probabilidades finales.
      // ignore: avoid_print
      print('TFLite softmax probs: $probs');

      var maxIdx = 0;
      for (var j = 1; j < probs.length; j++) {
        if (probs[j] > probs[maxIdx]) maxIdx = j;
      }

      final labels = ['Fácil', 'Medio', 'Difícil'];
      final label = (maxIdx >= 0 && maxIdx < labels.length) ? labels[maxIdx] : 'Desconocido';
      final percentage = (probs[maxIdx] * 100).clamp(0.0, 100.0);

      return {
        'label': label,
        'percentage': percentage,
        'raw': probs, // consistent with web: raw contains probabilities (0..1)
        'probs': probs,
        'logits': rawOutput,
      };
    } catch (e, s) {
      // ignore: avoid_print
      print('TFLite predict error: $e\n$s');
      return {
        'label': 'Error',
        'percentage': 0.0,
        'raw': [],
        'probs': [],
        'error': e.toString()
      };
    }
  }

  Map<String, dynamic> _predictHeuristic(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      return {'label': 'Desconocido', 'percentage': 0.0, 'raw': [0.0, 0.0, 0.0], 'probs': [0.0, 0.0, 0.0]};
    }

    final sentences = RegExp(r'[.!?]+').allMatches(normalized).length;
    final words = normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final wordCount = math.max(1, words.length);
    final sentenceCount = math.max(1, sentences);

    var syllables = 0;
    for (final word in words) {
      syllables += _estimateSyllables(word);
    }

    final avgSyllPerWord = syllables / wordCount;
    final wordsPerSentence = wordCount / sentenceCount;
    final score = (206.835 - (62.3 * avgSyllPerWord) - (0.5 * wordsPerSentence)).clamp(0.0, 100.0);

    final centers = [80.0, 50.0, 20.0];
    const scale = 18.0;
    final kernels = centers.map((c) => math.exp(-math.pow(score - c, 2) / (2 * scale * scale))).toList();
    final sumK = kernels.reduce((a, b) => a + b);
    final probs = kernels.map((k) => k / sumK).toList();

    var maxIdx = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[maxIdx]) maxIdx = i;
    }

    final labels = ['Fácil', 'Medio', 'Difícil'];
    return {
      'label': labels[maxIdx],
      'percentage': (probs[maxIdx] * 100).clamp(0.0, 100.0),
      'raw': probs,
      'probs': probs,
      'warning': _modelLoadError ?? _tokenizerLoadError,
    };
  }

  int _estimateSyllables(String word) {
    final w = word.replaceAll(RegExp(r'[^a-záéíóúüñ]'), '');
    if (w.isEmpty) return 1;
    const vowels = 'aeiouáéíóúü';
    var count = 0;
    var prevVowel = false;
    for (var i = 0; i < w.length; i++) {
      final c = w[i];
      final isVowel = vowels.contains(c);
      if (isVowel && !prevVowel) {
        count++;
      }
      prevVowel = isVowel;
    }
    return math.max(1, count);
  }
}
