import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';

/// Widget visual para seleccionar un color dentro del editor.
/// 
/// Este widget muestra un botón cuadrado con el color especificado.
/// Cuando está seleccionado, muestra un borde más grueso y un símbolo de check.
/// 
/// Se utiliza en el panel de personalización de colores del editor.
/// 
/// Parámetros:
/// - [color]: Color a mostrar en el botón
/// - [selected]: Si este color está actualmente seleccionado
/// - [onTap]: Callback cuando el usuario toca el botón
class ColorOption extends StatelessWidget {
  const ColorOption({
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// Color a mostrar en el botón
  final Color color;
  
  /// True si este color es el seleccionado actualmente
  final bool selected;
  
  /// Función a llamar cuando se toca el botón
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 66,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? LectumColors.mint : LectumColors.border,
            width: selected ? 3 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: LectumColors.mint.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: selected
            ? const Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              )
            : null,
      ),
    );
  }
}
