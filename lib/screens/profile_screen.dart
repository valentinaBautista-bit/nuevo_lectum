import 'package:flutter/material.dart';

import '../core/app_locale_controller.dart';
import '../l10n/app_strings.dart';
import '../models/app_user.dart';
import '../models/saved_doc.dart';
import '../services/auth_service.dart';

/// Pantalla de perfil del usuario con configuración de cuenta.
/// 
/// Permite al usuario:
/// - Ver datos personales (nombre, correo, fecha de unión)
/// - Cambiar contraseña
/// - Cambiar correo electrónico
/// - Seleccionar idioma preferido
/// - Gestionar preferencias de notificaciones
/// - Ver estadísticas (documentos guardados, progreso)
/// 
/// Todos los cambios se sincronizan con Firestore.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.user,
    required this.docs,
    required this.auth,
    required this.onUserUpdate,
    required this.onChangeEmail,
    required this.onChangePassword,
    required this.formatDate,
    super.key,
  });

  /// Usuario actual del que se mostrará el perfil
  final AppUser user;
  
  /// Lista de documentos guardados del usuario
  final List<SavedDoc> docs;
  
  /// Servicio de autenticación
  final AuthService auth;
  
  /// Callback cuando se actualiza el usuario
  final Function(AppUser) onUserUpdate;
  
  /// Callback para cambiar correo
  final VoidCallback onChangeEmail;
  
  /// Callback para cambiar contraseña
  final VoidCallback onChangePassword;
  
  /// Función para formatear fechas
  final String Function(DateTime) formatDate;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// Usuario actual en el estado
  late AppUser _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    const cream = Color(0xFFF5EFE3);
    const sage = Color(0xFF9AB39F);
    const softBrown = Color(0xFF6F5B4E);
    const warmText = Color(0xFF5D4C40);

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: Text(
          strings.myProfile,
          style: TextStyle(
            color: warmText,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        backgroundColor: cream,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: warmText),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F2E8), Color(0xFFF2EBDD), Color(0xFFF7F1E7)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _profileCard(
                  child: Row(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE8EFE4), Color(0xFFD4E2D0)],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.95),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFBAC9B5)
                                  .withValues(alpha: 0.3),
                              blurRadius: 14,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            _currentUser.name.trim().isEmpty
                                ? 'U'
                                : _currentUser.name.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              color: softBrown,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentUser.name,
                              style: const TextStyle(
                                color: warmText,
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _currentUser.email,
                              style: const TextStyle(
                                color: Color(0xFF8C7C70),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _profileCard(
                  child: Column(
                    children: [
                      _minimalRow(
                        icon: Icons.calendar_today_outlined,
                        title: strings.joined,
                        subtitle: widget.formatDate(_currentUser.joinedAt),
                      ),
                      const SizedBox(height: 10),
                      _minimalRow(
                        icon: Icons.auto_graph_outlined,
                        title: strings.overallProgress,
                        subtitle:
                            strings.savedDocumentsCount(widget.docs.length),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    strings.accountSettings,
                    style: TextStyle(
                      color: Color(0xFF7B685A),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _profileCard(
                  child: Column(
                    children: [
                      _actionTile(
                        icon: Icons.alternate_email_rounded,
                        title: strings.email,
                        subtitle: _currentUser.email,
                        onTap: widget.onChangeEmail,
                      ),
                      const SizedBox(height: 6),
                      _actionTile(
                        icon: Icons.lock_outline_rounded,
                        title: strings.changePassword,
                        subtitle: strings.passwordRulesHint,
                        onTap: widget.onChangePassword,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F4EC),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: _currentUser.notificationsEnabled,
                          activeThumbColor: sage,
                          title: Text(
                            strings.notifications,
                            style: const TextStyle(
                              color: warmText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            strings.remindersAndNews,
                            style: const TextStyle(color: Color(0xFF8A7A6E)),
                          ),
                          onChanged: (value) async {
                            await widget.auth.updateNotifications(
                              email: _currentUser.email,
                              enabled: value,
                            );
                            setState(() {
                              _currentUser = _currentUser.copyWith(
                                notificationsEnabled: value,
                              );
                            });
                            widget.onUserUpdate(_currentUser);
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue:
                            normalizeLanguagePreference(_currentUser.language),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF7B695C),
                        ),
                        dropdownColor: const Color(0xFFFFFCF7),
                        borderRadius: BorderRadius.circular(18),
                        style: const TextStyle(
                          color: warmText,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.language,
                          labelStyle: const TextStyle(color: Color(0xFF7F6E61)),
                          filled: true,
                          fillColor: const Color(0xFFF8F4EC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFE7DCCB),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFC8D7C4),
                              width: 1.4,
                            ),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'es',
                            child: Text(strings.spanish),
                          ),
                          DropdownMenuItem(
                            value: 'en',
                            child: Text(strings.english),
                          ),
                        ],
                        onChanged: (value) async {
                          if (value == null) {
                            return;
                          }
                          AppLocaleController.setLanguagePreference(value);
                          await widget.auth.updateLanguage(
                            email: _currentUser.email,
                            language: value,
                          );
                          setState(() {
                            _currentUser = _currentUser.copyWith(
                              language: value,
                            );
                          });
                          widget.onUserUpdate(_currentUser);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB7AA9B).withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _minimalRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFF6F1E8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF7B675A)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF6C594D),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF8D7C70),
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F3EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: const Color(0xFF7A665A)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF665447),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF8B7A6D),
                        fontSize: 12.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFA18F80)),
            ],
          ),
        ),
      ),
    );
  }
}
