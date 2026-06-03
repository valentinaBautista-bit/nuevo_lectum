// Pantalla que permite al usuario capturar una foto con OCR integrado.
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:aplicacion_lectum/services/image_text_extractor_service.dart';

/// Pantalla para capturar fotos y extraer texto usando la cámara.
class TakePictureScreen extends StatefulWidget {
  const TakePictureScreen({super.key, required this.camera});

  /// Descripción de la cámara a usar para capturar
  final CameraDescription camera; 

  @override
  TakePictureScreenState createState() => TakePictureScreenState();
}

class TakePictureScreenState extends State<TakePictureScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  final _imageTextExtractor = const ImageTextExtractorService();
  bool _isProcessing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    debugPrint('📸 Inicializando TakePictureScreen');
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.high,
      enableAudio: false,
    );

    _initializeControllerFuture = _controller.initialize().then((_) {
      debugPrint('✅ Cámara inicializada correctamente');
    }).catchError((e) {
      debugPrint('❌ Error al inicializar cámara: $e');
    });

  }

  @override
  void dispose() {
    debugPrint('🔴 Cerrando TakePictureScreen');
    _controller.dispose();
    super.dispose();
  }

  Future<void> _takePictureAndExtractText() async {
    try {
      debugPrint('📸 Iniciando captura de foto...');
      await _initializeControllerFuture;
      debugPrint('📷 Tomando foto...');
      final image = await _controller.takePicture();
      debugPrint('✅ Foto capturada en: ${image.path}');

      if (!mounted) return;

      setState(() {
        _isProcessing = true;
        _statusMessage = 'Extrayendo texto...';
      });

      final extractedText =
          await _imageTextExtractor.extractTextFromImage(image.path);

      if (!mounted) return;

      debugPrint('✅ Texto extraído: $extractedText');
      setState(() => _isProcessing = false);

      if (!mounted) return;

      // Mostrar una notificación breve (Snackbar) en lugar de un diálogo
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Texto capturado'),
          duration: Duration(seconds: 2),
        ),
      );

      // Dar un pequeño tiempo para que el usuario perciba la notificación
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pop(context, extractedText);
      }
    } catch (e) {
      debugPrint('❌ Error completo: $e');
      setState(() {
        _isProcessing = false;
        _statusMessage = 'Error: ${e.toString()}';
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          duration: const Duration(seconds: 5),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tomar foto'),
        elevation: 0,
      ),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                CameraPreview(_controller),
                if (_statusMessage != null)
                  Positioned(
                    top: 20,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Center(
                    child: SizedBox(
                      width: double.infinity,
                      child: FloatingActionButton.extended(
                        onPressed: _isProcessing ? null : _takePictureAndExtractText,
                        backgroundColor: _isProcessing ? Colors.grey : Colors.blue,
                        icon: _isProcessing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.camera_alt),
                        label: Text(
                          _isProcessing ? 'Procesando...' : 'prueba',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Error al abrir la cámara',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Verifica que la app tenga permiso de cámara.\n\nError: ${snapshot.error}',
                      style: const TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Volver'),
                  ),
                ],
              ),
            );
          } else {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Inicializando cámara...',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
