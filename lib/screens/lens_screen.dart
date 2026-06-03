import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';
import '../l10n/app_strings.dart';
import '../services/image_text_extractor_service.dart';
import '../widgets/lectum_gradient_background.dart';

/// Pantalla de activación y vista previa de la cámara.
/// 
/// LensScreen permite al usuario ver la vista previa de la cámara antes
/// de capturar una foto. Valida que la cámara esté disponible y funcionando
/// correctamente antes de permitir la captura de texto.
/// 
/// Flujo:
/// 1. Mostrar botón para activar cámara
/// 2. Si existe cámara: mostrar vista previa en vivo
/// 3. Si no existe: mostrar mensaje de error
/// 4. Permitir al usuario capturar foto desde aquí
class LensScreen extends StatefulWidget {
  const LensScreen({required this.cameraController, super.key});

  /// Controlador de la cámara (puede ser null si no hay cámara disponible)
  final CameraController? cameraController;
  
  @override
  State<LensScreen> createState() => _LensScreenState();
}

class _LensScreenState extends State<LensScreen> {
  /// True si se debe mostrar la vista previa de cámara
  bool _showCameraPreview = false;
  
  /// True si falló la carga de la cámara
  bool _cameraLoadFailed = false;

  /// True mientras se toma la foto y se ejecuta OCR
  bool _isProcessing = false;

  final _imageTextExtractor = const ImageTextExtractorService();

  /// Callback cuando cambia el estado del controlador de cámara
  void _onCameraControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _showCameraPreview = false;
    widget.cameraController?.addListener(_onCameraControllerChanged);
  }

  @override
  void dispose() {
    widget.cameraController?.removeListener(_onCameraControllerChanged);
    super.dispose();
  }

  /// Activa la vista previa de la cámara.
  /// 
  /// Si hay cámara disponible, cambia a mostrar la vista previa.
  /// Si no hay cámara, muestra un mensaje de error.
  void _activateCamera() {
    if (!mounted) {
      return;
    }
    if (widget.cameraController == null) {
      // Si no hay cámara disponible, mostrar el error en lugar de la vista previa.
      setState(() {
        _showCameraPreview = true;
        _cameraLoadFailed = true;
      });
      return;
    }
    // Cuando la cámara existe, cambiar del placeholder a la preview real.
    setState(() {
      _showCameraPreview = true;
      _cameraLoadFailed = false;
    });
  }

  Future<void> _captureAndExtractText() async {
    final strings = AppStrings.of(context);
    final cameraController = widget.cameraController;
    if (cameraController == null) {
      return;
    }

    try {
      setState(() {
        _isProcessing = true;
      });

      final image = await cameraController.takePicture();
      final extractedText = await _imageTextExtractor.extractTextFromImage(image.path);

      if (!mounted) return;

      // Mostrar notificación breve en vez de diálogo
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Texto capturado'), duration: Duration(seconds: 2)),
        );
      }

      // Pequeña espera para que el usuario perciba la notificación
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pop(context, extractedText);
      }
    } catch (e) {
      if (!mounted) return;
      // Mostrar error como Snackbar en lugar de diálogo
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), duration: const Duration(seconds: 4)),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.couldNotOpenCamera)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF2F8F2),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.lensMode,
              style: const TextStyle(
                color: LectumColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              strings.lensCapture,
              style: const TextStyle(color: LectumColors.muted, fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: const Color(0x1A7E9A83),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2EBDD)),
        ),
      ),
      body: LectumGradientBackground(
        child: Container(
          color: const Color(0x1AB7D7B9),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _activateCamera,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: _showCameraPreview
                          ? (widget.cameraController == null
                              ? Center(
                                  key: const ValueKey('camera-unsupported'),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.videocam_off_outlined,
                                          size: 42, color: LectumColors.muted),
                                      const SizedBox(height: 10),
                                      Text(
                                        strings.cameraUnavailable,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: LectumColors.text),
                                      ),
                                      const SizedBox(height: 8),
                                      FilledButton(
                                        onPressed: () {
                                          setState(() {
                                            _showCameraPreview = false;
                                          });
                                        },
                                        child: Text(strings.back),
                                      ),
                                    ],
                                  ),
                                )
                              : widget.cameraController!.value.isInitialized
                                  ? CameraPreview(widget.cameraController!)
                                  : widget.cameraController!.value.hasError ||
                                          _cameraLoadFailed
                                      ? Center(
                                          key: const ValueKey('camera-error'),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                  Icons.videocam_off_outlined,
                                                  size: 42,
                                                  color: LectumColors.muted),
                                              const SizedBox(height: 10),
                                              Text(
                                                strings.couldNotOpenCamera,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    color: LectumColors.text),
                                              ),
                                              const SizedBox(height: 8),
                                              FilledButton(
                                                onPressed: () {
                                                  setState(() {
                                                    _showCameraPreview = false;
                                                  });
                                                },
                                                child: Text(strings.back),
                                              ),
                                            ],
                                          ),
                                        )
                                      : const Center(
                                          key: ValueKey('camera-loading'),
                                          child: CircularProgressIndicator(),
                                        ))
                          : Container(
                              key: const ValueKey('camera-placeholder'),
                              decoration: BoxDecoration(
                                gradient: lectumPanelGradient,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFD9E5D8),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF9BB19A)
                                        .withValues(alpha: 0.18),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  width: 280,
                                  height: 380,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    border: Border.all(
                                      color: LectumColors.mint,
                                      width: 3,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.camera_alt_outlined,
                                        size: 52,
                                        color: LectumColors.muted,
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        strings.placeDocument,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: LectumColors.text,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20),
                                        child: Text(
                                          strings.ensureClear,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                              color: LectumColors.muted),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFAF3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE3D7C2),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB4A798).withValues(alpha: 0.14),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.tipsBetterCapture,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: LectumColors.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('• ${strings.goodLighting}'),
                      Text('• ${strings.flatNoShadows}'),
                      Text('• ${strings.focusText}'),
                      Text('• ${strings.avoidReflections}'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: LectumColors.mint,
                      foregroundColor: const Color(0xFF21483D),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isProcessing ? null : _captureAndExtractText,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(
                      _isProcessing ? 'Procesando...' : strings.captureTextButton,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
