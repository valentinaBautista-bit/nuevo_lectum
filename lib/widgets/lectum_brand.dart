import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';

/// Widget que muestra el logo y nombre de Lectum.
/// 
/// Este widget es el identificador visual de la marca Lectum.
/// Puede ser usado en la pantalla de bienvenida, splash y otras partes.
/// 
/// Características:
/// - Logo circular con imagen
/// - Texto "Lectum" personalizable
/// - Animación opcional (rotación suave)
/// - Tamaños configurables
/// - Opción para mostrar/ocultar texto
/// 
/// Parámetros configurables:
/// - [logoSize]: Tamaño del logo circular
/// - [textSize]: Tamaño del texto "Lectum"
/// - [mainAxisSize]: Tamaño del contenedor (min/max)
/// - [animateLogo]: Si el logo debe rotar suavemente
/// - [showText]: Si se debe mostrar el texto "Lectum"
class LectumBrand extends StatefulWidget {
  const LectumBrand({
    super.key,
    this.logoSize = 32,
    this.textSize = 30,
    this.mainAxisSize = MainAxisSize.min,
    this.animateLogo = false,
    this.showText = true,
  });

  /// Tamaño del logo circular (ancho y alto)
  final double logoSize;
  
  /// Tamaño del texto del nombre
  final double textSize;
  
  /// Tamaño principal del contenedor
  final MainAxisSize mainAxisSize;
  
  /// Si True, el logo tiene una animación de rotación suave
  final bool animateLogo;
  
  /// Si True, se muestra el texto "Lectum" junto al logo
  final bool showText;

  @override
  State<LectumBrand> createState() => _LectumBrandState();
}

class _LectumBrandState extends State<LectumBrand>
    with SingleTickerProviderStateMixin {
  /// Controlador para la animación del logo
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.animateLogo) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LectumBrand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.animateLogo && widget.animateLogo) {
      _controller.repeat(reverse: true);
    } else if (oldWidget.animateLogo && !widget.animateLogo) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Construye el logo circular con la imagen de Lectum.
  Widget _logoCore() {
    // El logo se pinta como una imagen circular para integrarse con el tema.
    return Container(
      width: widget.logoSize,
      height: widget.logoSize,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: ClipOval(
        child: Image.asset(
          'assets/asset/WhatsApp Image 2026-04-15 at 8.36.55 AM.jpeg',
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget logo = _logoCore();

    if (widget.animateLogo) {
      // La animación aplica una pequeña rotación, escala y sombra suave.
      logo = AnimatedBuilder(
        animation: _controller,
        child: _logoCore(),
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_controller.value);
          final scale = 0.94 + (0.1 * t);
          final angle = -0.035 + (0.07 * t);
          return Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scale: scale,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF5AA888).withValues(
                        alpha: 0.25 + (0.25 * t),
                      ),
                      blurRadius: 14 + (10 * t),
                      spreadRadius: 1 + (2 * t),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
      );
    }

    return Row(
      mainAxisSize: widget.mainAxisSize,
      children: [
        logo,
        if (widget.showText) ...[
          SizedBox(width: widget.logoSize * 0.2),
          Text(
            'Lectum',
            style: TextStyle(
              fontSize: widget.textSize,
              fontWeight: FontWeight.w700,
              color: LectumColors.text,
            ),
          ),
        ],
      ],
    );
  }
}
