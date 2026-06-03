import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/saved_doc.dart';

/// Gestor de documentos guardados en Firestore.
/// 
/// Este servicio maneja toda la lógica de persistencia de documentos:
/// - Carga documentos del usuario desde Firestore
/// - Guarda nuevos documentos
/// - Actualiza documentos existentes
/// - Elimina documentos
/// 
/// Estructura en Firestore:
/// usuarios/{uid}/documentos/{docId}
class DocsService {
  const DocsService();

  /// Obtiene la referencia a la colección de documentos del usuario actual.
  /// 
  /// Cada usuario tiene su propia colección bajo /usuarios/{uid}/documentos
  /// para garantizar privacidad y separación de datos.
  /// 
  /// Lanza una excepción si no hay usuario autenticado.
  CollectionReference<Map<String, dynamic>> _userDocs() {
    // Cada usuario guarda sus documentos dentro de su propia colección.
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('No hay usuario autenticado');
    return FirebaseFirestore.instance
        .collection('usuarios')
        .doc(uid)
        .collection('documentos');
  }

  /// Carga todos los documentos guardados del usuario.
  /// 
  /// Los documentos se cargan ordenados por fecha de creación (más recientes primero).
  /// Si ocurre un error, retorna una lista vacía (graceful fallback).
  /// 
  /// Parámetros:
  /// - [email]: Correo del usuario (usado para auditoría, no para filtrado)
  /// 
  /// Retorna:
  /// - Lista de [SavedDoc] ordenados por fecha descendente
  Future<List<SavedDoc>> loadDocs(String email) async {
    try {
      // Traer los documentos más recientes primero.
      final snap =
          await _userDocs().orderBy('createdAt', descending: true).get();
      return snap.docs
          .map((d) => SavedDoc.fromJson(d.data()..['firestoreId'] = d.id))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Guarda un nuevo documento en Firestore.
  /// 
  /// Se almacena bajo la colección del usuario con un ID auto-generado.
  /// 
  /// Parámetros:
  /// - [email]: Correo del usuario (usado para auditoría)
  /// - [doc]: El documento a guardar
  Future<void> saveDoc(String email, SavedDoc doc) async {
    // Guardar un documento nuevo como un registro independiente.
    await _userDocs().add(doc.toJson());
  }

  /// Elimina un documento guardado del usuario.
  /// 
  /// Busca el documento por fecha de creación (único) y lo elimina.
  /// 
  /// Parámetros:
  /// - [email]: Correo del usuario (usado para auditoría)
  /// - [doc]: El documento a eliminar
  Future<void> deleteDoc(String email, SavedDoc doc) async {
    // Buscar el documento por fecha de creación y borrarlo.
    final snap = await _userDocs().get();
    for (final d in snap.docs) {
      if (d.data()['createdAt'] == doc.createdAt.toIso8601String()) {
        await d.reference.delete();
        break;
      }
    }
  }

  /// Guarda o actualiza un documento.
  /// 
  /// Si el documento ya existe (se proporciona [existingDoc]), lo actualiza.
  /// Si no existe, crea uno nuevo.
  /// 
  /// Parámetros:
  /// - [email]: Correo del usuario (usado para auditoría)
  /// - [doc]: El documento con datos actualizados
  /// - [existingDoc]: El documento original (si es una actualización)
  Future<void> upsertDoc(String email, SavedDoc doc,
      {SavedDoc? existingDoc}) async {
    if (existingDoc != null) {
      // Si ya existía, actualizar ese registro en lugar de crear otro.
      final snap = await _userDocs().get();
      for (final d in snap.docs) {
        if (d.data()['createdAt'] == existingDoc.createdAt.toIso8601String()) {
          await d.reference.set(doc.toJson());
          return;
        }
      }
    }
    // Si no se encontró coincidencia, crear un documento nuevo.
    await _userDocs().add(doc.toJson());
  }
}
