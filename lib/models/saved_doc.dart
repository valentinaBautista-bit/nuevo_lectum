import '../core/lectum_theme.dart';

/// Representa un documento de texto guardado con su formato y estilos.
/// 
/// Cada documento guarda el contenido editado junto con todas las preferencias
/// visuales que el usuario aplicó (colores, fuentes, espaciado, etc.).
/// Se sincroniza con Firestore para persistencia en la nube.
/// 
/// Propiedades principales:
/// - [title]: Nombre del documento
/// - [content]: Texto del documento
/// - [createdAt]: Fecha de creación/modificación
/// - Estilos: colores de fondo y texto, familia de fuente, espaciado
class SavedDoc {
  const SavedDoc({
    required this.title,
    required this.content,
    required this.createdAt,
    required this.backgroundColorValue,
    required this.textColorValue,
    required this.fontFamily,
    required this.fontSize,
    required this.lineSpacing,
    required this.letterSpacing,
  });

  final String title;
  final String content;
  final DateTime createdAt;
  final int backgroundColorValue;
  final int textColorValue;
  final String fontFamily;
  final double fontSize;
  final double lineSpacing;
  final double letterSpacing;

  /// Convierte el documento a un diccionario para guardar en Firestore.
  Map<String, dynamic> toJson() => {
        'title': title,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'backgroundColorValue': backgroundColorValue,
        'textColorValue': textColorValue,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'lineSpacing': lineSpacing,
        'letterSpacing': letterSpacing,
      };

  /// Crea un documento desde datos de Firestore.
  /// 
  /// Proporciona valores por defecto seguros si faltan campos:
  /// - Título vacío si no existe → "Sin titulo"
  /// - Colores por defecto de LectumColors
  /// - Espaciado estándar para legibilidad
  factory SavedDoc.fromJson(Map<String, dynamic> json) => SavedDoc(
        title: json['title'] as String? ?? 'Sin titulo',
        content: json['content'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        backgroundColorValue: (json['backgroundColorValue'] as num?)?.toInt() ??
            LectumColors.bg.toARGB32(),
        textColorValue: (json['textColorValue'] as num?)?.toInt() ??
            LectumColors.text.toARGB32(),
        fontFamily: json['fontFamily'] as String? ?? 'Arial',
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 22,
        lineSpacing: (json['lineSpacing'] as num?)?.toDouble() ?? 1.7,
        letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.4,
      );
}
