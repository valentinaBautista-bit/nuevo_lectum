import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../core/app_locale_controller.dart';
import '../core/app_storage.dart';
import '../models/app_user.dart';
import '../models/remembered_credentials.dart';

class AuthService {
  const AuthService();

  static final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

  // ── Validaciones ──────────────────────────────────────────────────────────

  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static const Map<String, String> _commonEmailDomainTypos = {
    'gmal.com': 'gmail.com',
    'gmai.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmaill.com': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gmail.con': 'gmail.com',
    'outllok.com': 'outlook.com',
    'outlok.com': 'outlook.com',
    'outlook.co': 'outlook.com',
    'outlook.con': 'outlook.com',
    'otlook.com': 'outlook.com',
    'hotnail.com': 'hotmail.com',
    'hotmai.com': 'hotmail.com',
    'hotmial.com': 'hotmail.com',
    'hotmail.co': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.co': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'iclod.com': 'icloud.com',
    'icloud.co': 'icloud.com',
    'icloud.con': 'icloud.com',
    'live.co': 'live.com',
    'live.con': 'live.com',
  };

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String? _mistypedKnownDomainSuggestion(String domain) {
    return _commonEmailDomainTypos[domain];
  }

  String? _validateEmail(String email) {
    final cleanEmail = _normalizeEmail(email);
    if (cleanEmail.isEmpty) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'Enter an email address.'
          : 'Escribe un correo electrónico.';
    }
    if (RegExp(r'[ñÑáéíóúÁÉÍÓÚ]').hasMatch(cleanEmail)) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'The email cannot include accents or ñ.'
          : 'El correo no puede incluir ñ ni tildes.';
    }
    if (!_emailPattern.hasMatch(cleanEmail)) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'Enter a valid email, for example user@domain.com.'
          : 'Escribe un correo válido, por ejemplo usuario@dominio.com.';
    }
    // Validación básica: el dominio debe tener al menos un punto y extensión válida
    final parts = cleanEmail.split('@');
    final domain = parts.last;
    if (!domain.contains('.') ||
        domain.endsWith('.') ||
        domain.startsWith('.')) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'The email domain does not look valid.'
          : 'El dominio del correo no parece válido.';
    }
    final suggestedDomain = _mistypedKnownDomainSuggestion(domain);
    if (suggestedDomain != null) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'It looks like the domain is misspelled. Did you mean @$suggestedDomain?'
          : 'Parece que el dominio está mal escrito. ¿Quisiste decir @$suggestedDomain?';
    }
    return null;
  }

  String? _validatePasswordStrength(
    String password, {
    String? currentPassword,
  }) {
    if (password.length < 8) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'The password must be at least 8 characters long.'
          : 'La contraseña debe tener al menos 8 caracteres.';
    }
    if (currentPassword != null && currentPassword == password) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'The new password cannot be the same as the current one.'
          : 'La nueva contraseña no puede ser igual a la actual.';
    }
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasLower = password.contains(RegExp(r'[a-z]'));
    final hasSymbol = password.contains(RegExp(r'[^A-Za-z0-9]'));
    if (!hasUpper || !hasLower || !hasSymbol) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'Use uppercase, lowercase and a symbol.'
          : 'Usa mayúscula, minúscula y símbolo.';
    }
    return null;
  }

  String? passwordFormatError(String password, {String? currentPassword}) =>
      _validatePasswordStrength(password, currentPassword: currentPassword);

  String? emailFormatError(String email) => _validateEmail(email);

  // ── Firebase helpers ──────────────────────────────────────────────────────

  fb.FirebaseAuth get _auth => fb.FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Crea o actualiza el documento del usuario en Firestore
  Future<void> _syncUserToFirestore(fb.User fbUser, {String? name}) async {
    final ref = _db.collection('usuarios').doc(fbUser.uid);
    final snap = await ref.get();

    if (!snap.exists) {
      await ref.set({
        'nombre': name ?? fbUser.displayName ?? 'Usuario',
        'correo': fbUser.email ?? '',
        'foto_url': fbUser.photoURL ?? '',
        'proveedor': fbUser.providerData.isNotEmpty
            ? fbUser.providerData.first.providerId
            : 'password',
        'fecha_registro': FieldValue.serverTimestamp(),
        'ultimo_acceso': FieldValue.serverTimestamp(),
        'idioma': 'es',
        'notificaciones': true,
      });
    } else {
      await ref.update({'ultimo_acceso': FieldValue.serverTimestamp()});
    }
  }

  /// Convierte un usuario de Firebase en AppUser local
  Future<AppUser?> _fbUserToAppUser(fb.User? fbUser) async {
    if (fbUser == null) return null;
    try {
      final snap = await _db.collection('usuarios').doc(fbUser.uid).get();
      final data = snap.data();
      return AppUser(
        name: data?['nombre'] as String? ?? fbUser.displayName ?? 'Usuario',
        email: fbUser.email ?? '',
        password: '',
        joinedAt:
            (data?['fecha_registro'] as Timestamp?)?.toDate() ?? DateTime.now(),
        notificationsEnabled: data?['notificaciones'] as bool? ?? true,
        language:
            normalizeLanguagePreference(data?['idioma'] as String? ?? 'es'),
        provider: data?['proveedor'] as String?,
      );
    } catch (_) {
      return AppUser(
        name: fbUser.displayName ?? 'Usuario',
        email: fbUser.email ?? '',
        password: '',
        joinedAt: DateTime.now(),
        notificationsEnabled: true,
        language: 'es',
        provider: null,
      );
    }
  }

  // ── Sesión ────────────────────────────────────────────────────────────────

  Future<AppUser?> currentUser() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    return _fbUserToAppUser(fbUser);
  }

  Future<AppUser?> findUserByEmail(String email) async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    if (fbUser.email?.toLowerCase() == email.toLowerCase()) {
      return _fbUserToAppUser(fbUser);
    }
    return null;
  }

  Future<RememberedCredentials?> rememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(AppStorage.rememberedEmailKey)?.trim();
    final password = prefs.getString(AppStorage.rememberedPasswordKey);
    if (email == null ||
        email.isEmpty ||
        password == null ||
        password.isEmpty) {
      return null;
    }
    return RememberedCredentials(email: email, password: password);
  }

  // ── Registro con email/contraseña ─────────────────────────────────────────

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    String? provider,
    bool rememberSession = false,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = _normalizeEmail(email);

    if (cleanName.isEmpty) return 'Escribe un usuario válido.';
    final emailErr = _validateEmail(cleanEmail);
    if (emailErr != null) return emailErr;
    final passErr = _validatePasswordStrength(password);
    if (passErr != null) return passErr;

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await cred.user?.updateDisplayName(cleanName);
      await _syncUserToFirestore(cred.user!, name: cleanName);

      if (rememberSession) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppStorage.rememberedEmailKey, cleanEmail);
        await prefs.setString(AppStorage.rememberedPasswordKey, password);
      }
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    } catch (e) {
      return 'Error inesperado. Intenta de nuevo.';
    }
  }

  // ── Login con email/contraseña ────────────────────────────────────────────

  Future<String?> login({
    required String email,
    required String password,
    bool rememberSession = false,
  }) async {
    final cleanEmail = _normalizeEmail(email);
    final emailErr = _validateEmail(cleanEmail);
    if (emailErr != null) return emailErr;

    try {
      await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await _syncUserToFirestore(_auth.currentUser!);

      if (rememberSession) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppStorage.rememberedEmailKey, cleanEmail);
        await prefs.setString(AppStorage.rememberedPasswordKey, password);
      }
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    } catch (e) {
      return 'Error inesperado. Intenta de nuevo.';
    }
  }

// ── Login con Google (REAL) ───────────────────────────────────────────────

  Future<String?> signInWithGoogle({bool rememberSession = false}) async {
    try {
      fb.UserCredential result;

      if (kIsWeb) {
        // Flujo web: fuerza el selector de cuentas.
        final provider = fb.GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        result = await _auth.signInWithPopup(provider);
      } else {
        // Flujo móvil/desktop: intenta reutilizar la sesión Google existente
        final googleUser = await _googleSignIn.signInSilently() ??
            await _googleSignIn.signIn();
        if (googleUser == null) return null; // usuario canceló

        final googleAuth = await googleUser.authentication;
        final credential = fb.GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        result = await _auth.signInWithCredential(credential);
      }

      await _syncUserToFirestore(result.user!);
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    } catch (e) {
      return 'Error al conectar con Google. Intenta de nuevo.';
    }
  }

  // ── Social (mantiene compatibilidad con auth_screen.dart) ─────────────────

  Future<String?> socialRegister({
    required String provider,
    required String email,
    required String displayName,
    bool rememberSession = false,
  }) {
    if (provider == 'Google') {
      return signInWithGoogle(rememberSession: rememberSession);
    }
    return register(
      name: displayName,
      email: email,
      password:
          'Social@$provider${email.replaceAll(RegExp(r'[^A-Za-z0-9]'), '')}2026!',
      provider: provider,
      rememberSession: rememberSession,
    );
  }

  Future<String?> socialLogin({
    required String provider,
    required String email,
    bool rememberSession = false,
  }) {
    if (provider == 'Google') {
      return signInWithGoogle(rememberSession: rememberSession);
    }
    return login(
      email: email,
      password:
          'Social@$provider${email.replaceAll(RegExp(r'[^A-Za-z0-9]'), '')}2026!',
      rememberSession: rememberSession,
    );
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppStorage.sessionEmailKey);
    await prefs.remove(AppStorage.rememberedEmailKey);
    await prefs.remove(AppStorage.rememberedPasswordKey);
  }

  // ── Actualizar perfil ─────────────────────────────────────────────────────

  Future<String?> updateEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    final cleanNew = _normalizeEmail(newEmail);
    final emailErr = _validateEmail(cleanNew);
    if (emailErr != null) return emailErr;

    try {
      await _auth.currentUser?.verifyBeforeUpdateEmail(cleanNew);
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await _db.collection('usuarios').doc(uid).update({'correo': cleanNew});
      }
      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    }
  }

  Future<String?> updatePassword({
    required String email,
    required String newPassword,
  }) async {
    final cleanEmail = _normalizeEmail(email);
    final emailErr = _validateEmail(cleanEmail);
    if (emailErr != null) return emailErr;

    final passErr = _validatePasswordStrength(newPassword);
    if (passErr != null) return passErr;

    try {
      var activeUser = _auth.currentUser;

      // Si no hay sesión para ese correo, se intenta recuperar con credenciales
      // recordadas para aplicar el cambio de inmediato desde el flujo "olvidé".
      if (activeUser == null ||
          activeUser.email?.toLowerCase() != cleanEmail.toLowerCase()) {
        final remembered = await rememberedCredentials();
        final hasMatchingRemembered = remembered != null &&
            _normalizeEmail(remembered.email) == cleanEmail &&
            remembered.password.isNotEmpty;

        if (hasMatchingRemembered) {
          try {
            await _auth.signInWithEmailAndPassword(
              email: cleanEmail,
              password: remembered.password,
            );
            activeUser = _auth.currentUser;
          } on fb.FirebaseAuthException {
            // Si no se puede reautenticar aquí, se continúa con el fallback
            // de correo de recuperación.
          }
        }
      }

      if (activeUser == null ||
          activeUser.email?.toLowerCase() != cleanEmail.toLowerCase()) {
        await _auth.sendPasswordResetEmail(email: cleanEmail);
        return AppLocaleController.locale.value.languageCode == 'en'
            ? 'For security, we sent a reset link to your email. Open it to confirm your new password.'
            : 'Por seguridad, enviamos un enlace de recuperación a tu correo. Ábrelo para confirmar tu nueva contraseña.';
      }

      await activeUser.updatePassword(newPassword);

      final prefs = await SharedPreferences.getInstance();
      final rememberedEmail =
          prefs.getString(AppStorage.rememberedEmailKey)?.trim();
      if (rememberedEmail != null && _normalizeEmail(rememberedEmail) == cleanEmail) {
        await prefs.setString(AppStorage.rememberedPasswordKey, newPassword);
      }

      return null;
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    }
  }

  /// Envía un correo de recuperación de contraseña y devuelve un texto
  /// explicando que se envió el correo y las reglas esperadas para la nueva
  /// contraseña (mostrado en la UI). No puede modificar el contenido del
  /// email que envía Firebase desde el cliente; para personalizarlo usa
  /// plantillas en Firebase Console o una función backend.
  Future<String> sendPasswordResetEmailWithRules({required String email}) async {
    final cleanEmail = _normalizeEmail(email);
    final emailErr = _validateEmail(cleanEmail);
    if (emailErr != null) return emailErr;

    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);

      final localeEn = AppLocaleController.locale.value.languageCode == 'en';
      final rules = localeEn
          ? 'Password rules: at least 8 chars, uppercase, lowercase and a symbol.'
          : 'Reglas: al menos 8 caracteres, mayúscula, minúscula y un símbolo.';

      return localeEn
          ? 'We sent a password reset link to your email. $rules'
          : 'Hemos enviado un enlace de recuperación a tu correo. $rules';
    } on fb.FirebaseAuthException catch (e) {
      return _translateError(e.code);
    } catch (_) {
      return AppLocaleController.locale.value.languageCode == 'en'
          ? 'Unexpected error. Try again.'
          : 'Error inesperado. Intenta de nuevo.';
    }
  }

  Future<void> updateNotifications({
    required String email,
    required bool enabled,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db
        .collection('usuarios')
        .doc(uid)
        .update({'notificaciones': enabled});
  }

  Future<void> updateLanguage({
    required String email,
    required String language,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('usuarios').doc(uid).update({
      'idioma': normalizeLanguagePreference(language),
    });
  }

  // ── Sugerencias (compatibilidad con auth_screen.dart) ─────────────────────

  Future<List<AppUser>> users() async => [];

  List<String> suggestedPasswords(String inputSeed) {
    final seed =
        inputSeed.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final cleanSeed = seed.isEmpty ? 'lectum' : seed;
    return [
      '$cleanSeed#Read2026',
      '$cleanSeed*Flow88',
      '${cleanSeed.substring(0, cleanSeed.length > 4 ? 4 : cleanSeed.length)}@Focus451',
    ];
  }

  Future<List<String>> availablePasswordSuggestions(
    String inputSeed, {
    String? exceptEmail,
  }) async =>
      suggestedPasswords(inputSeed);

  List<String> suggestedUsernames(
    String desired,
    Set<String> takenUsernames,
  ) {
    final base = desired.trim().toLowerCase().replaceAll(' ', '');
    final normalizedBase = base.isEmpty ? 'usuario' : base;
    return [
      '${normalizedBase}1',
      '${normalizedBase}_lectum',
      '${normalizedBase}2026',
    ];
  }

  // ── Traducción de errores Firebase ────────────────────────────────────────

  String _translateError(String code) {
    return switch (code) {
      'email-already-in-use' =>
        'Ese correo ya está registrado. Usa otro o inicia sesión.',
      'invalid-email' => 'El correo electrónico no es válido.',
      'user-not-found' => 'No tienes cuenta. Debes registrarte primero.',
      'wrong-password' => 'Contraseña incorrecta.',
      'invalid-credential' => 'Contraseña incorrecta.',
      'operation-not-allowed' =>
        'Este método de acceso no está habilitado en Firebase.',
      'admin-restricted-operation' =>
        'Operación bloqueada por configuración del proyecto Firebase.',
      'app-not-authorized' =>
        'La app no está autorizada en Firebase para autenticar usuarios.',
      'unauthorized-domain' =>
        'Este dominio no está autorizado en Firebase Auth. Agrega localhost en Authorized domains.',
      'popup-blocked' =>
        'El navegador bloqueó la ventana de Google. Permite popups e intenta de nuevo.',
      'popup-closed-by-user' =>
        'Cerraste la ventana de Google antes de completar el acceso.',
      'weak-password' =>
        'La contraseña es muy débil. Usa al menos 8 caracteres.',
      'network-request-failed' => 'Sin conexión a internet. Verifica tu red.',
      'account-exists-with-different-credential' =>
        'Ya existe una cuenta con ese correo usando otro método.',
      'user-disabled' => 'Esta cuenta ha sido deshabilitada.',
      'too-many-requests' =>
        'Demasiados intentos. Espera un momento e intenta de nuevo.',
      _ => 'Error de autenticación ($code). Intenta de nuevo.',
    };
  }
}
