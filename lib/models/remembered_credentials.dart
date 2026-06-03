/// Almacena credenciales recordadas del usuario para auto-rellenar formularios.
/// 
/// Cuando el usuario marca "Recuérdame", sus credenciales se guardan localmente
/// en SharedPreferences para facilitar futuros inicios de sesión.
/// 
/// NOTA IMPORTANTE: Las credenciales se guardan sin cifrado en almacenamiento local.
/// Solo se utiliza para conveniencia, no para seguridad crítica.
/// 
/// Propiedades:
/// - [email]: Correo electrónico del usuario recordado
/// - [password]: Contraseña del usuario recordado
class RememberedCredentials {
  const RememberedCredentials({required this.email, required this.password});

  final String email;
  final String password;
}
