import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/status_preview_screen.dart';
import '../services/saved_service.dart';
import '../services/save_service.dart';
import '../widgets/video_thumbnail_view.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final SavedService _savedService = SavedService();
  final SaveService _saveService = SaveService();
  final TextEditingController _searchController = TextEditingController();

  List<FileSystemEntity> imageFiles = [];
  List<FileSystemEntity> videoFiles = [];
  final Set<String> selectedPaths = <String>{};
  bool isLoading = true;
  int activeTab = 0;
  String query = '';
  SavedSortOption sortOption = SavedSortOption.latestFirst;
  List<_TrashItem> lastDeletedBatch = [];

  bool get isSelectionMode => selectedPaths.isNotEmpty;

  @override
  void initState() {
    super.initState();
    loadSavedStatuses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadSavedStatuses() async {
    setState(() => isLoading = true);
    final all = await _savedService.getSavedStatuses();
    if (!mounted) return;

    setState(() {
      imageFiles = all.where((file) {
        final path = file.path.toLowerCase();
        return path.endsWith('.jpg') || path.endsWith('.jpeg') || path.endsWith('.png');
      }).toList();
      videoFiles = all.where((file) => file.path.toLowerCase().endsWith('.mp4')).toList();
      isLoading = false;
    });
  }

  Future<void> saveAgain(File file) async {
    try {
      await _saveService.saveStatus(file);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved again successfully')),
      );
      await loadSavedStatuses();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $error')),
      );
    }
  }

  Future<void> shareStatuses(List<File> files) async {
    if (files.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        files: files.map((file) => XFile(file.path)).toList(),
        text: 'Shared from Status Saver',
      ),
    );
  }

  Future<void> deleteStatuses(List<File> files) async {
    lastDeletedBatch = [];
    final trashDir = Directory('/storage/emulated/0/Download/StatusSaver/.trash');
    if (!await trashDir.exists()) {
      await trashDir.create(recursive: true);
    }

    for (final file in files) {
      if (await file.exists()) {
        final fileName = file.path.split('/').last;
        final tempPath = '${trashDir.path}/${DateTime.now().millisecondsSinceEpoch}_$fileName';
        final moved = await file.rename(tempPath);
        lastDeletedBatch.add(_TrashItem(originalPath: file.path, trashPath: moved.path));
      }
    }
  }

  Future<void> undoLastDelete() async {
    for (final item in lastDeletedBatch) {
      final tempFile = File(item.trashPath);
      if (!await tempFile.exists()) continue;
      final parent = Directory(item.originalPath.substring(0, item.originalPath.lastIndexOf('/')));
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      await tempFile.rename(item.originalPath);
    }
    lastDeletedBatch = [];
    if (!mounted) return;
    await loadSavedStatuses();
  }

  Future<void> confirmAndDeleteSelected() async {
    final selectedFiles = selectedPaths.map((path) => File(path)).toList();
    if (selectedFiles.isEmpty) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete selected files?'),
        content: Text('You selected ${selectedFiles.length} file(s).'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    await deleteStatuses(selectedFiles);
    if (!mounted) return;
    setState(() {
      selectedPaths.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Selected files deleted'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: undoLastDelete,
        ),
      ),
    );
    await loadSavedStatuses();
  }

  Future<void> shareSelected() async {
    final selectedFiles = selectedPaths.map((path) => File(path)).toList();
    await shareStatuses(selectedFiles);
  }

  void openPreview(List<FileSystemEntity> source, int index) {
    final files = source.map((item) => File(item.path)).toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatusPreviewScreen(
          files: files,
          initialIndex: index,
          onSave: saveAgain,
        ),
      ),
    );
  }

  List<FileSystemEntity> get currentFiles => activeTab == 0 ? imageFiles : videoFiles;

  List<FileSystemEntity> _sortList(
    List<FileSystemEntity> list,
    SavedSortOption option,
  ) {
    list.sort((a, b) {
      final aStat = File(a.path).statSync();
      final bStat = File(b.path).statSync();
      switch (option) {
        case SavedSortOption.latestFirst:
          return bStat.modified.compareTo(aStat.modified);
        case SavedSortOption.oldestFirst:
          return aStat.modified.compareTo(bStat.modified);
        case SavedSortOption.nameAsc:
          return a.path.split('/').last.compareTo(b.path.split('/').last);
        case SavedSortOption.nameDesc:
          return b.path.split('/').last.compareTo(a.path.split('/').last);
      }
    });
    return list;
  }

  void onItemTap(List<FileSystemEntity> source, int index) {
    final file = File(source[index].path);
    if (isSelectionMode) {
      toggleSelection(file.path);
      return;
    }
    openPreview(source, index);
  }

  void toggleSelection(String path) {
    setState(() {
      if (selectedPaths.contains(path)) {
        selectedPaths.remove(path);
      } else {
        selectedPaths.add(path);
      }
    });
  }

  Widget buildSavedGrid(List<FileSystemEntity> source, {required bool isVideoGrid}) {
    if (source.isEmpty) {
      return Center(
        child: Text(isVideoGrid ? 'No saved videos found' : 'No saved images found'),
      );
    }

    return RefreshIndicator(
      onRefresh: loadSavedStatuses,
      child: GridView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: source.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.72,
        ),
        itemBuilder: (context, index) {
          final file = File(source[index].path);
          final isVideo = file.path.toLowerCase().endsWith('.mp4');
          final isSelected = selectedPaths.contains(file.path);

          return GestureDetector(
            onTap: () => onItemTap(source, index),
            onLongPress: () => toggleSelection(file.path),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (isVideo)
                    VideoThumbnailView(videoPath: file.path)
                  else
                    Image.file(file, fit: BoxFit.cover),
                  if (isVideo)
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: Icon(Icons.play_circle_fill, color: Colors.white, size: 44),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: isSelected ? Colors.teal : Colors.black54,
                      child: Icon(
                        isSelected ? Icons.check : Icons.circle_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Row(
                      children: [
                        _actionIcon(
                          icon: Icons.ios_share_rounded,
                          onTap: () => shareStatuses([file]),
                        ),
                        const SizedBox(width: 6),
                        _actionIcon(
                          icon: Icons.delete_outline,
                          onTap: () async {
                            await deleteStatuses([file]);
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: const Text('File deleted'),
                                action: SnackBarAction(
                                  label: 'UNDO',
                                  onPressed: undoLastDelete,
                                ),
                              ),
                            );
                            await loadSavedStatuses();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _actionIcon({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isSelectionMode ? '${selectedPaths.length} selected' : 'Saved Statuses'),
          actions: [
            if (isSelectionMode) ...[
              IconButton(
                onPressed: shareSelected,
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: 'Share selected',
              ),
              IconButton(
                onPressed: confirmAndDeleteSelected,
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete selected',
              ),
              IconButton(
                onPressed: () => setState(() {
                  selectedPaths.clear();
                }),
                icon: const Icon(Icons.close),
                tooltip: 'Cancel selection',
              ),
            ] else
              IconButton(
                onPressed: () => setState(() {
                  selectedPaths
                    ..clear()
                    ..addAll(currentFiles.map((e) => e.path));
                }),
                icon: const Icon(Icons.select_all),
                tooltip: 'Select all',
              ),
            IconButton(
              onPressed: loadSavedStatuses,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            onTap: (index) {
              setState(() {
                activeTab = index;
                selectedPaths.clear();
              });
            },
            tabs: [
              const Tab(text: 'Saved Images'),
              const Tab(text: 'Saved Videos'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  
                  Expanded(
                    child: TabBarView(
                      children: [
                        buildSavedGrid(
                          _sortList(
                            imageFiles.where((e) {
                              final q = query.trim().toLowerCase();
                              if (q.isEmpty) return true;
                              return e.path.split('/').last.toLowerCase().contains(q);
                            }).toList(),
                            sortOption,
                          ),
                          isVideoGrid: false,
                        ),
                        buildSavedGrid(
                          _sortList(
                            videoFiles.where((e) {
                              final q = query.trim().toLowerCase();
                              if (q.isEmpty) return true;
                              return e.path.split('/').last.toLowerCase().contains(q);
                            }).toList(),
                            sortOption,
                          ),
                          isVideoGrid: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

enum SavedSortOption {
  latestFirst,
  oldestFirst,
  nameAsc,
  nameDesc,
}

extension SavedSortOptionLabel on SavedSortOption {
  String get label {
    switch (this) {
      case SavedSortOption.latestFirst:
        return 'Latest first';
      case SavedSortOption.oldestFirst:
        return 'Oldest first';
      case SavedSortOption.nameAsc:
        return 'Name A-Z';
      case SavedSortOption.nameDesc:
        return 'Name Z-A';
    }
  }
}

class _TrashItem {
  const _TrashItem({
    required this.originalPath,
    required this.trashPath,
  });

  final String originalPath;
  final String trashPath;
}
