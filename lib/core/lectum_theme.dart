import 'package:flutter/material.dart';

/// Define la paleta de colores y degradados que se utilizan en toda la aplicación.
/// Esta clase centraliza los colores para mantener consistencia visual en la interfaz.
/// 
/// La paleta utiliza tonos cálidos y suaves (tonos tierra y verdes pastel)
/// para proporcionar una experiencia de lectura cómoda para personas con dislexia.
class LectumColors {
  /// Color de fondo principal: tono crema claro y neutro.
  static const bg = Color(0xFFFAF6F0);
  
  /// Color de paneles y tarjetas: blanco cálido con ligero tinte crema.
  static const panel = Color(0xFFFEFBF6);
  
  /// Color menta: verde pastel utilizado para acentos y elementos interactivos.
  static const mint = Color(0xFFB7D7B9);
  
  /// Color azul: actualmente es un alias del color menta (verde pastel).
  static const blue = Color(0xFFB7D7B9);
  
  /// Verde profundo: utilizado en botones y elementos destacados.
  static const deepGreen = Color(0xFF92B99A);
  
  /// Color de texto: marrón oscuro para buen contraste y legibilidad.
  static const text = Color(0xFF5D4C40);
  
  /// Color atenuado: gris marrón para textos secundarios y elementos deshabilitados.
  static const muted = Color(0xFF8B7A6E);
  
  /// Color de bordes: gris claro para separar elementos sin ser invasivo.
  static const border = Color(0xFFEDE4D4);
}

/// Degradado de fondo principal: transición suave de tonos para el fondo de toda la aplicación.
/// Va de claro a oscuro sutilmente para crear profundidad sin ser distractivo.
const LinearGradient lectumBgGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFFCF9F3), Color(0xFFFAF6F0), Color(0xFFFEFBF6)],
  stops: [0.0, 0.52, 1.0],
);

/// Degradado de paneles: efecto sutil diagonal para dar volumen a tarjetas y elementos.
/// Se utiliza en contenedores y paneles para distinguirlos del fondo principal.
const LinearGradient lectumPanelGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFFCF7), Color(0xFFFAF6F0)],
);
