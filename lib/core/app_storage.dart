/// Define las claves utilizadas para guardar datos en almacenamiento local (SharedPreferences).
/// 
/// Esta clase centraliza todas las claves de almacenamiento para evitar errores
/// de tipografía y mantener consistencia en toda la aplicación.
/// 
/// Uso:
/// ```dart
/// final prefs = await SharedPreferences.getInstance();
/// prefs.setString(AppStorage.sessionEmailKey, 'user@example.com');
/// ```
class AppStorage {
  /// Clave para guardar la lista de usuarios registrados en el dispositivo.
  static const usersKey = 'lectum_users_v1';
  
  /// Clave para guardar el correo de la sesión actual.
  static const sessionEmailKey = 'lectum_session_email';
  
  /// Clave para guardar el correo recordado (para la opción "Recuérdame").
  static const rememberedEmailKey = 'lectum_remembered_email';
  
  /// Clave para guardar la contraseña recordada (para la opción "Recuérdame").
  /// NOTA: Se guarda localmente de forma no cifrada, solo en dispositivos seguros.
  static const rememberedPasswordKey = 'lectum_remembered_password';
  
  /// Prefijo para las claves de documentos guardados.
  /// Cada documento usa esta clave + su identificador único.
  static const docsPrefix = 'lectum_docs_';
}
