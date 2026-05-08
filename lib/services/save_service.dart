import 'dart:io';

import 'package:gal/gal.dart';
import 'saved_service.dart';

class SaveService {
  static const String _albumName = 'StatusSaver';
  final SavedService _savedService = SavedService();

  Future<File> saveStatus(File file) async {
    final hasAccess = await Gal.requestAccess(toAlbum: true);
    if (!hasAccess) {
      throw const SaveException('Gallery permission denied');
    }

    final savedDir = await _savedService.ensureSavedDirectory();
    final ext = file.path.split('.').last;
    final savedFile = File(
      '${savedDir.path}/status_${DateTime.now().millisecondsSinceEpoch}.$ext',
    );
    await file.copy(savedFile.path);

    final path = file.path.toLowerCase();
    if (path.endsWith('.mp4')) {
      await Gal.putVideo(savedFile.path, album: _albumName);
      return savedFile;
    }

    await Gal.putImage(savedFile.path, album: _albumName);
    return savedFile;
  }
}

class SaveException implements Exception {
  const SaveException(this.message);

  final String message;

  @override
  String toString() => message;
}
