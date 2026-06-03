import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../core/lectum_theme.dart';
import '../l10n/app_strings.dart';
import '../models/app_user.dart';
import '../services/app_services.dart';
import '../widgets/lectum_brand.dart';
import '../widgets/lectum_gradient_background.dart';
import '../widgets/social_chip.dart';
import 'home_screen.dart';

/// Pantalla de autenticación: login, registro y login social.
/// 
/// Esta pantalla permite a los usuarios:
/// - Iniciar sesión con correo y contraseña
/// - Crear una nueva cuenta
/// - Iniciar sesión con Google
/// - Cambiar entre modo login y registro fácilmente
/// 
/// Características:
/// - Validación en tiempo real de correos y contraseñas
/// - Sugerencias de nombres de usuario si ya existen
/// - Mostrar/ocultar contraseña
/// - Opción "Recuérdame" para facilitar próximos inicios
/// - Mensajes de error descriptivos
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.cameraController});

  final CameraController? cameraController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

/// Estado de la pantalla de autenticación: maneja formularios, validaciones y errores.
/// 
/// Responsabilidades:
/// - Gestionar los controladores de texto (nombre, correo, contraseña)
/// - Validar entrada en tiempo real
/// - Mostrar/ocultar mensajes de error
/// - Manejar el envío de formulario (login/registro)
/// - Orquestar logins sociales
class _AuthScreenState extends State<AuthScreen> {
  /// Controlador para el campo de nombre de usuario
  final _nameCtrl = TextEditingController();
  
  /// Controlador para el campo de correo electrónico
  final _emailCtrl = TextEditingController();
  
  /// Controlador para el campo de contraseña
  final _passCtrl = TextEditingController();
  
  /// Lista de usuarios conocidos en el dispositivo (para evitar duplicados)
  List<AppUser> _knownUsers = <AppUser>[];
  
  /// Sugerencias de nombres alternativos si el que escribió ya existe
  List<String> _usernameSuggestions = <String>[];
  
  /// Mensaje de error de nombre de usuario actual
  String? _usernameError;
  
  /// Mensaje de error de correo actual
  String? _emailError;
  
  /// Mensaje de error de contraseña actual
  String? _passwordError;
  
  /// True si está en modo login, False si está en modo registro
  bool loginMode = true;
  
  /// True si está cargando (enviando credenciales a Firebase)
  bool loading = false;
  
  /// True si el usuario marcó "Recuérdame en este dispositivo"
  bool rememberSession = false;
  
  /// True si el campo de contraseña está oculto
  bool obscurePassword = true;
  
  /// True si está cargando las credenciales recordadas al iniciar
  bool loadingDefaults = true;

  @override
  void initState() {
    super.initState();
    // Escuchar cambios para limpiar errores y actualizar sugerencias.
    _nameCtrl.addListener(_onNameChanged);
    _emailCtrl.addListener(_onEmailChanged);
    _passCtrl.addListener(_onPasswordChanged);
    _loadDefaults();
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onNameChanged);
    _emailCtrl.removeListener(_onEmailChanged);
    _passCtrl.removeListener(_onPasswordChanged);
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    if (_usernameError != null) {
      setState(() {
        _usernameError = null;
      });
    }
    _syncUsernameSuggestions();
  }

  void _onEmailChanged() {
    if (_emailError != null) {
      setState(() {
        _emailError = null;
      });
    }
  }

  void _onPasswordChanged() {
    setState(() {
      _passwordError = null;
    });
    _syncPasswordSuggestions();
  }

  Future<void> _loadDefaults() async {
    // Cargar credenciales recordadas y usuarios guardados antes de mostrar el formulario.
    final remembered = await auth.rememberedCredentials();
    final users = await auth.users();
    if (!mounted) {
      return;
    }
    setState(() {
      _knownUsers = users;
      loadingDefaults = false;
      if (remembered != null) {
        _emailCtrl.text = remembered.email;
        _passCtrl.text = remembered.password;
        rememberSession = true;
      }
    });
    _syncUsernameSuggestions();
    _syncPasswordSuggestions();
  }

  void _syncUsernameSuggestions() {
    final strings = AppStrings.of(context);
    if (loginMode) {
      if (_usernameSuggestions.isNotEmpty) {
        setState(() {
          _usernameSuggestions = <String>[];
        });
      }
      return;
    }

    final username = _nameCtrl.text.trim();
    final normalized = username.toLowerCase();
    final duplicate = normalized.isNotEmpty &&
        _knownUsers.any((user) => user.name.trim().toLowerCase() == normalized);

    if (!duplicate) {
      if (_usernameSuggestions.isNotEmpty || _usernameError != null) {
        setState(() {
          _usernameSuggestions = <String>[];
          _usernameError = null;
        });
      }
      return;
    }

    // Si el usuario ya existe, ofrecer alternativas cortas y fáciles de elegir.
    final suggestions = auth.suggestedUsernames(
      username,
      _knownUsers.map((user) => user.name).toSet(),
    );
    setState(() {
      _usernameError = strings.usernameTaken;
      _usernameSuggestions = suggestions;
    });
  }

  void _syncPasswordSuggestions() {
    final strings = AppStrings.of(context);
    if (loadingDefaults) {
      return;
    }

    if (loginMode) {
      if (_passwordError != null) {
        setState(() {
          _passwordError = null;
        });
      }
      return;
    }

    final password = _passCtrl.text;
    final duplicatePassword = _knownUsers.any(
      (user) => user.password == password,
    );
    final formatError = auth.passwordFormatError(password);
    // Mostrar solo el primer problema útil para no saturar al usuario.
    final nextError = password.isEmpty
        ? null
        : (duplicatePassword ? strings.passwordTaken : formatError);

    if (_passwordError == nextError) {
      return;
    }

    setState(() {
      _passwordError = nextError;
    });
  }

  void _switchMode(bool nextMode) {
    if (loginMode == nextMode) {
      return;
    }
    setState(() {
      // Al cambiar entre login y registro se limpia el formulario completo.
      loginMode = nextMode;
      _nameCtrl.clear();
      _emailCtrl.clear();
      _passCtrl.clear();
      obscurePassword = true;
      rememberSession = false;
      _usernameError = null;
      _emailError = null;
      _passwordError = null;
      _usernameSuggestions = <String>[];
    });
  }

  bool _meetsMinLength(String password) => password.length >= 8;

  bool _hasUppercase(String password) => password.contains(RegExp(r'[A-Z]'));

  bool _hasLowercase(String password) => password.contains(RegExp(r'[a-z]'));

  bool _hasSymbol(String password) =>
      password.contains(RegExp(r'[^A-Za-z0-9]'));

  Widget _passwordRequirementsPanel() {
    final strings = AppStrings.of(context);
    final password = _passCtrl.text;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F7F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFB7D8C3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.passwordRequirementsTitle,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: LectumColors.text,
            ),
          ),
          const SizedBox(height: 8),
          _passwordRuleRow(strings.passwordMin8, _meetsMinLength(password)),
          const SizedBox(height: 6),
          _passwordRuleRow(strings.passwordUppercase, _hasUppercase(password)),
          const SizedBox(height: 6),
          _passwordRuleRow(strings.passwordLowercase, _hasLowercase(password)),
          const SizedBox(height: 6),
          _passwordRuleRow(strings.passwordSymbol, _hasSymbol(password)),
        ],
      ),
    );
  }

  Widget _passwordRuleRow(String text, bool done) {
    return Row(
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 18,
          color: done ? const Color(0xFF2E9E62) : LectumColors.muted,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: done ? const Color(0xFF2E9E62) : LectumColors.text,
            fontWeight: done ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(context);
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    setState(() {
      _usernameError = null;
      _emailError = null;
      _passwordError = null;
    });

    final emailErr = auth.emailFormatError(email);
    if (emailErr != null) {
      setState(() {
        _emailError = emailErr;
      });
      return;
    }

    if (!loginMode && name.isEmpty) {
      setState(() {
        _usernameError = strings.usernameRequired;
      });
      return;
    }

    if (password.isEmpty) {
      if (loginMode) {
        setState(() {
          _passwordError = strings.passwordRequired;
        });
      } else {
        _snack(strings.passwordRequired);
      }
      return;
    }

    setState(() {
      loading = true;
    });

    // Separar el flujo de inicio de sesión y el de registro.
    String? err;
    if (loginMode) {
      err = await auth.login(
        email: email,
        password: password,
        rememberSession: rememberSession,
      );
    } else {
      err = await auth.register(
        name: name,
        email: email,
        password: password,
        rememberSession: rememberSession,
      );
    }

    setState(() {
      loading = false;
    });

    if (err != null) {
      final lower = err.toLowerCase();
      setState(() {
        if (lower.contains('correo') ||
            lower.contains('dominio') ||
            lower.contains('no tienes cuenta') ||
            lower.contains('registrarte primero')) {
          _emailError = err;
        } else if (lower.contains('nombre') || lower.contains('usuario')) {
          _usernameError = err;
        } else if (lower.contains('contraseña') || lower.contains('password')) {
          if (loginMode) {
            _passwordError = err;
          }
        } else {
          if (loginMode) {
            _passwordError = err;
          }
        }
      });
      if (!loginMode) {
        _snack(err);
      }
      return;
    }

    if (!loginMode) {
      setState(() {
        loginMode = true;
        _passCtrl.clear();
      });
      _snack(strings.accountCreatedSuccess);
      return;
    }

    final user = await auth.findUserByEmail(email);
    if (!mounted || user == null) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
          builder: (_) => HomeScreen(
              user: user, cameraController: widget.cameraController)),
    );
  }

  Future<void> _socialAction(String provider) async {
    final strings = AppStrings.of(context);
    if (provider == 'Google') {
      setState(() {
        loading = true;
      });

      final err = await auth.signInWithGoogle(
        rememberSession: rememberSession,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        loading = false;
      });

      if (err != null) {
        _snack(err);
        return;
      }

      final user = await auth.currentUser();
      if (!mounted || user == null) {
        _snack(strings.googleAccountError);
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
            builder: (_) => HomeScreen(
                user: user, cameraController: widget.cameraController)),
      );
      return;
    }

    // Para otros proveedores, pedimos los datos mínimos en un diálogo.
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();

    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
            '$provider ${loginMode ? strings.signIn.toLowerCase() : strings.register.toLowerCase()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!loginMode)
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: strings.name),
              ),
            TextField(
              controller: emailCtrl,
              decoration: InputDecoration(labelText: strings.linkedEmail),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.continueLabel),
          ),
        ],
      ),
    );

    if (shouldContinue != true) {
      return;
    }

    final email = emailCtrl.text.trim();
    final name = nameCtrl.text.trim().isEmpty
        ? 'Usuario $provider'
        : nameCtrl.text.trim();
    final emailErr = auth.emailFormatError(email);
    if (emailErr != null) {
      _snack(
        strings.isEnglish
            ? 'Enter a valid email for $provider.'
            : 'Escribe un correo válido para $provider.',
      );
      return;
    }

    setState(() {
      loading = true;
    });

    final String? err = loginMode
        ? await auth.socialLogin(
            provider: provider,
            email: email,
            rememberSession: rememberSession,
          )
        : await auth.socialRegister(
            provider: provider,
            email: email,
            displayName: name,
            rememberSession: rememberSession,
          );

    setState(() {
      loading = false;
    });

    if (err != null) {
      _snack(err);
      return;
    }

    if (!loginMode) {
      setState(() {
        loginMode = true;
        _passCtrl.clear();
      });
      _snack(strings.accountCreatedSuccess);
      return;
    }

    final user = await auth.findUserByEmail(email);
    if (!mounted || user == null) {
      return;
    }

    _snack('$provider ${strings.linkedCorrectly}');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
          builder: (_) => HomeScreen(
              user: user, cameraController: widget.cameraController)),
    );
  }

  Future<void> _forgotPassword() async {
    final strings = AppStrings.of(context);
    // Mostrar solo campo email: el cambio real se hace vía email de recuperación.
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());

    final resultEmail = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.forgotPassword),
        content: TextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: strings.emailLabel,
            hintText: 'tu@email.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, emailCtrl.text.trim()),
            child: Text(strings.update),
          ),
        ],
      ),
    );

    if (resultEmail == null || resultEmail.isEmpty) return;

    final email = resultEmail.trim();
    final emailErr = auth.emailFormatError(email);
    if (emailErr != null) {
      _snack(emailErr);
      return;
    }

    final message = await auth.sendPasswordResetEmailWithRules(email: email);
    if (!mounted) return;
    setState(() {
      _emailCtrl.text = email;
      _emailError = null;
    });
    _snack(message);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LectumGradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    const LectumBrand(logoSize: 88, textSize: 58),
                    const SizedBox(height: 8),
                    Text(
                      strings.systemDescription,
                      style: const TextStyle(
                          fontSize: 16, color: LectumColors.muted),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.78),
                            LectumColors.blue.withValues(alpha: 0.2),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LectumColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.tips_and_updates_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              strings.adaptAtYourPace,
                              style: TextStyle(
                                color: LectumColors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: lectumPanelGradient,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: LectumColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: LectumColors.mint.withValues(alpha: 0.16),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loginMode ? strings.signIn : strings.register,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w600,
                              color: LectumColors.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            loginMode
                                ? strings.signInDescription
                                : strings.registerDescription,
                            style: const TextStyle(
                              fontSize: 16,
                              color: LectumColors.muted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (!loginMode) ...[
                            Text(
                              strings.userLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: LectumColors.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _field(
                              _nameCtrl,
                              strings.yourUser,
                              errorText: _usernameError,
                              keyboardType: TextInputType.name,
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: _usernameSuggestions.isEmpty
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF6F7FB),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFD5DCF0),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              strings.usernameNotAvailableTry,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: LectumColors.text,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: _usernameSuggestions
                                                  .map(
                                                    (suggestion) => ActionChip(
                                                      label: Text(suggestion),
                                                      onPressed: () {
                                                        setState(() {
                                                          _nameCtrl.text =
                                                              suggestion;
                                                          _nameCtrl.selection =
                                                              TextSelection
                                                                  .fromPosition(
                                                            TextPosition(
                                                              offset: suggestion
                                                                  .length,
                                                            ),
                                                          );
                                                          _usernameError = null;
                                                          _usernameSuggestions =
                                                              <String>[];
                                                        });
                                                      },
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Text(
                            strings.emailLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: LectumColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _field(
                            _emailCtrl,
                            'tu@email.com',
                            errorText: _emailError,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            strings.passwordLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: LectumColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _field(
                            _passCtrl,
                            '********',
                            obscure: obscurePassword,
                            errorText: loginMode ? _passwordError : null,
                            keyboardType: TextInputType.visiblePassword,
                            suffixIcon: IconButton(
                              tooltip: obscurePassword
                                  ? strings.showPassword
                                  : strings.hidePassword,
                              onPressed: () {
                                setState(() {
                                  obscurePassword = !obscurePassword;
                                });
                              },
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          if (loginMode)
                            Center(
                              child: TextButton(
                                onPressed: _forgotPassword,
                                child: Text(strings.forgotPassword),
                              ),
                            ),
                          if (!loginMode) ...[
                            const SizedBox(height: 10),
                            _passwordRequirementsPanel(),
                          ],
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: () {
                              setState(() {
                                rememberSession = !rememberSession;
                              });
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: rememberSession,
                                    activeColor: LectumColors.mint,
                                    onChanged: (value) {
                                      setState(() {
                                        rememberSession = value ?? false;
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: Text(
                                      strings.rememberDevice,
                                      style: const TextStyle(
                                        color: LectumColors.text,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: LectumColors.mint,
                                foregroundColor: const Color(0xFF21483D),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                              ),
                              onPressed: loading ? null : _submit,
                              icon: loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.login),
                              label: Text(
                                loginMode
                                    ? strings.signInButton
                                    : strings.createAccount,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              strings.socialContinue,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: LectumColors.muted),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SocialChip(
                                color: const Color(0xFFDB4437),
                                icon: FontAwesomeIcons.google,
                                onTap: () => _socialAction('Google'),
                              ),
                              const SizedBox(width: 8),
                              SocialChip(
                                color: const Color(0xFF0078D4),
                                icon: FontAwesomeIcons.microsoft,
                                onTap: () => _socialAction('Outlook'),
                              ),
                              const SizedBox(width: 8),
                              SocialChip(
                                color: const Color(0xFF1877F2),
                                icon: FontAwesomeIcons.facebookF,
                                onTap: () => _socialAction('Facebook'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: TextButton(
                              onPressed: () => _switchMode(!loginMode),
                              child: Text(
                                loginMode
                                    ? strings.noAccountRegister
                                    : strings.haveAccountLogin,
                                style: const TextStyle(
                                  color: Color(0xFF5AA888),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _field(
    TextEditingController ctrl,
    String hint, {
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: keyboardType,
      autocorrect: false,
      enableSuggestions: !obscure,
      decoration: InputDecoration(
        hintText: hint,
        errorText: errorText,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        fillColor: Colors.white,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: LectumColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: LectumColors.border),
        ),
      ),
    );
  }
}
