import 'package:flutter/material.dart';

/// Gestor centralizado de cadenas de texto traducidas para Lectum.
/// 
/// Esta clase proporciona acceso a todos los textos de la interfaz en español e inglés.
/// 
/// Ventajas de usar esta clase:
/// - Centralización: Todos los textos en un lugar
/// - Mantenibilidad: Cambios globales afectan toda la app
/// - Escalabilidad: Fácil agregar nuevos idiomas
/// - Type-safety: Acceso mediante propiedades (no cadenas mágicas)
/// 
/// Uso:
/// ```dart
/// final strings = AppStrings.of(context);
/// print(strings.myProfile);  // "Mi Perfil" o "My Profile"
/// ```
/// 
/// La clase detecta el idioma automáticamente del Locale de Flutter.
class AppStrings {
  const AppStrings._(this.locale);

  /// Locale actual (determina el idioma)
  final Locale locale;

  /// Propiedad privada para detectar si el idioma es inglés
  bool get _en => locale.languageCode == 'en';
  
  /// Propiedad pública para saber si está en inglés
  bool get isEnglish => _en;

  /// Obtiene la instancia de AppStrings usando el Locale de BuildContext.
  /// 
  /// Utiliza [Localizations.localeOf] para obtener el idioma actual.
  static AppStrings of(BuildContext context) {
    return AppStrings._(Localizations.localeOf(context));
  }

  // ── Textos de Perfil ──────────────────────────────────────────────────
  
  /// Texto para la pantalla de perfil
  String get myProfile => _en ? 'My Profile' : 'Mi Perfil';
  String get joined => _en ? 'Joined' : 'Se unió';
  String get overallProgress => _en ? 'Overall progress' : 'Progreso general';
  String savedDocumentsCount(int count) => _en
      ? 'You have $count saved document(s).'
      : 'Tienes $count documento(s) guardado(s).';
  String get accountSettings =>
      _en ? 'Account settings' : 'Configuración de cuenta';
  String get email => _en ? 'Email' : 'Correo';
  String get changePassword => _en ? 'Change password' : 'Cambiar contraseña';
  String get changeEmail => _en ? 'Change email' : 'Cambiar correo';
  String get passwordRulesHint => _en
      ? 'Include uppercase, number and symbol'
      : 'Incluye mayúscula, número y símbolo';
  String get notifications => _en ? 'Notifications' : 'Notificaciones';
  String get remindersAndNews =>
      _en ? 'Reminders and news' : 'Recordatorios y novedades';
  String get language => _en ? 'Language' : 'Idioma';
  String get spanish => _en ? 'Spanish' : 'Español';
  String get english => _en ? 'English' : 'Inglés';

  String get supportHelp => _en ? 'Support or Help' : 'Soporte o Ayuda';
  String get close => _en ? 'Close' : 'Cerrar';
  String get supportHelpBody => _en
      ? 'If you need help, you can contact us through:'
      : 'Si necesitas ayuda, puedes contactarnos a través de:';

  String get supportEmail => 'lectumsoporte@gmail.com';

  String get supportPhone => '3203388075';
    String get supportWhatsAppMessage => _en
            ? 'Hi, I need support with the Lectum app.'
            : 'Hola, necesito soporte con la aplicación Lectum.';

  String get quickActions => _en ? 'Quick actions' : 'Acciones rápidas';
  String get chooseStartWay =>
      _en ? 'Choose a way to start' : 'Escoge una forma de comenzar';
  String get lensMode => _en ? 'Lens mode' : 'Modo Lente';
  String get capturePrintedText => _en
      ? 'Capture printed text with your camera'
      : 'Captura texto impreso con tu cámara';
  String get uploadPdfOrFile =>
      _en ? 'Upload PDF or file' : 'Subir PDF o Archivo';
  String get selectPdfWordTxt => _en
      ? 'Select a PDF, Word or TXT file to adapt it'
      : 'Selecciona un PDF, Word o TXT para adaptarlo';
  String get enterText => _en ? 'Enter text' : 'Ingresar Texto';
  String get writeOrPasteText =>
      _en ? 'Write or paste your text' : 'Escribe o pega tu texto';
  String get startAnnouncement =>
      _en ? 'Start announcement' : 'Anuncio de inicio';
  String get readingAtYourPace =>
      _en ? 'Your reading, at your pace' : 'Tu lectura, a tu ritmo';
  String get startAnnouncementBody => _en
      ? 'Use camera, files or direct text to adapt content and improve readability in seconds.'
      : 'Usa cámara, archivos o texto directo para adaptar contenido y mejorar la legibilidad en segundos.';
  String get howItWorks => _en ? 'How does it work?' : '¿Cómo funciona?';
  String get howStep1 => _en
      ? '1. Enter your text using camera, file or direct writing.'
      : '1. Ingresa tu texto usando camara, archivo o escritura directa.';
  String get howStep2 => _en
      ? '2. Automatic adaptation with AI to improve readability.'
      : '2. Adaptacion automatica con IA para mejorar legibilidad.';
  String get howStep3 => _en
      ? '3. Customize colors, fonts and spacing.'
      : '3. Personaliza colores, fuentes y espaciado.';
  String get howStep4 => _en
      ? '4. Save and reuse your adapted texts.'
      : '4. Guarda y reutiliza tus textos adaptados.';
  String get savedFolders => _en ? 'Saved folders' : 'Carpetas guardadas';
  String savedFoldersCount(int count) => _en
      ? 'There are $count saved folder(s).'
      : 'Hay $count carpeta(s) guardada(s).';
  String get noSavedFolders =>
      _en ? 'No saved folders yet' : 'No hay carpetas guardadas';
  String get lastFile => _en ? 'Last file' : 'Ultimo archivo';

  String get signIn => _en ? 'Sign in' : 'Iniciar sesión';
  String get register => _en ? 'Register' : 'Registro';
  String get signInDescription => _en
      ? 'Enter your credentials to continue'
      : 'Ingresa tus credenciales para continuar';
  String get registerDescription => _en
      ? 'Create your account to save your progress'
      : 'Crea tu cuenta para guardar tu progreso';
  String get userLabel => _en ? 'User' : 'Usuario';
  String get yourUser => _en ? 'Your user' : 'Tu usuario';
  String get usernameTaken =>
      _en ? 'That user is already in use.' : 'Ese usuario ya está en uso.';
  String get passwordTaken => _en
      ? 'That password is already in use.'
      : 'Esa contraseña ya está en uso.';
  String get usernameNotAvailableTry =>
      _en ? 'Username not available. Try:' : 'Usuario no disponible. Prueba:';
  String get usernameRequired => _en
      ? 'Enter a user name to register.'
      : 'Escribe un usuario para registrarte.';
  String get passwordRequired =>
      _en ? 'Enter your password.' : 'Escribe tu contraseña.';
  String get passwordRequirementsTitle =>
      _en ? 'Password must have:' : 'La contraseña debe tener:';
  String get passwordSuggestions =>
      _en ? 'Password suggestions' : 'Sugerencias de contraseña';
  String get passwordMin8 =>
      _en ? 'At least 8 characters' : 'Mínimo 8 caracteres';
  String get passwordUppercase =>
      _en ? 'At least one uppercase letter' : 'Al menos una mayúscula';
  String get passwordLowercase =>
      _en ? 'At least one lowercase letter' : 'Al menos una minúscula';
  String get passwordSymbol =>
      _en ? 'At least one symbol' : 'Al menos un símbolo';
  String get emailLabel => _en ? 'Email address' : 'Correo electrónico';
  String get passwordLabel => _en ? 'Password' : 'Contraseña';
  String get newEmail => _en ? 'New email' : 'Nuevo correo';
  String get newPassword => _en ? 'New password' : 'Nueva contraseña';
  String get confirmPassword =>
      _en ? 'Confirm password' : 'Confirmar contraseña';
  String get name => _en ? 'Name' : 'Nombre';
  String get linkedEmail => _en ? 'Linked email' : 'Correo vinculado';
  String get cancel => _en ? 'Cancel' : 'Cancelar';
  String get continueLabel => _en ? 'Continue' : 'Continuar';
  String get update => _en ? 'Update' : 'Actualizar';
  String get signInButton => _en ? 'Sign in' : 'Iniciar sesión';
  String get createAccount => _en ? 'Create account' : 'Crear cuenta';
  String get rememberDevice =>
      _en ? 'Remember on this device' : 'Recordar en este dispositivo';
  String get showPassword => _en ? 'Show password' : 'Mostrar contraseña';
  String get hidePassword => _en ? 'Hide password' : 'Ocultar contraseña';
  String get socialContinue => _en ? 'or continue with' : 'o continuar con';
  String get noAccountRegister =>
      _en ? 'No account? Sign up' : 'No tienes cuenta? Regístrate';
  String get haveAccountLogin => _en
      ? 'Already have an account? Sign in'
      : 'Ya tienes cuenta? Inicia sesión';
  String get validEmailForProvider => _en
      ? 'Enter a valid email for the provider.'
      : 'Escribe un correo válido para el proveedor.';
  String get googleAccountError => _en
      ? 'Could not get your Google account. Try again.'
      : 'No se pudo obtener tu cuenta de Google. Intenta de nuevo.';
  String get accountCreatedSuccess => _en
      ? 'Account created successfully! Now sign in with your credentials.'
      : '¡Cuenta creada exitosamente! Ahora inicia sesión con tus credenciales.';
  String get linkedCorrectly =>
      _en ? 'linked correctly.' : 'vinculado correctamente.';
  String get forgotPassword =>
      _en ? 'Forgot your password?' : '¿Olvidaste tu contraseña?';
  String get systemDescription => _en
      ? 'Intelligent reading adaptation system'
      : 'Sistema inteligente de adaptación lectora';
  String get adaptAtYourPace => _en
      ? 'Adapt each text at your pace with better contrast and spacing.'
      : 'Adapta cada texto a tu ritmo con mejor contraste y espaciado.';
  String get passwordsDoNotMatch =>
      _en ? 'Passwords do not match.' : 'Las contraseñas no coinciden.';
  String get passwordUpdated => _en
      ? 'Password updated. You can sign in now.'
      : 'Contraseña actualizada. Ya puedes iniciar sesión.';
  String get completeNewPassword => _en
      ? 'Complete the new password and its confirmation.'
      : 'Completa la nueva contraseña y su confirmación.';

  String get editor => _en ? 'Editor' : 'Editor';
  String get personalizeText =>
      _en ? 'Customize your text' : 'Personaliza tu texto';
  String get textSettings => _en
      ? 'Text and accessibility settings'
      : 'Ajustes de texto y accesibilidad';
    String get typography => _en ? 'Typography' : 'Tipografía';
    String get size => _en ? 'Size' : 'Tamaño';
    String get lineSpacing => _en ? 'Line spacing' : 'Espaciado entre líneas';
    String get letterSpacing => _en ? 'Letter spacing' : 'Espaciado entre letras';
    String get backgroundColor => _en ? 'Background color' : 'Color de fondo';
    String get textColor => _en ? 'Text color' : 'Color de texto';
  String get textHint => _en
      ? 'Write or paste here the text you want to adapt to improve readability...'
      : 'Escribe o pega aqui el texto que deseas adaptar para mejorar su legibilidad...';
    String get adaptWithAi => _en ? 'Analyze' : 'Analizar';
  String get writeTextFirst => _en
      ? 'Write a text first to adapt it.'
      : 'Escribe un texto primero para adaptar.';
  String get adaptationApplied => _en
      ? 'Adaptation applied. You can customize it at your own pace.'
      : 'Adaptacion aplicada. Puedes personalizarla a tu ritmo.';
  String get noTextToSave =>
      _en ? 'No text to save.' : 'No hay texto para guardar.';
  String get adaptedDocument => _en ? 'Adapted document' : 'Documento adaptado';
  String documentSaved() => _en
      ? 'Document saved. Every step counts in your learning process.'
      : 'Documento guardado. Cada avance cuenta en tu proceso de aprendizaje.';
  String get savedChanges => _en
      ? 'Changes saved in the same document.'
      : 'Cambios guardados en el mismo documento.';
  String get edit => _en ? 'Edit' : 'Editar';
  String get save => _en ? 'Save' : 'Guardar';
  String get settings => _en ? 'Settings' : 'Ajustes';
  String get readingTracker =>
      _en ? 'Reading tracking' : 'Seguimiento de lectura';
    String get readingMode => _en ? 'Reading mode:' : 'Modo de lectura:';
    String get normalReading => _en ? 'Normal' : 'Normal';
    String get uppercaseReading => _en ? 'Uppercase' : 'Mayúscula';
  String get startTracking => _en ? 'Start' : 'Iniciar';
  String get stopTracking => _en ? 'Stop' : 'Detener';
  String get nextWord => _en ? 'Next word' : 'Siguiente palabra';
  String get previousWord => _en ? 'Previous word' : 'Palabra anterior';
  String get extractingDocument =>
      _en ? 'Extracting text from file...' : 'Extrayendo texto del archivo...';
  String get fileExtractionFailed => _en
      ? 'Could not extract text from the selected file.'
      : 'No se pudo extraer el texto del archivo seleccionado.';

  String fileSelectedDemo(String name) => _en
      ? 'Selected file: $name\n\nThe file text can be adapted from the editor.\n\nTip: if it is a PDF or Word file, connect a real text extractor to read its content.'
      : 'Archivo seleccionado: $name\n\nEl texto del archivo se puede adaptar desde el editor.\n\nSugerencia: si es un PDF o Word, conecta un lector de texto real para extraer su contenido.';

  String get lensCapture => _en ? 'Text capture' : 'Captura de texto';
  String get placeDocument => _en
      ? 'Place the document in front of the camera'
      : 'Coloca el documento frente a la cámara';
  String get ensureClear => _en
      ? 'Make sure the text is well lit and focused'
      : 'Asegúrate de que el texto esté bien iluminado y enfocado';
  String get cameraUnavailable => _en
      ? 'Camera is not available on this device'
      : 'La cámara no está disponible en este dispositivo';
  String get couldNotOpenCamera =>
      _en ? 'Could not open the camera' : 'No se pudo abrir la cámara';
  String get back => _en ? 'Back' : 'Volver';
  String get tipsBetterCapture =>
      _en ? 'Tips for better capture:' : 'Consejos para mejor captura:';
  String get goodLighting => _en ? 'Good lighting' : 'Buena iluminación';
  String get flatNoShadows =>
      _en ? 'Flat document and no shadows' : 'Documento plano y sin sombras';
  String get focusText => _en ? 'Focus all the text' : 'Enfoca todo el texto';
  String get avoidReflections => _en ? 'Avoid reflections' : 'Evita reflejos';
  String get captureTextButton => _en ? 'Capture Text' : 'Capturar Texto';

  String get deleteDocument => _en ? 'Delete document' : 'Eliminar documento';
  String get confirmDeleteDoc => _en
      ? 'Do you want to delete this saved document?'
      : '¿Deseas eliminar este documento guardado?';
  String get delete => _en ? 'Delete' : 'Eliminar';
  String get documentDeleted =>
      _en ? 'Document deleted.' : 'Documento eliminado.';
  String get yourFoldersAppearHere => _en
      ? 'Your folders will appear here when you save adapted texts.'
      : 'Tus carpetas apareceran aqui cuando guardes textos adaptados.';
  String get latestFileLabel => _en ? 'Last file:' : 'Ultimo archivo:';
}
