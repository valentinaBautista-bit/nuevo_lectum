import 'dart:math' as math;

/// Implementación alternativa web para TfliteService.
/// Usa una heurística liviana para que la app siga funcionando en web,
/// donde `dart:ffi` no es compatible.
class TfliteService {
  TfliteService._();
  static final TfliteService instance = TfliteService._();

  Future<void> loadModel() async {
    // Sin operación en web.
  }

  /// Heurística simple basada en sílabas promedio por palabra y
  /// palabras por oración para estimar la dificultad lectora.
  /// Devuelve la misma estructura que el servicio nativo.
  Future<Map<String, dynamic>> predict(String text) async {
    final normalized = text.toLowerCase().trim();
    if (normalized.isEmpty) {
      return {'label': 'Desconocido', 'percentage': 0.0, 'raw': [0.0, 0.0, 0.0]};
    }

    final sentences = RegExp(r'[.!?]+').allMatches(normalized).length;
    final words = normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final wordCount = math.max(1, words.length);
    final sentenceCount = math.max(1, sentences);

    int syllables = 0;
    for (final w in words) {
      syllables += _estimateSyllables(w);
    }

    final avgSyllPerWord = syllables / wordCount;
    final wordsPerSentence = wordCount / sentenceCount;

    // Puntaje aproximado de facilidad de lectura (más alto = más fácil).
    final score = (206.835 - (62.3 * avgSyllPerWord) - (0.5 * wordsPerSentence)).clamp(0.0, 100.0);

    // Convierte el puntaje en probabilidades de Fácil/Medio/Difícil
    // usando núcleos gaussianos.
    final centers = [80.0, 50.0, 20.0];
    const scale = 18.0; // Controla la dispersión de cada núcleo.
    final kernels = centers
        .map((c) => math.exp(-math.pow(score - c, 2) / (2 * scale * scale)))
        .toList();
    final sumK = kernels.reduce((a, b) => a + b);
    final probs = kernels.map((k) => k / sumK).toList();

    // Depuración: imprime puntaje y probabilidades.
    // ignore: avoid_print
    print('Web heuristic score: $score, probs: $probs');

    final labels = ['Fácil', 'Medio', 'Difícil'];
    var maxIdx = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[maxIdx]) maxIdx = i;
    }

    final percentage = (probs[maxIdx] * 100).clamp(0.0, 100.0);

    return {'label': labels[maxIdx], 'percentage': percentage, 'raw': probs, 'probs': probs};
  }

  int _estimateSyllables(String word) {
    final w = word.replaceAll(RegExp(r'[^a-záéíóúüñ]'), '');
    if (w.isEmpty) return 1;
    final vowels = 'aeiouáéíóúü';
    int count = 0;
    bool prevVowel = false;
    for (var i = 0; i < w.length; i++) {
      final c = w[i];
      final isV = vowels.contains(c);
      if (isV && !prevVowel) {
        count++;
      }
      prevVowel = isV;
    }
    return math.max(1, count);
  }
}
