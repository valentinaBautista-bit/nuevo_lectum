// Selector de implementación según la plataforma.
// En web no debemos importar `dart:ffi` ni `tflite_flutter` (no son compatibles),
// por eso hacemos una importación condicional de la implementación correcta.
export 'tflite_service_io.dart' if (dart.library.html) 'tflite_service_web.dart';
