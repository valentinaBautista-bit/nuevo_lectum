import 'package:flutter/material.dart';

import '../core/lectum_theme.dart';
import '../l10n/app_strings.dart';
import '../models/app_user.dart';
import '../models/saved_doc.dart';
import '../services/app_services.dart';
import 'editor_screen.dart';

/// Pantalla que muestra los documentos guardados del usuario.
/// 
/// Permite al usuario:
/// - Ver todos los documentos guardados en orden cronológico
/// - Abrir un documento para editarlo de nuevo
/// - Eliminar documentos con confirmación
/// - Navegar fácilmente entre documentos
/// 
/// Cada documento muestra su título, fecha de creación y opciones de acción.
class SavedFoldersScreen extends StatefulWidget {
  const SavedFoldersScreen({
    required this.docs,
    required this.selectedFileName,
    required this.user,
    super.key,
  });

  /// Lista de documentos guardados del usuario
  final List<SavedDoc> docs;
  
  /// Nombre del archivo seleccionado actualmente (si existe)
  final String? selectedFileName;
  
  /// Usuario dueño de los documentos
  final AppUser user;

  @override
  State<SavedFoldersScreen> createState() => _SavedFoldersScreenState();
}

class _SavedFoldersScreenState extends State<SavedFoldersScreen> {
  /// Copia local de documentos (se actualiza cuando se elimina alguno)
  late List<SavedDoc> _savedDocs;

  @override
  void initState() {
    super.initState();
    _savedDocs = List<SavedDoc>.from(widget.docs);
  }

  /// Elimina un documento con confirmación.
  /// 
  /// Muestra un diálogo pidiendo confirmación al usuario antes de eliminar.
  /// Si confirma, elimina de Firestore y actualiza la lista local.
  Future<void> _deleteDoc(SavedDoc doc) async {
    final strings = AppStrings.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteDocument),
        content: Text(strings.confirmDeleteDoc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD46A6A),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );

    if (shouldDelete != true) {
      return;
    }

    // Eliminar primero en Firestore y luego quitarlo de la lista visible.
    await docs.deleteDoc(widget.user.email, doc);
    if (!mounted) {
      return;
    }
    setState(() {
      _savedDocs.removeWhere(
        (item) =>
            item.createdAt.toIso8601String() == doc.createdAt.toIso8601String(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.documentDeleted)),
    );
  }

  /// Abre un documento en el editor.
  /// 
  /// Navega a EditorScreen con el contenido del documento para editar.
  Future<void> _openDocEditor(SavedDoc doc) async {
    // Abrir el editor con el contenido guardado y esperar a que vuelva.
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EditorScreen(
          user: widget.user,
          initialText: doc.content,
          existingDoc: doc,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    // Recargar la lista tras posibles cambios hechos en el editor.
    final refreshed = await docs.loadDocs(widget.user.email);
    if (!mounted) {
      return;
    }
    setState(() {
      _savedDocs = refreshed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: LectumColors.bg,
      appBar: AppBar(
        title: Text(
          strings.savedFolders,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: LectumColors.text,
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: LectumColors.bg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFCF9F3), Color(0xFFFAF6F0), Color(0xFFFEFBF6)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (widget.selectedFileName != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB3A799).withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F3F1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.upload_file_outlined,
                        size: 20,
                        color: LectumColors.mint,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${strings.latestFileLabel} ${widget.selectedFileName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: LectumColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_savedDocs.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB3A799).withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F3F1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_stories_outlined,
                        size: 20,
                        color: LectumColors.muted,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        strings.yourFoldersAppearHere,
                        style: const TextStyle(
                          color: LectumColors.muted,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._savedDocs.map(
                (doc) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FolderCard(
                    title: doc.title,
                    subtitle: strings.isEnglish
                        ? '${doc.createdAt.day}/${doc.createdAt.month}/${doc.createdAt.year} · ${doc.content.length} characters'
                        : '${doc.createdAt.day}/${doc.createdAt.month}/${doc.createdAt.year} · ${doc.content.length} caracteres',
                    tooltip: strings.deleteDocument,
                    onTap: () => _openDocEditor(doc),
                    onDelete: () => _deleteDoc(doc),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FolderCard extends StatelessWidget {
  /// Tarjeta reutilizable para representar un documento guardado.
  const FolderCard({
    required this.title,
    required this.subtitle,
    required this.tooltip,
    required this.onTap,
    this.onDelete,
    super.key,
  });

  final String title;
  final String subtitle;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.white.withValues(alpha: 0.94),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB3A799).withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFFA89582).withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.auto_stories_outlined,
                    color: LectumColors.mint,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: LectumColors.text,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: LectumColors.muted,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onDelete != null)
                      IconButton(
                        tooltip: tooltip,
                        onPressed: onDelete,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFB89B99),
                        ),
                      ),
                    const Icon(Icons.chevron_right, color: LectumColors.muted),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
