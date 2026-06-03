import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';

/// Fondo con degradado reutilizable para pantallas principales.
/// 
/// Este widget envuelve cualquier contenido con el degradado visual
/// consistente de Lectum. Se utiliza como fondo en pantallas para
/// mantener la cohesión visual de la aplicación.
/// 
/// Ventajas de usar este widget:
/// - Consistency: El mismo degradado en todas las pantallas
/// - Maintainability: Cambiar el degradado afecta toda la app
/// - Composability: Fácil de usar envolviendo otros widgets
/// 
/// Parámetros:
/// - [child]: Widget que se renderiza dentro del fondo
/// - [padding]: Espaciado alrededor del contenido (opcional)
class LectumGradientBackground extends StatelessWidget {
  const LectumGradientBackground({
    super.key,
    required this.child,
    this.padding,
  });

  /// Widget contenido que se renderiza dentro del degradado
  final Widget child;
  
  /// Padding alrededor del contenido (si se especifica)
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: padding,
      decoration: const BoxDecoration(gradient: lectumBgGradient),
      child: child,
    );
  }
}
