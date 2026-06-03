import '../core/app_locale_controller.dart';

/// Representa un usuario autenticado en la aplicación.
/// 
/// Esta clase almacena información del usuario tanto de Firebase como las
/// preferencias locales (idioma, notificaciones). Se sincroniza con Firestore.
/// 
/// Propiedades:
/// - [name]: Nombre de usuario (utilizado para identificar en la interfaz)
/// - [email]: Correo electrónico único del usuario
/// - [password]: Contraseña (vacía para usuarios de proveedores sociales)
/// - [joinedAt]: Fecha de creación de la cuenta
/// - [notificationsEnabled]: Si el usuario desea recibir notificaciones
/// - [language]: Idioma preferido del usuario ('es' o 'en')
/// - [provider]: Proveedor de autenticación ('password', 'Google', etc.)
class AppUser {
  const AppUser({
    required this.name,
    required this.email,
    required this.password,
    required this.joinedAt,
    required this.notificationsEnabled,
    required this.language,
    this.provider,
  });

  final String name;
  final String email;
  final String password;
  final DateTime joinedAt;
  final bool notificationsEnabled;
  final String language;
  final String? provider;

  AppUser copyWith({
    String? name,
    String? email,
    String? password,
    DateTime? joinedAt,
    bool? notificationsEnabled,
    String? language,
    String? provider,
  }) =>
      AppUser(
        name: name ?? this.name,
        email: email ?? this.email,
        password: password ?? this.password,
        joinedAt: joinedAt ?? this.joinedAt,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        language: language ?? this.language,
        provider: provider ?? this.provider,
      );

  /// Convierte el usuario a un diccionario para ser guardado en Firestore.
  /// 
  /// Se utiliza para serializar el usuario cuando se guarda en la base de datos.
  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
        'joinedAt': joinedAt.toIso8601String(),
        'notificationsEnabled': notificationsEnabled,
        'language': language,
        'provider': provider,
      };

  /// Crea un usuario desde un diccionario de Firestore.
  /// 
  /// Se utiliza para deserializar el usuario cuando se carga de la base de datos.
  /// Proporciona valores por defecto seguros si faltan campos.
  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        password: json['password'] as String? ?? '',
        joinedAt: DateTime.tryParse(json['joinedAt'] as String? ?? '') ??
            DateTime.now(),
        notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
        language:
            normalizeLanguagePreference(json['language'] as String? ?? 'es'),
        provider: json['provider'] as String?,
      );
}
