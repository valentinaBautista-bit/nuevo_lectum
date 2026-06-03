import 'package:flutter/material.dart';

/// Normaliza valores de idioma guardados en español o inglés.
/// 
/// Valida y estandariza cadenas de idioma para asegurar que solo se acepten
/// 'es' o 'en'. Esto previene errores si el usuario guarda valores inconsistentes.
/// 
/// Parámetros:
/// - [value]: Cadena de idioma guardada (puede estar en mayúsculas, con espacios, etc.)
/// 
/// Retorna:
/// - 'es' o 'en' según lo que se detecte; por defecto retorna 'es'
String normalizeLanguagePreference(String? value) {
  final normalized = value?.trim().toLowerCase() ?? 'es';
  if (normalized.startsWith('en')) {
    return 'en';
  }
  if (normalized.startsWith('es') ||
      normalized.startsWith('spa') ||
      normalized.contains('espan') ||
      normalized.contains('spanish')) {
    return 'es';
  }
  return 'es';
}

/// Convierte una preferencia de idioma en una instancia de [Locale] para Flutter.
/// 
/// La instancia de [Locale] se usa con el sistema de localización de Flutter
/// para cambiar el idioma de los textos en la interfaz.
/// 
/// Parámetros:
/// - [value]: Cadena de idioma (ej: 'es', 'en', 'spanish')
/// 
/// Retorna:
/// - Un objeto [Locale] normalizado listo para usar en MaterialApp
Locale localeFromLanguagePreference(String? value) {
  return Locale(normalizeLanguagePreference(value));
}

/// Controla el idioma activo de la aplicación usando ValueNotifier.
/// 
/// Esta clase centraliza la gestión del idioma y permite que cualquier parte
/// de la aplicación escuche cambios de idioma y se actualice automáticamente
/// cuando se cambia la preferencia.
/// 
/// Uso:
/// - Acceder al idioma actual: AppLocaleController.locale.value
/// - Cambiar el idioma: AppLocaleController.setLanguagePreference('en')
class AppLocaleController {
  AppLocaleController._();

  /// ValueNotifier que almacena y notifica cambios del idioma actual.
  /// Por defecto es español ('es').
  static final ValueNotifier<Locale> locale =
      ValueNotifier<Locale>(const Locale('es'));

  /// Actualiza el idioma global de la aplicación y notifica a todos los listeners.
  /// 
  /// Parámetros:
  /// - [value]: Cadena de idioma a establecer (ej: 'es', 'en', 'spanish')
  static void setLanguagePreference(String? value) {
    // Actualizar el idioma global para refrescar la interfaz.
    locale.value = localeFromLanguagePreference(value);
  }
}

