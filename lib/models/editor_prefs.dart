import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';

/// Reúne la configuración visual que usa el editor de lectura.
/// 
/// Esta clase encapsula todas las preferencias visuales del editor:
/// colores, fuente, tamaño del texto, espaciado entre líneas y letras.
/// 
/// Se utiliza para:
/// - Almacenar preferencias del usuario
/// - Aplicar estilos consistentes en el editor
/// - Replicar preferencias en nuevos documentos
/// 
/// Propiedades:
/// - [backgroundColor]: Color de fondo del área de edición
/// - [textColor]: Color del texto
/// - [fontFamily]: Familia de fuentes a usar (ej: 'Arial')
/// - [fontSize]: Tamaño del texto en puntos
/// - [lineSpacing]: Espaciado entre líneas (multiplicador)
/// - [letterSpacing]: Espaciado entre caracteres
class EditorPrefs {
  const EditorPrefs({
    required this.backgroundColor,
    required this.textColor,
    required this.fontFamily,
    required this.fontSize,
    required this.lineSpacing,
    required this.letterSpacing,
  });

  final Color backgroundColor;
  final Color textColor;
  final String fontFamily;
  final double fontSize;
  final double lineSpacing;
  final double letterSpacing;

  /// Crea una configuración de editor con los valores por defecto de Lectum.
  /// 
  /// Estos valores están optimizados para legibilidad en personas con dislexia:
  /// - Espaciado generoso entre líneas (1.7)
  /// - Fuente clara y legible (Arial)
  /// - Tamaño accesible (22pt)
  /// - Colores suaves del tema
  /// 
  /// Se utiliza cuando se abre un nuevo documento o se reinician las preferencias.
  static EditorPrefs initial() => const EditorPrefs(
        backgroundColor: LectumColors.bg,
        textColor: LectumColors.text,
        fontFamily: 'Arial',
        fontSize: 22,
        lineSpacing: 1.7,
        letterSpacing: 0.4,
      );
}
