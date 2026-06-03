/// Pruebas unitarias e integradas para la aplicación Lectum.
/// 
/// Este archivo contiene pruebas que validan:
/// 1. Renderizado correcto de la app y navegación de splash
/// 2. Lógica de autenticación (registro, login, duplicados)
/// 3. Comportamiento de "Recuérdame"
/// 
/// Las pruebas usan:
/// - WidgetTester: Para interactuar con widgets (taps, scrolls)
/// - MockSharedPreferences: Para simular almacenamiento local
/// - AuthService: Para probar lógica de autenticación

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aplicacion_lectum/app.dart';
import 'package:aplicacion_lectum/services/auth_service.dart';

void main() {
  /// Prueba que verifica el flujo completo de splash.
  /// 
  /// Valida que:
  /// 1. La app muestre el splash con el logo y textos
  /// 2. Después de 1.8 segundos (antes del timeout), muestre la pantalla de auth
  /// 3. La pantalla de auth tenga los elementos esperados (email, contraseña, etc.)
  testWidgets('Lectum muestra splash y navega a auth sin sesion', (
    WidgetTester tester,
  ) async {
    // Configurar SharedPreferences mock sin datos guardados
    SharedPreferences.setMockInitialValues(<String, Object>{});

    // Construir la app con lista vacía de cámaras
    await tester.pumpWidget(LectumApp(cameras: []));

    // Verificar que se muestren los elementos del splash
    expect(find.text('Lectum'), findsOneWidget);
    expect(
      find.text(
        'Sistema inteligente de adaptacion lectora para personas con dislexia',
      ),
      findsOneWidget,
    );
    expect(find.text('Preparando tu espacio de lectura...'), findsOneWidget);

    // Esperar a que se complete la animación del splash (1.8 segundos + buffer)
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    // Verificar que ahora se muestre la pantalla de autenticación
    expect(find.text('No tienes cuenta? Registrate'), findsOneWidget);
    expect(find.text('Recordarme en este dispositivo'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  /// Prueba la lógica de autenticación y prevención de duplicados.
  /// 
  /// Valida que:
  /// 1. Se puede crear un usuario nuevo
  /// 2. No se puede crear otro usuario con el mismo nombre
  /// 3. Se puede crear otro usuario con diferente nombre
  /// 4. El login con "Recuérdame: false" no persiste credenciales
  test('AuthService evita nombres duplicados y respeta recordarme', () async {
    // Configurar SharedPreferences vacío
    SharedPreferences.setMockInitialValues(<String, Object>{});

    const auth = AuthService();

    // Intentar registrar el primer usuario Valentina
    expect(
      await auth.register(
        name: 'Valentina',
        email: 'una@cuenta.com',
        password: '123456',
      ),
      isNull,
    );

    // Intentar registrar otro usuario con el mismo nombre (debe fallar)
    expect(
      await auth.register(
        name: 'Valentina',
        email: 'otra@cuenta.com',
        password: '123456',
      ),
      contains('nombre ya esta en uso'),
    );

    // Reset de SharedPreferences para nueva prueba
    SharedPreferences.setMockInitialValues(<String, Object>{});

    // Registrar usuario Laura (nombre diferente, debe funcionar)
    expect(
      await auth.register(
        name: 'Laura',
        email: 'laura@cuenta.com',
        password: '123456',
      ),
      isNull,
    );

    // Login sin marcar "Recuérdame"
    expect(
      await auth.login(
        email: 'laura@cuenta.com',
        password: '123456',
        rememberSession: false,
      ),
      isNull,
    );

    // Verificar que no hay usuario en la sesión actual
    // (porque rememberSession era false)
    expect(await auth.currentUser(), isNull);
  });
}
