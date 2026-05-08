import 'dart:io';

class StatusService {
  static const List<String> _possibleStatusPaths = <String>[
    '/storage/emulated/0/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/WhatsApp Business/Media/.Statuses',
    '/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
  ];

  Future<List<FileSystemEntity>> getStatuses() async {
    for (final path in _possibleStatusPaths) {
      final dir = Directory(path);
      if (await dir.exists()) {
        final files = dir.listSync();
        files.sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
        );
        return files;
      }
    }
    return [];
  }
}