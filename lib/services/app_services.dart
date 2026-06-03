import 'auth_service.dart';
import 'docs_service.dart';

/// Instancia global del servicio de autenticación.
/// 
/// Se utiliza en toda la aplicación para:
/// - Iniciar y cerrar sesión
/// - Validar credenciales
/// - Sincronizar usuarios con Firestore
/// - Recuperar datos de usuarios autenticados
const auth = AuthService();

/// Instancia global del servicio de documentos.
/// 
/// Se utiliza en toda la aplicación para:
/// - Cargar documentos guardados del usuario
/// - Guardar nuevos documentos
/// - Actualizar o eliminar documentos existentes
const docs = DocsService();
