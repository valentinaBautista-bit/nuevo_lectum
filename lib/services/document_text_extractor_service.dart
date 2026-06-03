import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

/// Extrae texto de varios formatos de documento.
/// 
/// Este servicio proporciona métodos para convertir archivos de diferentes
/// formatos a texto plano, permitiendo al usuario cargar y editar contenido
/// desde archivos ya existentes.
/// 
/// Formatos soportados:
/// - TXT: Archivos de texto plano (UTF-8 o Latin-1)
/// - PDF: Documentos PDF (requiere texto seleccionable)
/// - DOCX: Documentos Word (Office 2007+)
/// - DOC: Documentos Word clásicos (compatibilidad limitada)
class DocumentTextExtractorService {
  const DocumentTextExtractorService();

  /// Extrae texto de un archivo según su tipo.
  /// 
  /// Detecta el formato por la extensión del archivo y usa el extractor
  /// correspondiente.
  /// 
  /// Parámetros:
  /// - [filename]: Nombre del archivo (incluye extensión)
  /// - [bytes]: Contenido binario del archivo
  /// 
  /// Retorna:
  /// - Texto extraído limpio (sin espacios en blanco iniciales/finales)
  /// 
  /// Lanza:
  /// - Exception si el formato no es soportado
  Future<String> extractFromFile({
    required String filename,
    required Uint8List bytes,
  }) async {
    // Elegir el extractor según la extensión del archivo.
    final extension = filename.split('.').last.toLowerCase();

    switch (extension) {
      case 'txt':
        return _decodeText(bytes);
      case 'pdf':
        return _extractPdf(bytes);
      case 'docx':
        return _extractDocx(bytes);
      case 'doc':
        return _extractDoc(bytes);
      default:
        throw Exception('Unsupported file type: $extension');
    }
  }

  /// Decodifica texto de un archivo TXT.
  /// 
  /// Intenta decodificar como UTF-8 primero, y si falla, usa Latin-1.
  /// Esto maneja diferentes codificaciones de caracteres.
  String _decodeText(Uint8List bytes) {
    // Intentar UTF-8 primero y, si falla, usar Latin-1.
    try {
      return utf8.decode(bytes).trim();
    } catch (_) {
      return latin1.decode(bytes).trim();
    }
  }

  /// Extrae texto de un PDF.
  /// 
  /// Solo funciona con PDFs que contengan texto seleccionable.
  /// Para PDFs escaneados (imágenes), se recomienda usar OCR con la cámara.
  /// 
  /// Lanza una excepción descriptiva si el PDF no contiene texto extraíble.
  String _extractPdf(Uint8List bytes) {
    // Leer el texto embebido dentro del PDF.
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      final text = extractor.extractText().trim();
      if (text.isEmpty) {
        throw Exception(
          'Este PDF no tiene texto seleccionable. Si es un PDF escaneado, usa la cámara para convertirlo con OCR.',
        );
      }
      return text;
    } finally {
      document.dispose();
    }
  }

  /// Extrae texto de un DOCX (documento Word moderno).
  /// 
  /// DOCX es un archivo ZIP con múltiples archivos XML internos.
  /// Esta función lee el documento principal (document.xml) y extrae párrafos.
  String _extractDocx(Uint8List bytes) {
    // DOCX es un ZIP con XML internos; aquí leemos el documento principal.
    final archive = ZipDecoder().decodeBytes(bytes);
    final file = archive.findFile('word/document.xml');

    if (file == null) {
      throw Exception('Invalid DOCX file structure.');
    }

    final xmlDoc = XmlDocument.parse(utf8.decode(file.content as List<int>));
    final text = xmlDoc
        .findAllElements('w:p')
        .map((paragraph) => paragraph
            .findAllElements('w:t')
            .map((node) => node.innerText)
            .join())
        .where((paragraph) => paragraph.trim().isNotEmpty)
        .join('\n')
        .trim();

    if (text.isEmpty) {
      throw Exception('No readable text in DOCX file.');
    }

    return text;
  }

  /// Extrae texto de un DOC (documento Word clásico).
  /// 
  /// El formato DOC es binario complejo. Esta implementación hace una lectura
  /// simple extrayendo caracteres legibles. La compatibilidad es limitada
  /// y puede no funcionar con todos los documentos DOC.
  String _extractDoc(Uint8List bytes) {
    // DOC clásico: se hace una lectura simple de texto legible dentro del binario.
    final buffer = StringBuffer();
    bool inText = false;

    for (final byte in bytes) {
      if (byte >= 32 && byte <= 126) {
        buffer.writeCharCode(byte);
        inText = true;
      } else if ((byte == 10 || byte == 13) && inText) {
        buffer.write('\n');
        inText = false;
      }
    }

    final text = buffer.toString().trim();

    if (text.isEmpty) {
      throw Exception('No readable text in DOC file.');
    }

    return text;
  }
}
