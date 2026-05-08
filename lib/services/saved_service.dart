import 'dart:io';

class SavedService {
  static const String _savedDirPath = '/storage/emulated/0/Download/StatusSaver';

  Future<Directory> ensureSavedDirectory() async {
    final dir = Directory(_savedDirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<FileSystemEntity>> getSavedStatuses() async {
    final dir = await ensureSavedDirectory();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((entity) {
          final path = entity.path.toLowerCase();
          return path.endsWith('.jpg') ||
              path.endsWith('.jpeg') ||
              path.endsWith('.png') ||
              path.endsWith('.mp4');
        })
        .toList();

    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files;
  }
}
