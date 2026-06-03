import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';
import '../l10n/app_strings.dart';
import '../models/app_user.dart';
import '../models/saved_doc.dart';
import '../services/app_services.dart';
import '../services/document_text_extractor_service.dart';
import '../widgets/lectum_brand.dart';
import '../widgets/lectum_gradient_background.dart';
import 'auth_screen.dart';
import 'editor_screen.dart';
import 'lens_screen.dart';
import 'profile_screen.dart';
import 'saved_folders_screen.dart';

/// Pantalla principal después de autenticarse.
/// 
/// HomeScreen es el hub central de la aplicación. Desde aquí el usuario puede:
/// - Capturar texto con la cámara (modo lente)
/// - Subir archivos (PDF, Word, TXT)
/// - Escribir texto directamente
/// - Ver documentos guardados
/// - Acceder a su perfil y configuración
/// - Cerrar sesión
/// 
/// La pantalla tiene tabs para navegar entre diferentes funcionalidades.
class HomeScreen extends StatefulWidget {
  const HomeScreen(
      {required this.user, required this.cameraController, super.key});

  /// Usuario actual autenticado
  final AppUser user;
  
  /// Controlador de la cámara para capturar fotos
  final CameraController? cameraController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Estado de HomeScreen: gestiona documentos, archivos, cámara y navegación.
class _HomeScreenState extends State<HomeScreen> {
  /// Servicio estático para extraer texto de documentos
  static const _documentTextExtractor = DocumentTextExtractorService();

  /// Usuario actual en la sesión
  late AppUser _currentUser;
  
  /// Lista de documentos guardados del usuario
  List<SavedDoc> docsList = <SavedDoc>[];
  
  /// Nombre del archivo seleccionado más recientemente
  String? _selectedFileName;
  
  /// Control para mostrar/ocultar el panel "¿Cómo funciona?"
  bool _showHowWorks = false;
  
  /// Link para el menú de usuario (overlay)
  final LayerLink _userMenuLink = LayerLink();
  
  /// Overlay entry del menú de usuario (si está abierto)
  OverlayEntry? _userMenuOverlay;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    // Cargar los documentos guardados del usuario al abrir la pantalla.
    _reloadDocs();
  }

  @override
  void dispose() {
    _closeUserMenu();
    super.dispose();
  }

  /// Recarga la lista de documentos guardados desde Firestore.
  Future<void> _reloadDocs() async {
    // Leer desde almacenamiento local los documentos asociados al correo actual.
    final loaded = await docs.loadDocs(_currentUser.email);
    if (!mounted) {
      return;
    }
    setState(() {
      docsList = loaded;
    });
  }

  /// Cierra sesión y vuelve a la pantalla de autenticación.
  Future<void> _logout() async {
    // Cerrar sesión y volver a la pantalla de autenticación.
    await auth.logout();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
          builder: (_) =>
              AuthScreen(cameraController: widget.cameraController)),
      (route) => false,
    );
  }

  void _showSupportHelp() {
    final strings = AppStrings.of(context);
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(8),
              child: const Icon(Icons.headset_mic, color: Colors.black87),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(strings.supportHelp)),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(strings.supportHelpBody),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      elevation: 0,
                      side: BorderSide(color: Colors.grey.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _launchEmail();
                    },
                    icon: const Icon(Icons.email_outlined),
                    label: Text('lectumsoporte@gmail.com'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade50,
                      foregroundColor: Colors.green.shade900,
                      elevation: 0,
                      side: BorderSide(color: Colors.green.shade100),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _launchWhatsApp();
                    },
                    icon: const FaIcon(FontAwesomeIcons.whatsapp),
                    label: Text(strings.supportPhone),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(strings.isEnglish ? 'We are here to help you.' : 'Estamos aquí para ayudarte.'),
            ),
          ],
        ),
        // no bottom actions: close with the X icon in the title
      ),
    );
  }

  Future<void> _launchEmail() async {
    final email = 'lectumsoporte@gmail.com';
    final subject = Uri.encodeComponent('Soporte Lectum');

    // Try to open Gmail app first (Android). Fallback to mailto: if unavailable.
    final gmailUri = Uri.parse('googlegmail://co?to=$email&subject=$subject');
    final mailtoUri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'Soporte Lectum'},
    );

    try {
      if (await canLaunchUrl(gmailUri)) {
        await launchUrl(gmailUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      if (!await launchUrl(mailtoUri)) {
        _snack('No se pudo abrir la aplicación de correo.');
      }
    } catch (_) {
      _snack('No se pudo abrir la aplicación de correo.');
    }
  }

  Future<void> _launchWhatsApp() async {
    // Use international format with country code. Adjust if needed.
    const phone = '573203388075';
    final strings = AppStrings.of(context);
    final message = Uri.encodeComponent(strings.supportWhatsAppMessage);
    // wa.me supports a text query param with prefilled message
    final Uri waUri = Uri.parse('https://wa.me/$phone?text=$message');
    try {
      if (!await launchUrl(waUri, mode: LaunchMode.externalApplication)) {
        _snack('No se pudo abrir WhatsApp.');
      }
    } catch (_) {
      _snack('No se pudo abrir WhatsApp.');
    }
  }

  void _openUserMenu() {
    if (_userMenuOverlay != null) {
      return;
    }

    // Crear el menú flotante del usuario sobre la interfaz actual.
    final overlayState = Overlay.of(context);

    _userMenuOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeUserMenu,
              child: const SizedBox.expand(),
            ),
          ),
          CompositedTransformFollower(
            link: _userMenuLink,
            showWhenUnlinked: false,
            offset: const Offset(-150, 58),
            child: Material(
              color: Colors.transparent,
              child: GlassUserMenu(
                onProfile: () {
                  _closeUserMenu();
                  _openProfileSheet();
                },
                onLogout: () {
                  _closeUserMenu();
                  _logout();
                },
                onSupport: () {
                  _closeUserMenu();
                  _showSupportHelp();
                },
              ),
            ),
          ),
        ],
      ),
    );

    overlayState.insert(_userMenuOverlay!);
  }

  void _closeUserMenu() {
    _userMenuOverlay?.remove();
    _userMenuOverlay = null;
  }

  void _toggleUserMenu() {
    if (_userMenuOverlay == null) {
      _openUserMenu();
    } else {
      _closeUserMenu();
    }
  }

  Future<void> _pickDocument() async {
    final strings = AppStrings.of(context);
    // Abrir el selector para elegir un documento compatible.
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'txt', 'doc', 'docx'],
      allowMultiple: false,
      withData: true,
    );

    if (!mounted || result == null) {
      return;
    }

    final file = result.files.single;
    final name = file.name;
    final extension = name.split('.').last.toLowerCase();

    if (file.bytes == null) {
      _snack(strings.fileExtractionFailed);
      return;
    }

    if (extension == 'txt' ||
        extension == 'pdf' ||
        extension == 'docx' ||
        extension == 'doc') {
      bool loadingDialogShown = true;
      // Mostrar una pequeña ventana mientras se extrae el texto.
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(strings.extractingDocument)),
              ],
            ),
          ),
        ),
      );

      try {
        // Pasar el archivo al servicio que sabe leer cada formato.
        final content = await _documentTextExtractor.extractFromFile(
          filename: name,
          bytes: file.bytes!,
        );

        if (mounted && loadingDialogShown) {
          Navigator.of(context, rootNavigator: true).pop();
          loadingDialogShown = false;
        }

        if (content.trim().isEmpty) {
          _snack(strings.fileExtractionFailed);
          return;
        }

        await Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                EditorScreen(user: _currentUser, initialText: content),
          ),
        );
        await _reloadDocs();
      } catch (e) {
        if (mounted && loadingDialogShown) {
          Navigator.of(context, rootNavigator: true).pop();
        }
        final errorText = e.toString();
        if (extension == 'pdf' && errorText.contains('texto seleccionable')) {
          _snack(
            'Ese PDF parece escaneado o no tiene texto visible. Usa la cámara para extraerlo con OCR.',
          );
        } else {
          _snack(strings.fileExtractionFailed);
        }
      }
    } else {
      _snack(strings.fileExtractionFailed);
    }

    setState(() {
      _selectedFileName = name;
    });
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  void _snack(String text) {
    // Mostrar mensajes cortos en la parte inferior de la pantalla.
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _showChangeEmailDialog() async {
    final strings = AppStrings.of(context);
    final ctrl = TextEditingController(text: _currentUser.email);
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.changeEmail),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: strings.newEmail,
            hintText: 'ejemplo@email.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.save),
          ),
        ],
      ),
    );

    if (shouldSave != true) {
      return;
    }

    final err = await auth.updateEmail(
      currentEmail: _currentUser.email,
      newEmail: ctrl.text,
    );
    if (err != null) {
      _snack(err);
      return;
    }

    final updated = await auth.findUserByEmail(ctrl.text);
    if (updated == null || !mounted) {
      return;
    }
    setState(() {
      _currentUser = updated;
    });
    await _reloadDocs();
    _snack(strings.isEnglish
        ? 'Email updated successfully.'
        : 'Correo actualizado correctamente.');
  }

  Future<void> _showChangePasswordDialog() async {
    final strings = AppStrings.of(context);
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscurePassword = true;
    bool obscureConfirm = true;
    List<String> suggestions = <String>[];

    Future<void> refreshSuggestions(StateSetter setModalState) async {
      final currentPassword = passCtrl.text.trim();
      if (currentPassword.isEmpty) {
        setModalState(() {
          suggestions = <String>[];
        });
        return;
      }

      final users = await auth.users();
      final duplicatePassword = users.any(
        (user) =>
            user.email.toLowerCase() != _currentUser.email.toLowerCase() &&
            user.password == currentPassword,
      );
      final formatError = auth.passwordFormatError(
        currentPassword,
        currentPassword: _currentUser.password,
      );

      if (!duplicatePassword && formatError == null) {
        if (!mounted) {
          return;
        }
        setModalState(() {
          suggestions = <String>[];
        });
        return;
      }

      final nextSuggestions = await auth.availablePasswordSuggestions(
        currentPassword,
        exceptEmail: _currentUser.email,
      );
      if (!mounted) {
        return;
      }
      setModalState(() {
        suggestions = nextSuggestions;
      });
    }

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: Text(strings.changePassword),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: passCtrl,
                  obscureText: obscurePassword,
                  onChanged: (_) => refreshSuggestions(setModalState),
                  decoration: InputDecoration(
                    labelText: strings.newPassword,
                    suffixIcon: IconButton(
                      tooltip: obscurePassword
                          ? strings.showPassword
                          : strings.hidePassword,
                      onPressed: () {
                        setModalState(() {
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
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: strings.confirmPassword,
                    suffixIcon: IconButton(
                      tooltip: obscureConfirm
                          ? strings.showPassword
                          : strings.hidePassword,
                      onPressed: () {
                        setModalState(() {
                          obscureConfirm = !obscureConfirm;
                        });
                      },
                      icon: Icon(
                        obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: suggestions.isEmpty
                      ? const SizedBox.shrink()
                      : Container(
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
                                strings.passwordSuggestions,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: LectumColors.text,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: suggestions
                                    .map(
                                      (suggestion) => ActionChip(
                                        label: Text(suggestion),
                                        onPressed: () {
                                          setModalState(() {
                                            passCtrl.text = suggestion;
                                            passCtrl.selection =
                                                TextSelection.fromPosition(
                                              TextPosition(
                                                offset: suggestion.length,
                                              ),
                                            );
                                          });
                                          refreshSuggestions(setModalState);
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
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
                child: Text(strings.save),
              ),
            ],
          );
        },
      ),
    );

    if (shouldSave != true) {
      return;
    }
    if (passCtrl.text != confirmCtrl.text) {
      _snack(strings.passwordsDoNotMatch);
      return;
    }

    final err = await auth.updatePassword(
      email: _currentUser.email,
      newPassword: passCtrl.text,
    );
    if (err != null) {
      _snack(err);
      return;
    }

    _snack(strings.passwordUpdated);
  }

  Future<void> _openSavedFolders() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SavedFoldersScreen(
          docs: docsList,
          selectedFileName: _selectedFileName,
          user: _currentUser,
        ),
      ),
    );

    if (!mounted) {
      return;
    }
    await _reloadDocs();
  }

  void _openProfileSheet() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ProfileScreen(
          user: _currentUser,
          docs: docsList,
          auth: auth,
          onUserUpdate: (updatedUser) {
            setState(() {
              _currentUser = updatedUser;
            });
          },
          onChangeEmail: _showChangeEmailDialog,
          onChangePassword: _showChangePasswordDialog,
          formatDate: _formatDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const LectumBrand(logoSize: 30, textSize: 22),
        backgroundColor: Colors.white.withValues(alpha: 0.97),
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: const Color(0x1A8FA896),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE6DED1)),
        ),
        actions: [
          CompositedTransformTarget(
            link: _userMenuLink,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _toggleUserMenu,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F1E5).withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFFD9E8D7).withValues(alpha: 0.9),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB8C7B0).withValues(alpha: 0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 20,
                        color: LectumColors.deepGreen,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _currentUser.name,
                        style: const TextStyle(
                          color: LectumColors.deepGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: LectumColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LectumGradientBackground(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _welcomeAnnouncement(),
            const SizedBox(height: 12),
            _howItWorksCard(),
            const SizedBox(height: 16),
            SectionHeader(
              title: strings.quickActions,
              subtitle: strings.chooseStartWay,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth >= 700
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _option(
                        context,
                        assetImage: 'assets/asset/camara.jpeg',
                        icon: Icons.camera_alt_outlined,
                        title: strings.lensMode,
                        subtitle: strings.capturePrintedText,
                        onTap: () async {
                          if (widget.cameraController == null) {
                            _snack(strings.cameraUnavailable);
                            return;
                          }
                          final captured = await Navigator.push<String>(
                            context,
                            MaterialPageRoute<String>(
                              builder: (_) => LensScreen(
                                  cameraController: widget.cameraController),
                            ),
                          );
                          debugPrint('🔍 OCR captured (home): ${captured ?? 'null'}');
                          if (captured == null) return;
                          if (!mounted) return;

                          // Mostrar una notificación breve en lugar de diálogo
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Texto capturado'), duration: Duration(seconds: 2)),
                          );
                          await Future.delayed(const Duration(milliseconds: 500));

                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => EditorScreen(
                                user: _currentUser,
                                initialText: captured,
                              ),
                            ),
                          );
                          if (mounted) _reloadDocs();
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _option(
                        context,
                        assetImage: 'assets/asset/archivo.jpeg',
                        icon: Icons.description_outlined,
                        title: strings.uploadPdfOrFile,
                        subtitle: strings.selectPdfWordTxt,
                        onTap: _pickDocument,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _option(
                        context,
                        assetImage: 'assets/asset/teclado.jpeg',
                        icon: Icons.keyboard_outlined,
                        title: strings.enterText,
                        subtitle: strings.writeOrPasteText,
                        onTap: () async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => EditorScreen(user: _currentUser),
                            ),
                          );
                          _reloadDocs();
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            _savedFoldersBanner(context),
          ],
        ),
      ),
    );
  }

  Widget _welcomeAnnouncement() {
    final strings = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFDF9), Color(0xFFF7F4EC), Color(0xFFEEF6EE)],
        ),
        border: Border.all(color: const Color(0xFFDDE8DC), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB3A799).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
          BoxShadow(
            color: const Color(0xFFA89582).withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_outline_rounded,
                size: 16,
                color: LectumColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                strings.startAnnouncement,
                style: const TextStyle(
                  color: LectumColors.muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            strings.readingAtYourPace,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: LectumColors.deepGreen,
              height: 1.1,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.startAnnouncementBody,
            style: const TextStyle(
              color: LectumColors.muted,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _howItWorksCard() {
    final strings = AppStrings.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withValues(alpha: 0.94),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB3A799).withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFFA89582).withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => setState(() => _showHowWorks = !_showHowWorks),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.help_outline_rounded,
                    color: LectumColors.text,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      strings.howItWorks,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: LectumColors.text,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Icon(
                    _showHowWorks
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: LectumColors.muted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    strings.howStep1,
                    style: const TextStyle(
                      color: LectumColors.muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.howStep2,
                    style: const TextStyle(
                      color: LectumColors.muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.howStep3,
                    style: const TextStyle(
                      color: LectumColors.muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.howStep4,
                    style: const TextStyle(
                      color: LectumColors.muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: _showHowWorks
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  Widget _savedFoldersBanner(BuildContext context) {
    final strings = AppStrings.of(context);
    final subtitle = docsList.isEmpty
        ? strings.noSavedFolders
        : strings.savedFoldersCount(docsList.length);

    return _option(
      context,
      assetImage: 'assets/asset/documentos.jpeg',
      icon: Icons.folder_outlined,
      title: strings.savedFolders,
      subtitle: subtitle,
      onTap: _openSavedFolders,
    );
  }

  Widget _option(
    BuildContext context, {
    required String assetImage,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.white.withValues(alpha: 0.94),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB3A799).withValues(alpha: 0.15),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFFA89582).withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: const Color(0xFFF0F3F1),
                  ),
                  child: Center(
                    child: Icon(icon, size: 28, color: LectumColors.mint),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          color: LectumColors.text,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: LectumColors.muted,
                          fontSize: 13,
                          height: 1.3,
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
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 10, right: 10),
          decoration: const BoxDecoration(
            color: LectumColors.mint,
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: LectumColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: LectumColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class GlassUserMenu extends StatelessWidget {
  const GlassUserMenu({
    required this.onProfile,
    required this.onLogout,
    required this.onSupport,
    super.key,
  });

  final VoidCallback onProfile;
  final VoidCallback onLogout;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final borderRadius = BorderRadius.circular(30);

    return Container(
      width: 244,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB7C6B2).withValues(alpha: 0.22),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.62),
                  const Color(0xFFF7F1E5).withValues(alpha: 0.68),
                  const Color(0xFFE8EFE6).withValues(alpha: 0.58),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1.1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassMenuItem(
                    icon: Icons.person_outline_rounded,
                    label: strings.myProfile,
                    onTap: onProfile,
                  ),
                  const SizedBox(height: 6),
                  GlassMenuItem(
                    icon: Icons.logout_outlined,
                    label: strings.isEnglish ? 'Sign out' : 'Cerrar Sesión',
                    onTap: onLogout,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 1,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9E4D6).withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassMenuItem(
                    icon: Icons.support_agent_rounded,
                    label: strings.supportHelp,
                    onTap: onSupport,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassMenuItem extends StatelessWidget {
  const GlassMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Colors.white.withValues(alpha: 0.12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: LectumColors.deepGreen.withValues(alpha: 0.95),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: LectumColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
