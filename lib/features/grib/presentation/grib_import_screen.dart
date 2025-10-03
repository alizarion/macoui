import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:drift/drift.dart' as drift;
import 'package:maritime_nav_poc/core/database/database.dart';
import 'package:maritime_nav_poc/core/providers/providers.dart';
import 'package:maritime_nav_poc/features/grib/domain/grib_parser.dart';

/// Provider for GRIB files
final gribFilesProvider = FutureProvider<List<GribFile>>((ref) async {
  final database = ref.watch(databaseProvider);
  return database.getAllGribFiles();
});

class GribImportScreen extends ConsumerStatefulWidget {
  const GribImportScreen({super.key});

  @override
  ConsumerState<GribImportScreen> createState() => _GribImportScreenState();
}

class _GribImportScreenState extends ConsumerState<GribImportScreen> {
  final GribParser _parser = GribParser();
  bool _isImporting = false;

  @override
  Widget build(BuildContext context) {
    final gribFilesAsync = ref.watch(gribFilesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('GRIB Files'),
      ),
      body: gribFilesAsync.when(
        data: (files) => _buildFilesList(files),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isImporting ? null : _importGribFile,
        child: const Icon(Icons.file_upload),
      ),
    );
  }

  Widget _buildFilesList(List<GribFile> files) {
    if (files.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No GRIB files imported',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Tap + to import a GRIB file',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: const Icon(Icons.cloud, size: 40),
            title: Text(file.filename),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Imported: ${_formatDate(file.importDate)}'),
                if (file.validTime != null)
                  Text('Valid: ${_formatDate(file.validTime!)}'),
                if (file.parameters != null)
                  Text('Parameters: ${file.parameters}'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility),
                  onPressed: () => _visualizeGrib(file),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _confirmDelete(file),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _importGribFile() async {
    setState(() => _isImporting = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['grib', 'grib2', 'grb', 'grb2'],
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _isImporting = false);
        return;
      }

      final pickedFile = result.files.first;
      if (pickedFile.path == null) {
        throw Exception('Invalid file path');
      }

      final sourceFile = File(pickedFile.path!);

      // Parse GRIB file
      final gribData = await _parser.parseFile(sourceFile);

      if (gribData == null || !gribData.isValid) {
        throw Exception('Invalid GRIB file');
      }

      // Copy to app directory
      final appDir = await getApplicationDocumentsDirectory();
      final gribDir = Directory(p.join(appDir.path, 'grib', 'downloaded_files'));
      await gribDir.create(recursive: true);

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final newFileName = '${timestamp}_${pickedFile.name}';
      final destFile = File(p.join(gribDir.path, newFileName));
      await sourceFile.copy(destFile.path);

      // Save to database
      final database = ref.read(databaseProvider);
      await database.insertGribFile(
        GribFilesCompanion(
          filename: drift.Value(pickedFile.name),
          path: drift.Value(destFile.path),
          importDate: drift.Value(DateTime.now()),
          validTime: drift.Value(gribData.validTime),
          parameters: drift.Value(gribData.parameters.join(', ')),
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GRIB file imported successfully')),
        );
        ref.invalidate(gribFilesProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  void _visualizeGrib(GribFile file) {
    // For POC, show a simple dialog
    // In production, this would navigate to a map overlay screen
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('GRIB Visualization'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${file.filename}'),
            const SizedBox(height: 8),
            const Text(
              'GRIB visualization on map is a placeholder for this POC.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            const Text('Features to implement:'),
            const Text('• Wind arrows overlay'),
            const Text('• Pressure contours'),
            const Text('• Wave height visualization'),
            const Text('• Time slider for forecasts'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(GribFile file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete GRIB File'),
        content: Text('Are you sure you want to delete "${file.filename}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteGribFile(file);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteGribFile(GribFile file) async {
    try {
      // Delete file from filesystem
      final fileToDelete = File(file.path);
      if (await fileToDelete.exists()) {
        await fileToDelete.delete();
      }

      // Delete from database
      final database = ref.read(databaseProvider);
      await database.deleteGribFile(file.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GRIB file deleted successfully')),
        );
        ref.invalidate(gribFilesProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete file: $e')),
        );
      }
    }
  }
}
