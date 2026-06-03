import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_locale_controller.dart';
import 'core/lectum_theme.dart';
import 'screens/splash_gate.dart';

/// Widget raíz de la aplicación Lectum.
/// 
/// LectumApp configura:
/// - Tema global (Material Design 3 con paleta Lectum)
/// - Soporte para múltiples idiomas (Español e Inglés)
/// - Escalado de texto dinámico según tamaño de pantalla
/// - Pantalla inicial (SplashGate)
/// - Lista de cámaras disponibles
/// 
/// Este es el punto de entrada visual de la aplicación.
/// Todos los cambios de idioma se reflejan automáticamente gracias a ValueListenableBuilder.
class LectumApp extends StatelessWidget {
  const LectumApp({super.key, required this.cameras});

  /// Lista de cámaras disponibles en el dispositivo
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) {
    // Escuchar cambios en el idioma y reconstruir cuando cambie.
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocaleController.locale,
      builder: (context, locale, child) {
        return MaterialApp(
          title: 'Lectum',
          debugShowCheckedModeBanner: false,
          locale: locale,
          // Idiomas soportados: Español e Inglés
          supportedLocales: const [Locale('es'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Ajustar tamaño de texto según tamaño de pantalla.
          // Pantallas pequeñas: 90% (0.9)
          // Pantallas medianas: 100% (1.0)
          // Pantallas grandes: 112% (1.12)
          // Pantallas muy grandes: 122% (1.22)
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final shortestSide = media.size.shortestSide;

            final textScale = switch (shortestSide) {
              < 360 => 0.9,
              < 600 => 1.0,
              < 900 => 1.12,
              _ => 1.22,
            };

            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(textScale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
          // Configurar tema global con colores de Lectum
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: LectumColors.bg,
            fontFamily: 'Arial',
            colorScheme: ColorScheme.fromSeed(seedColor: LectumColors.panel),
          ),
          // Pantalla inicial: SplashGate que carga usuario y navega
          home: SplashGate(cameras: cameras),
        );
      },
    );
  }
}
