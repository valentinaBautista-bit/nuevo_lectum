import 'dart:math';
import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';
import '../l10n/app_strings.dart';
import '../models/app_user.dart';
import '../models/editor_prefs.dart';
import '../models/saved_doc.dart';
import '../services/app_services.dart';
import '../widgets/color_option.dart';
import '../widgets/lectum_gradient_background.dart';
import '../services/tflite_service.dart';

/// Controlador de texto personalizado que resalta la palabra actual.
/// 
/// Se utiliza para proporcionar asistencia de lectura destacando
/// la palabra por la que el usuario está leyendo. También puede
/// forzar mayúsculas para facilitar la lectura.
/// 
/// Características:
/// - Resalta un rango de texto con color de fondo especial
/// - Opcionalmente muestra todo el texto en mayúsculas
/// - Se integra con TextEditingController para mantener funcionalidad completa
class ReadingTrackingTextController extends TextEditingController {
  ReadingTrackingTextController({super.text});

  // Rango de texto que se pinta como palabra actual en modo lectura.
  TextRange? _highlightedRange;
  
  // Permite mostrar el texto completo en mayúsculas para lectura asistida.
  bool _forceUppercase = false;

  /// Actualiza el rango de texto que debe resaltarse.
  void setHighlightedRange(TextRange? value) {
    _highlightedRange = value;
    notifyListeners();
  }

  /// Activa/desactiva el modo de mayúsculas forzadas.
  void setForceUppercase(bool value) {
    _forceUppercase = value;
    notifyListeners();
  }

  /// Convierte el texto a mayúsculas si está activado.
  String _displayText(String value) {
    return _forceUppercase ? value.toUpperCase() : value;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final textValue = text;
    final range = _highlightedRange;

    if (range == null ||
        range.start < 0 ||
        range.end > textValue.length ||
        range.start >= range.end) {
      return TextSpan(style: style, text: _displayText(textValue));
    }

    final baseStyle = style ?? const TextStyle();
    final highlightStyle = baseStyle.copyWith(
      backgroundColor: const Color(0xFFFFEAA8),
      color: const Color(0xFF2B2B2B),
      fontWeight: FontWeight.w700,
    );

    return TextSpan(
      style: baseStyle,
      children: [
        if (range.start > 0)
          TextSpan(text: _displayText(textValue.substring(0, range.start))),
        TextSpan(
          text: _displayText(textValue.substring(range.start, range.end)),
          style: highlightStyle,
        ),
        if (range.end < textValue.length)
          TextSpan(text: _displayText(textValue.substring(range.end))),
      ],
    );
  }
}

/// Pantalla principal de edición y lectura con estilos personalizables.
/// 
/// EditorScreen es el corazón de Lectum. Permite a los usuarios:
/// - Escribir, editar y formatear texto
/// - Personalizar colores, fuentes, espaciado
/// - Recibir asistencia de lectura (resaltado de palabras)
/// - Guardar documentos
/// - Guardar y reutilizar configuraciones de estilo
/// 
/// Características de accesibilidad:
/// - Alto contraste de colores
/// - Espaciado generoso entre líneas
/// - Tamaños de fuente flexibles
/// - Modo mayúsculas para facilitar la lectura
class EditorScreen extends StatefulWidget {
  /// Pantalla principal de edición: aplica estilo, guarda y guía la lectura.
  const EditorScreen({
    required this.user,
    this.initialText,
    this.existingDoc,
    super.key,
  });

  final AppUser user;
  final String? initialText;
  final SavedDoc? existingDoc;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final ReadingTrackingTextController _textCtrl;
  late ScrollController _scrollController;
  EditorPrefs prefs = EditorPrefs.initial();
  bool _isTrackingReading = false;
  bool _uppercaseReading = false;
  int _currentWordIndex = -1;
  List<TextRange> _wordRanges = <TextRange>[];
  String _lastKnownText = '';
  String? _analysisLabel;
  String? _analysisError;
  double? _analysisPercentage;
  bool _isAnalyzing = false;
  List<double>? _analysisRaw;

  Color _difficultyBaseColor() {
    if (_analysisLabel == null) return LectumColors.mint;
    switch (_analysisLabel) {
      case 'Fácil':
        return const Color(0xFF33A852); // green
      case 'Medio':
        return const Color(0xFFD98E2B); // amber
      case 'Difícil':
        return const Color(0xFFD9303E); // red
      default:
        return LectumColors.mint;
    }
  }

  final List<Color> bgOptions = const [
    Color(0xFFF5F1E8),
    Color(0xFFEEE7D8),
    Color(0xFFE6EEF2),
    Color(0xFFE2EDE6),
    Color(0xFFEADFE7),
  ];

  final List<Color> textOptions = const [
    Color(0xFF555555),
    Color(0xFF2D2D2D),
    Color(0xFF2E4A58),
    Color(0xFF244B3F),
  ];

  final List<String> fonts = const ['Arial', 'OpenDyslexic', 'Comic Sans MS'];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _textCtrl = ReadingTrackingTextController(text: widget.initialText ?? '');
    debugPrint('🔍 EditorScreen.initState initialText: "${widget.initialText ?? ''}"');
    _textCtrl.setForceUppercase(_uppercaseReading);
    _lastKnownText = _textCtrl.text;
    _textCtrl.addListener(_onTextChanged);
    final sourceDoc = widget.existingDoc;
    if (sourceDoc != null) {
      prefs = EditorPrefs(
        backgroundColor: Color(sourceDoc.backgroundColorValue),
        textColor: Color(sourceDoc.textColorValue),
        fontFamily: sourceDoc.fontFamily,
        fontSize: sourceDoc.fontSize,
        lineSpacing: sourceDoc.lineSpacing,
        letterSpacing: sourceDoc.letterSpacing,
      );
    }
  }

  @override
  void dispose() {
    _textCtrl.removeListener(_onTextChanged);
    _textCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Mostrar el texto inicial en un diálogo visible después del primer frame
    if (widget.initialText != null && widget.initialText!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Mostrar una notificación breve (Snackbar) informando que se recibió texto.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Texto recibido'),
            duration: Duration(seconds: 2),
          ),
        );
      });
    }
  }

  void _onTextChanged() {
    if (_textCtrl.text == _lastKnownText) {
      return;
    }
    _lastKnownText = _textCtrl.text;
    if (_isTrackingReading) {
      _clearReadingTracking();
    }
  }

  List<TextRange> _extractWordRanges(String text) {
    // Dividir el texto por palabras visibles para poder avanzar una por una.
    final matches = RegExp(r'\S+').allMatches(text);
    return matches
        .map((match) => TextRange(start: match.start, end: match.end))
        .toList();
  }

  void _focusWord(int index) {
    if (index < 0 || index >= _wordRanges.length) {
      return;
    }
    // Marcar la palabra actual y mover el cursor al final de esa palabra.
    _currentWordIndex = index;
    final range = _wordRanges[index];
    _textCtrl.setHighlightedRange(range);
    _textCtrl.selection = TextSelection.collapsed(offset: range.end);

    // Auto-scroll para que la palabra esté visible en el centro
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Calcular aproximadamente la altura de cada línea
      final lineHeight = prefs.fontSize * prefs.lineSpacing;
      
      // Contar cuántas líneas hay hasta la palabra actual
      final textBeforeWord = _textCtrl.text.substring(0, range.start);
      final lineNumber = '\n'.allMatches(textBeforeWord).length;
      
      // Calcular posición aproximada de la palabra en el scroll
      final targetOffset = lineNumber * lineHeight - 80;
      
      // Hacer scroll suavemente
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _startReadingTracking() {
    final strings = AppStrings.of(context);
    final text = _textCtrl.text;
    final ranges = _extractWordRanges(text);
    if (ranges.isEmpty) {
      _snack(strings.writeTextFirst);
      return;
    }
    setState(() {
      // Activar el modo de lectura con la primera palabra resaltada.
      _wordRanges = ranges;
      _isTrackingReading = true;
      _focusWord(0);
    });
  }

  void _nextWord() {
    if (!_isTrackingReading || _wordRanges.isEmpty) {
      return;
    }
    if (_currentWordIndex < _wordRanges.length - 1) {
      setState(() {
        _focusWord(_currentWordIndex + 1);
      });
    }
  }

  void _previousWord() {
    if (!_isTrackingReading || _wordRanges.isEmpty) {
      return;
    }
    if (_currentWordIndex > 0) {
      setState(() {
        _focusWord(_currentWordIndex - 1);
      });
    }
  }

  void _clearReadingTracking() {
    setState(() {
      // Salir del modo de lectura y quitar cualquier resaltado activo.
      _isTrackingReading = false;
      _currentWordIndex = -1;
      _wordRanges = <TextRange>[];
      _textCtrl.setHighlightedRange(null);
    });
  }

  void _setReadingUppercase(bool value) {
    setState(() {
      // Cambiar el estilo visible del texto sin modificar el contenido real.
      _uppercaseReading = value;
    });
    _textCtrl.setForceUppercase(value);
  }

  Widget _readingTrackerBar(AppStrings strings) {
    final active = _isTrackingReading && _wordRanges.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 560;
        final difficultyBlock = Column(
          crossAxisAlignment: isCompact ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            const Text(
              'Dificultad',
              style: TextStyle(
                color: LectumColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: _analysisRaw != null ? _showAnalysisDetails : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: BoxConstraints(maxWidth: isCompact ? constraints.maxWidth : 260),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _difficultyBaseColor().withValues(alpha: _analysisLabel == null ? 0.06 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _difficultyBaseColor().withValues(alpha: _analysisLabel == null ? 0.6 : 0.9)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_analysisLabel != null)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: _difficultyBaseColor(),
                          shape: BoxShape.circle,
                        ),
                      ),
                    Flexible(
                      child: Text(
                        _analysisError != null
                            ? 'Error: ${_analysisError!}'
                            : (_analysisLabel == null
                                ? '-'
                                : '$_analysisLabel · ${_analysisPercentage?.toStringAsFixed(1) ?? '0.0'}%'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _analysisError != null ? Colors.redAccent : LectumColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isAnalyzing) ...[
              const SizedBox(height: 4),
              const Text(
                'Analizando...',
                style: TextStyle(
                  color: LectumColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );

        final topRow = isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        strings.readingMode,
                        style: const TextStyle(
                          color: LectumColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      ChoiceChip(
                        label: Text(strings.normalReading),
                        selected: !_uppercaseReading,
                        onSelected: (_) => _setReadingUppercase(false),
                      ),
                      ChoiceChip(
                        label: Text(strings.uppercaseReading),
                        selected: _uppercaseReading,
                        onSelected: (_) => _setReadingUppercase(true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  difficultyBlock,
                ],
              )
            : Row(
                children: [
                  Text(
                    strings.readingMode,
                    style: const TextStyle(
                      color: LectumColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(strings.normalReading),
                    selected: !_uppercaseReading,
                    onSelected: (_) => _setReadingUppercase(false),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(strings.uppercaseReading),
                    selected: _uppercaseReading,
                    onSelected: (_) => _setReadingUppercase(true),
                  ),
                  const Spacer(),
                  difficultyBlock,
                ],
              );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LectumColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              topRow,
              const SizedBox(height: 4),
              isCompact
                  ? Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.start,
                      children: [
                        Text(
                          active
                              ? '${strings.readingTracker}: ${_currentWordIndex + 1}/${_wordRanges.length}'
                              : strings.readingTracker,
                          style: const TextStyle(
                            color: LectumColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          onPressed: active ? _previousWord : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                          tooltip: strings.previousWord,
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          onPressed: active ? _nextWord : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                          tooltip: strings.nextWord,
                          visualDensity: VisualDensity.compact,
                        ),
                        TextButton.icon(
                          onPressed: active ? _clearReadingTracking : _startReadingTracking,
                          icon: Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                          label: Text(active ? strings.stopTracking : strings.startTracking),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            active
                                ? '${strings.readingTracker}: ${_currentWordIndex + 1}/${_wordRanges.length}'
                                : strings.readingTracker,
                            style: const TextStyle(
                              color: LectumColors.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: active ? _previousWord : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                          tooltip: strings.previousWord,
                        ),
                        IconButton(
                          onPressed: active ? _nextWord : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                          tooltip: strings.nextWord,
                        ),
                        TextButton.icon(
                          onPressed: active ? _clearReadingTracking : _startReadingTracking,
                          icon: Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                          label: Text(active ? strings.stopTracking : strings.startTracking),
                        ),
                      ],
                    ),
            ],
          ),
        );
      },
    );
  }

  void _adaptWithAi() {
    _adaptWithAiAsync();
  }

  Future<void> _adaptWithAiAsync() async {
    final strings = AppStrings.of(context);
    final source = _textCtrl.text.trim();
    if (source.isEmpty) {
      _snack(strings.writeTextFirst);
      return;
    }
    setState(() {
      _isAnalyzing = true;
    });

    try {
      final result = await TfliteService.instance.predict(source);
      final label = result['label'] as String? ?? 'Desconocido';
      final percentage = (result['percentage'] as num?)?.toDouble() ?? 0.0;
      final errorText = result['error']?.toString();

      // Only surface hard failures; heuristic fallbacks should still render a result.
      if (label == 'Error' && errorText != null && errorText.isNotEmpty) {
        final msg = errorText;
        _snack('Análisis: $msg');
      }

      // Save result in state so UI shows it next to reading mode
      setState(() {
        _analysisLabel = label;
        _analysisPercentage = percentage;
        _analysisError = (label == 'Error' && errorText != null && errorText.isNotEmpty) ? errorText : null;
        final raw = result['raw'];
        if (raw is List) {
          _analysisRaw = raw.map((e) => (e as num).toDouble()).toList();
        } else {
          _analysisRaw = null;
        }
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _analysisLabel = 'Error';
        _analysisPercentage = null;
        _analysisRaw = null;
        _isAnalyzing = false;
      });
    }
  }

  void _showAnalysisDetails() {
    if (_analysisError != null) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error en el análisis'),
          content: Text(_analysisError!),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar')),
          ],
        ),
      );
      return;
    }
    if (_analysisRaw == null) return;
    final labels = ['Fácil', 'Medio', 'Difícil'];
    showDialog<void>(
      context: context,
      builder: (context) {
        final count = min(_analysisRaw!.length, labels.length);
        final probs = _analysisRaw!.sublist(0, count).map((e) => (e * 100.0)).toList();
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _analysisLabel ?? 'Resultado',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${_analysisPercentage?.toStringAsFixed(1) ?? '0.0'}%',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                maxWidth: MediaQuery.sizeOf(context).width * 0.9,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(count, (i) {
                    final pct = probs[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(labels[i], style: const TextStyle(fontSize: 16))),
                              Text('${pct.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 14, color: Colors.black54)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (pct / 100.0).clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: Colors.black12,
                              valueColor: AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          );
      },
    );
  }

  Future<void> _saveDoc() async {
    final strings = AppStrings.of(context);
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      _snack(strings.noTextToSave);
      return;
    }
    final title = text.split('\n').first.trim();
    await docs.upsertDoc(
      widget.user.email,
      SavedDoc(
        title: title.isEmpty ? strings.adaptedDocument : title,
        content: text,
        createdAt: widget.existingDoc?.createdAt ?? DateTime.now(),
        backgroundColorValue: prefs.backgroundColor.toARGB32(),
        textColorValue: prefs.textColor.toARGB32(),
        fontFamily: prefs.fontFamily,
        fontSize: prefs.fontSize,
        lineSpacing: prefs.lineSpacing,
        letterSpacing: prefs.letterSpacing,
      ),
      existingDoc: widget.existingDoc,
    );
    _snack(
      widget.existingDoc == null
          ? strings.documentSaved()
          : strings.savedChanges,
    );
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _settingsSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LectumColors.border.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: LectumColors.mint.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: LectumColors.deepGreen),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: LectumColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _sliderLabel(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: LectumColors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: LectumColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _openSettingsPanel() async {
    final strings = AppStrings.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void updatePrefs(EditorPrefs nextPrefs) {
              setState(() {
                prefs = nextPrefs;
              });
              setModalState(() {});
            }

            return SafeArea(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                decoration: BoxDecoration(
                  gradient: lectumPanelGradient,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: LectumColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFAA9A85).withValues(alpha: 0.16),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded),
                              color: LectumColors.muted,
                              tooltip: 'Cerrar preferencias',
                            ),
                          ],
                        ),
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: LectumColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFD9EAD8), Color(0xFFC8DCC6)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: Color(0xFF315043),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.textSettings,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 19,
                                    color: LectumColors.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Ajusta la lectura a tu gusto sin perder claridad.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: LectumColors.muted,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _settingsSectionCard(
                        title: strings.typography,
                        icon: Icons.edit_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: LectumColors.border.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                              ),
                              child: DropdownButtonFormField<String>(
                                initialValue: prefs.fontFamily,
                                isExpanded: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: LectumColors.muted,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                dropdownColor: const Color(0xFFFFFCF7),
                                items: fonts
                                    .map(
                                      (f) => DropdownMenuItem<String>(
                                        value: f,
                                        child: Text(f),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) {
                                    return;
                                  }
                                  updatePrefs(
                                    EditorPrefs(
                                      backgroundColor: prefs.backgroundColor,
                                      textColor: prefs.textColor,
                                      fontFamily: value,
                                      fontSize: prefs.fontSize,
                                      lineSpacing: prefs.lineSpacing,
                                      letterSpacing: prefs.letterSpacing,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            _sliderLabel(
                              strings.size,
                              '${prefs.fontSize.toStringAsFixed(0)} px',
                            ),
                            Slider(
                              value: prefs.fontSize,
                              min: 14,
                              max: 34,
                              activeColor: LectumColors.mint,
                              onChanged: (value) {
                                updatePrefs(
                                  EditorPrefs(
                                    backgroundColor: prefs.backgroundColor,
                                    textColor: prefs.textColor,
                                    fontFamily: prefs.fontFamily,
                                    fontSize: value,
                                    lineSpacing: prefs.lineSpacing,
                                    letterSpacing: prefs.letterSpacing,
                                  ),
                                );
                              },
                            ),
                            _sliderLabel(
                              strings.lineSpacing,
                              prefs.lineSpacing.toStringAsFixed(1),
                            ),
                            Slider(
                              value: prefs.lineSpacing,
                              min: 1.1,
                              max: 2.5,
                              activeColor: LectumColors.mint,
                              onChanged: (value) {
                                updatePrefs(
                                  EditorPrefs(
                                    backgroundColor: prefs.backgroundColor,
                                    textColor: prefs.textColor,
                                    fontFamily: prefs.fontFamily,
                                    fontSize: prefs.fontSize,
                                    lineSpacing: value,
                                    letterSpacing: prefs.letterSpacing,
                                  ),
                                );
                              },
                            ),
                            _sliderLabel(
                              strings.letterSpacing,
                              '${prefs.letterSpacing.toStringAsFixed(1)} px',
                            ),
                            Slider(
                              value: prefs.letterSpacing,
                              min: 0,
                              max: 4,
                              activeColor: LectumColors.mint,
                              onChanged: (value) {
                                updatePrefs(
                                  EditorPrefs(
                                    backgroundColor: prefs.backgroundColor,
                                    textColor: prefs.textColor,
                                    fontFamily: prefs.fontFamily,
                                    fontSize: prefs.fontSize,
                                    lineSpacing: prefs.lineSpacing,
                                    letterSpacing: value,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _settingsSectionCard(
                        title: strings.backgroundColor,
                        icon: Icons.format_color_fill_rounded,
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: bgOptions.map((color) {
                            final selected = color == prefs.backgroundColor;
                            return ColorOption(
                              color: color,
                              selected: selected,
                              onTap: () {
                                updatePrefs(
                                  EditorPrefs(
                                    backgroundColor: color,
                                    textColor: prefs.textColor,
                                    fontFamily: prefs.fontFamily,
                                    fontSize: prefs.fontSize,
                                    lineSpacing: prefs.lineSpacing,
                                    letterSpacing: prefs.letterSpacing,
                                  ),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _settingsSectionCard(
                        title: strings.textColor,
                        icon: Icons.format_paint_rounded,
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: textOptions.map((color) {
                            final selected = color == prefs.textColor;
                            return ColorOption(
                              color: color,
                              selected: selected,
                              onTap: () {
                                updatePrefs(
                                  EditorPrefs(
                                    backgroundColor: prefs.backgroundColor,
                                    textColor: color,
                                    fontFamily: prefs.fontFamily,
                                    fontSize: prefs.fontSize,
                                    lineSpacing: prefs.lineSpacing,
                                    letterSpacing: prefs.letterSpacing,
                                  ),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.editor,
              style: const TextStyle(
                color: LectumColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              strings.personalizeText,
              style: const TextStyle(color: LectumColors.muted, fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.white.withValues(alpha: 0.84),
        actions: [
          IconButton(
            onPressed: _openSettingsPanel,
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.edit,
          ),
          IconButton(
            onPressed: _saveDoc,
            icon: const Icon(Icons.save_outlined),
            tooltip: strings.save,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Área de edición con scroll interno
          LectumGradientBackground(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 180),
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 320),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: prefs.backgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: LectumColors.border),
                  ),
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: TextField(
                      controller: _textCtrl,
                      minLines: 10,
                      maxLines: null,
                      style: TextStyle(
                        color: prefs.textColor,
                        fontSize: prefs.fontSize,
                        height: prefs.lineSpacing,
                        letterSpacing: prefs.letterSpacing,
                        fontFamily: prefs.fontFamily,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: strings.textHint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Controles fijos en la parte inferior
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                border: Border(
                  top: BorderSide(
                    color: LectumColors.border,
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Siempre mostrar bar de seguimiento
                      _readingTrackerBar(strings),
                      const SizedBox(height: 12),
                      // Botón de IA
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: LectumColors.mint,
                            foregroundColor: const Color(0xFF21483D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: _adaptWithAi,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                          label: Text(
                            strings.adaptWithAi,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
