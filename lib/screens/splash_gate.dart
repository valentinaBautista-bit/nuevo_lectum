import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;

import '../core/app_locale_controller.dart';
import '../models/app_user.dart';
import '../services/app_services.dart';
import '../widgets/lectum_brand.dart';
import '../widgets/lectum_gradient_background.dart';
import 'auth_screen.dart';
import 'home_screen.dart';

/// Pantalla inicial que carga la sesión del usuario y prepara recursos.
/// 
/// SplashGate realiza tres tareas mientras muestra una pantalla de bienvenida:
/// 1. Inicializa la cámara (si está disponible) para uso posterior
/// 2. Carga la sesión del usuario desde Firestore
/// 3. Restaura el idioma preferido del usuario
/// 
/// Después de 3.2 segundos, navega a:
/// - [HomeScreen]: Si el usuario tiene sesión activa
/// - [AuthScreen]: Si no hay sesión (usuario no autenticado)
/// 
/// Esto evita que la app muestre contenido sin contexto y proporciona
/// una experiencia visual coherente al iniciar.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.cameras});

  final List<CameraDescription> cameras;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  /// Usuario autenticado actual (null si no hay sesión)
  AppUser? _user;
  
  /// Controlador de la cámara para capturar fotos en modo lente
  CameraController? _cameraController;

  @override
  void initState() {
    super.initState();
    if (widget.cameras.isNotEmpty) {
      // Preparar la cámara apenas arranca la app para no hacerlo después.
      _cameraController = CameraController(
        widget.cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _cameraController?.initialize().catchError((_) {});
    }
    _load();
  }

  /// Carga la sesión del usuario y espera el tiempo visual del splash.
  Future<void> _load() async {
    // Leer la sesión actual y esperar el tiempo visual del splash.
    final user = await auth.currentUser();
    AppLocaleController.setLanguagePreference(user?.language);
    await Future<void>.delayed(const Duration(milliseconds: 3200));
    if (!mounted) {
      return;
    }
    setState(() {
      _user = user;
    });
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => _user == null
            ? AuthScreen(cameraController: _cameraController)
            : HomeScreen(user: _user!, cameraController: _cameraController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}

/// Pantalla de bienvenida animada con burbujas y logo.
/// 
/// Muestra una pantalla visual atractiva mientras se carga el contexto
/// de la aplicación. Incluye burbujas flotantes animadas y el logo de Lectum.
class SplashScreen extends StatefulWidget {
  /// Splash animado con burbujas y el logo al centro.
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  /// Generador de números aleatorios para las burbujas
  final math.Random _random = math.Random();
  
  /// Lista de burbujas activas en la pantalla
  final List<_BubbleState> _bubbles = <_BubbleState>[];
  
  /// Temporizador para actualizar la animación de burbujas
  Timer? _frameTimer;
  Size _canvasSize = Size.zero;
  bool _bubbleStartScheduled = false;
  static const double _logoShieldRadius = 124;

  static const List<double> _bubbleSizes = <double>[
    78,
    72,
    66,
    60,
    56,
    52,
    48,
    44,
    40,
    38,
    36,
    34,
    32,
    30,
    28,
    26,
  ];

  @override
  void initState() {
    super.initState();
    // Crear las burbujas una sola vez y luego animarlas en pantalla.
    _bubbles.addAll(
      _bubbleSizes.map(
        (size) => _BubbleState(
          size: size,
          x: 0,
          y: 0,
          vx: 0,
          vy: 0,
          swayX: _random.nextDouble() * math.pi * 2,
          swayY: _random.nextDouble() * math.pi * 2,
          swaySpeedX: 0.018 + _random.nextDouble() * 0.02,
          swaySpeedY: 0.015 + _random.nextDouble() * 0.018,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    super.dispose();
  }

  double _randomX(double bubbleSize) {
    final maxX = (_canvasSize.width - bubbleSize).clamp(0.0, double.infinity);
    return _random.nextDouble() * maxX;
  }

  double _randomY(double bubbleSize) {
    final maxY = (_canvasSize.height - bubbleSize).clamp(0.0, double.infinity);
    return _random.nextDouble() * maxY;
  }

  Offset _bubbleCenter(_BubbleState bubble) {
    return Offset(bubble.x + bubble.size * 0.5, bubble.y + bubble.size * 0.5);
  }

  Offset get _logoCenter {
    return Offset(_canvasSize.width * 0.5, _canvasSize.height * 0.5);
  }

  bool _insideLogoShield(double x, double y, double size,
      {double padding = 0}) {
    final cx = x + size * 0.5;
    final cy = y + size * 0.5;
    final dx = cx - _logoCenter.dx;
    final dy = cy - _logoCenter.dy;
    final minDistance = _logoShieldRadius + size * 0.5 + padding;
    return (dx * dx + dy * dy) < (minDistance * minDistance);
  }

  void _seedBubbleState() {
    if (_canvasSize == Size.zero) {
      return;
    }
    setState(() {
      // Repartir las burbujas evitando el centro del logo y solapes grandes.
      for (var i = 0; i < _bubbles.length; i++) {
        final bubble = _bubbles[i];
        var seededX = _randomX(bubble.size);
        var seededY = _randomY(bubble.size);

        for (var attempt = 0; attempt < 30; attempt++) {
          final candidateX = _randomX(bubble.size);
          final candidateY = _randomY(bubble.size);
          final overlapsPrevious = _bubbles.take(i).any((other) {
            final dx =
                (candidateX + bubble.size * 0.5) - (other.x + other.size * 0.5);
            final dy =
                (candidateY + bubble.size * 0.5) - (other.y + other.size * 0.5);
            final distance = math.sqrt(dx * dx + dy * dy);
            final minDistance = (bubble.size + other.size) * 0.45;
            return distance < minDistance;
          });

          final insideLogoArea = _insideLogoShield(
            candidateX,
            candidateY,
            bubble.size,
            padding: 10,
          );

          if (!overlapsPrevious && !insideLogoArea) {
            seededX = candidateX;
            seededY = candidateY;
            break;
          }
        }

        bubble.x = seededX;
        bubble.y = seededY;
        bubble.vx = (_random.nextDouble() - 0.5) * 1.6;
        bubble.vy = (_random.nextDouble() - 0.5) * 1.6;
      }
    });
  }

  void _tickBubbles() {
    if (_canvasSize == Size.zero) {
      return;
    }

    const maxSpeed = 2.3;
    setState(() {
      // Mover cada burbuja con un poco de ruido suave para que no se vea mecánico.
      for (final bubble in _bubbles) {
        bubble.vx = (bubble.vx + (_random.nextDouble() - 0.5) * 0.11).clamp(
          -maxSpeed,
          maxSpeed,
        );
        bubble.vy = (bubble.vy + (_random.nextDouble() - 0.5) * 0.11).clamp(
          -maxSpeed,
          maxSpeed,
        );
        if ((bubble.vx.abs() + bubble.vy.abs()) < 0.24) {
          bubble.vx += (_random.nextDouble() - 0.5) * 0.4;
          bubble.vy += (_random.nextDouble() - 0.5) * 0.4;
        }

        bubble.swayX += bubble.swaySpeedX;
        bubble.swayY += bubble.swaySpeedY;

        bubble.x += bubble.vx + math.sin(bubble.swayX) * 0.38;
        bubble.y += bubble.vy + math.cos(bubble.swayY) * 0.38;

        final maxX =
            (_canvasSize.width - bubble.size).clamp(0.0, double.infinity);
        final maxY =
            (_canvasSize.height - bubble.size).clamp(0.0, double.infinity);

        if (bubble.x <= 0) {
          bubble.x = 0;
          bubble.vx = bubble.vx.abs() * 0.96;
        } else if (bubble.x >= maxX) {
          bubble.x = maxX;
          bubble.vx = -bubble.vx.abs() * 0.96;
        }

        if (bubble.y <= 0) {
          bubble.y = 0;
          bubble.vy = bubble.vy.abs() * 0.96;
        } else if (bubble.y >= maxY) {
          bubble.y = maxY;
          bubble.vy = -bubble.vy.abs() * 0.96;
        }

        if (_insideLogoShield(bubble.x, bubble.y, bubble.size)) {
          final center = _bubbleCenter(bubble);
          var dx = center.dx - _logoCenter.dx;
          var dy = center.dy - _logoCenter.dy;
          var distance = math.sqrt(dx * dx + dy * dy);

          if (distance < 0.001) {
            dx = (_random.nextDouble() - 0.5) * 2;
            dy = (_random.nextDouble() - 0.5) * 2;
            distance = math.sqrt(dx * dx + dy * dy);
          }

          final nx = dx / distance;
          final ny = dy / distance;
          final safeDistance = _logoShieldRadius + bubble.size * 0.5;
          final correctedCenterX = _logoCenter.dx + nx * safeDistance;
          final correctedCenterY = _logoCenter.dy + ny * safeDistance;

          bubble.x = correctedCenterX - bubble.size * 0.5;
          bubble.y = correctedCenterY - bubble.size * 0.5;

          final incoming = bubble.vx * nx + bubble.vy * ny;
          if (incoming < 0) {
            bubble.vx -= 2 * incoming * nx;
            bubble.vy -= 2 * incoming * ny;
          }
          bubble.vx += nx * 0.18;
          bubble.vy += ny * 0.18;
        }
      }
    });
  }

  void _startBubbleMotion(Size canvasSize) {
    _canvasSize = canvasSize;
    _seedBubbleState();
    _frameTimer?.cancel();
    _frameTimer = Timer.periodic(const Duration(milliseconds: 24), (_) {
      if (!mounted) {
        return;
      }
      _tickBubbles();
    });
  }

  void _ensureBubbleMotion(Size canvasSize) {
    final needsStart = _canvasSize == Size.zero ||
        (canvasSize.width - _canvasSize.width).abs() > 4 ||
        (canvasSize.height - _canvasSize.height).abs() > 4;

    if (!needsStart || _bubbleStartScheduled) {
      return;
    }

    _bubbleStartScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _bubbleStartScheduled = false;
      _startBubbleMotion(canvasSize);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          _ensureBubbleMotion(constraints.biggest);
          return Stack(
            children: [
              const LectumGradientBackground(child: SizedBox.expand()),
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(
                    children: _bubbles.map((bubble) {
                      return Positioned(
                        left: bubble.x,
                        top: bubble.y,
                        child: Container(
                          width: bubble.size,
                          height: bubble.size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [Color(0x66A8D5BA), Color(0x11A8D5BA)],
                            ),
                            border: Border.all(
                              color: const Color(0x55A8D5BA),
                              width: 1.2,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 190,
                  height: 190,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.32),
                    border: Border.all(
                      color: const Color(0x66A8D5BA),
                      width: 1.4,
                    ),
                  ),
                  child: const LectumBrand(
                    logoSize: 120,
                    animateLogo: true,
                    showText: false,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BubbleState {
  _BubbleState({
    required this.size,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.swayX,
    required this.swayY,
    required this.swaySpeedX,
    required this.swaySpeedY,
  });

  double x;
  double y;
  final double size;
  double vx;
  double vy;
  double swayX;
  double swayY;
  final double swaySpeedX;
  final double swaySpeedY;
}
