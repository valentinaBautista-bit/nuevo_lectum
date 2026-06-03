import 'package:flutter/material.dart';

/// Chip compacto para iniciar sesión con un proveedor social (ej: Google).
/// 
/// Este widget muestra un botón redondeado con un ícono del proveedor social.
/// Se utiliza en la pantalla de login para permitir al usuario iniciar sesión
/// con redes sociales de forma rápida.
/// 
/// Características:
/// - Diseño compacto y minimalista
/// - Borde subtle con color del proveedor
/// - Ícono centrado del proveedor
/// - Efecto ripple al tocar
/// 
/// Parámetros:
/// - [color]: Color principal del proveedor (ej: azul para Google)
/// - [icon]: Ícono del proveedor
/// - [onTap]: Callback cuando el usuario toca el chip
class SocialChip extends StatelessWidget {
  const SocialChip({
    required this.color,
    required this.icon,
    required this.onTap,
    super.key,
  });

  /// Color asociado con el proveedor social
  final Color color;
  
  /// Ícono del proveedor (ej: FontAwesomeIcons.google)
  final IconData icon;
  
  /// Función a ejecutar cuando se toca el chip
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.35)),
          color: Colors.white,
        ),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 15),
        ),
      ),
    );
  }
}
