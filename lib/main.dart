import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'package:camera/camera.dart';

/// Función principal que inicializa y ejecuta la aplicación Lectum.
/// 
/// Responsabilidades:
/// 1. Inicializar el binding de Flutter (WidgetsFlutterBinding)
/// 2. Detectar y preparar cámaras disponibles en el dispositivo
/// 3. Inicializar Firebase con las credenciales adecuadas para la plataforma
/// 4. Ejecutar la aplicación (runApp)
/// 
/// Este código se ejecuta una sola vez al iniciar la app.
void main() async {
  // Asegurar que todos los binding de Flutter estén inicializados.
  // Esto es necesario para usar async/await en main().
  WidgetsFlutterBinding.ensureInitialized();
  
  // Intentar obtener la lista de cámaras disponibles en el dispositivo.
  // Si hay error, usar lista vacía (sin cámara disponible).
  List<CameraDescription> cameras = <CameraDescription>[];
  try {
    cameras = await availableCameras();
  } catch (_) {
    cameras = <CameraDescription>[];
  }
  
  // Inicializar Firebase con las configuraciones específicas de cada plataforma.
  // Esto conecta la app con Firestore, Authentication, etc.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Ejecutar la aplicación principal.
  runApp(LectumApp(cameras: cameras));
}
