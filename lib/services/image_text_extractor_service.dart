import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/foundation.dart';

/// Servicio de OCR (Reconocimiento Óptico de Caracteres) usando Google ML Kit.
/// 
/// Este servicio permite al usuario capturar texto desde imágenes usando la cámara
/// o desde archivos de imagen. Utiliza Google ML Kit para realizar el reconocimiento
/// de texto de forma local (sin enviar datos a Google).
/// 
/// Características:
/// - Reconocimiento en idioma latino (español, inglés, etc.)
/// - Manejo de errores graceful con fallbacks
/// - Logging detallado para debugging
/// - Liberación automática de recursos
class ImageTextExtractorService {
  const ImageTextExtractorService();

  /// Extrae texto de una imagen usando Google ML Kit
  /// [imagePath] es la ruta del archivo de imagen (ej: '/path/to/image.jpg')
  Future<String> extractTextFromImage(String imagePath) async {
    try {
      debugPrint('📸 Iniciando extracción OCR desde: $imagePath');

      // Verificar que la imagen existe
      final imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        debugPrint('❌ Archivo no encontrado: $imagePath');
        throw Exception('El archivo de imagen no existe: $imagePath');
      }

      debugPrint(
          '✅ Archivo encontrado. Tamaño: ${await imageFile.length()} bytes');

      // Crear InputImage desde la ruta del archivo
      final inputImage = InputImage.fromFilePath(imagePath);
      debugPrint('✅ InputImage creada correctamente');

      // Crear el reconocedor de texto en idioma latino
      final textRecognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      debugPrint('✅ TextRecognizer inicializado');

      // Procesar la imagen
      debugPrint('⏳ Procesando imagen con ML Kit...');
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);
      debugPrint('✅ Imagen procesada por ML Kit');

      // Extraer el texto
      String extractedText = recognizedText.text;
      debugPrint(
          '📝 Texto extraído (${extractedText.length} caracteres): $extractedText');

      // Limpiar espacios en blanco
      extractedText = extractedText.trim();

      // Cerrar el reconocedor (importante para liberar memoria)
      await textRecognizer.close();
      debugPrint('✅ TextRecognizer cerrado');

      if (extractedText.isEmpty) {
        debugPrint('⚠️ No se encontró texto en la imagen');
        throw Exception('No se encontró texto en la imagen.');
      }

      debugPrint('✅ Extracción completada exitosamente');
      return extractedText;
    } catch (e) {
      debugPrint('❌ Error en extracción OCR: $e');
      throw Exception('Error al extraer texto: $e');
    }
  }

  /// Extrae texto de una imagen con mejor manejo de errores
  /// Retorna el texto extraído o un mensaje de error
  Future<String> extractTextSafely(String imagePath) async {
    try {
      // Verificar que el archivo existe
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('El archivo de imagen no existe: $imagePath');
      }

      return await extractTextFromImage(imagePath);
    } catch (e) {
      final errorMsg = 'Error: ${e.toString()}';
      debugPrint('❌ Error seguro: $errorMsg');
      return errorMsg;
    }
  }
}
