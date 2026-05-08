import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../screens/saved_screen.dart';
import '../screens/status_preview_screen.dart';
import '../services/save_service.dart';
import '../services/status_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/permission_view.dart';
import '../widgets/status_grid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SaveService _saveService = SaveService();
  List<FileSystemEntity> imageStatuses = [];
  List<FileSystemEntity> videoStatuses = [];
  bool isLoading = true;
  bool permissionDenied = false;

  @override
  void initState() {
    super.initState();
    loadStatuses();
  }

  Future<void> loadStatuses() async {
    setState(() {
      isLoading = true;
      permissionDenied = false;
    });

    final granted = await requestPermission();
    if (!granted) {
      setState(() {
        isLoading = false;
        permissionDenied = true;
      });
      return;
    }

    final data = await StatusService().getStatuses();
    if (!mounted) return;

    final filtered = data.where((file) {
      final path = file.path.toLowerCase();
      return path.endsWith('.jpg') || path.endsWith('.jpeg') || path.endsWith('.png') || path.endsWith('.mp4');
    }).toList();

    setState(() {
      imageStatuses = filtered.where((file) {
        final path = file.path.toLowerCase();
        return path.endsWith('.jpg') || path.endsWith('.jpeg') || path.endsWith('.png');
      }).toList();
      videoStatuses = filtered.where((file) => file.path.toLowerCase().endsWith('.mp4')).toList();
      isLoading = false;
    });
  }

  Future<void> saveStatus(File file) async {
    try {
      await _saveService.saveStatus(file);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved successfully in gallery')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $error')),
      );
    }
  }

  void openSavedScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SavedScreen()),
    );
  }

  void openStatusPreview(List<FileSystemEntity> source, int index) {
    final files = source.map((entity) => File(entity.path)).toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatusPreviewScreen(
          files: files,
          initialIndex: index,
          onSave: saveStatus,
        ),
      ),
    );
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final storage = await Permission.storage.request();
      if (storage.isGranted) return true;

      final manage = await Permission.manageExternalStorage.request();
      return manage.isGranted;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: AppDrawer(
          imageCount: imageStatuses.length,
          videoCount: videoStatuses.length,
          onRefresh: loadStatuses,
          onOpenSaved: openSavedScreen,
        ),
        appBar: AppBar(
          title: const Text('Status Saver'),
          actions: [
            IconButton(
              onPressed: loadStatuses,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Images'),
              Tab(text: 'Videos'),
            ],
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : permissionDenied
                ? PermissionView(onRetry: loadStatuses)
                : TabBarView(
                    children: [
                      StatusGrid(
                        statuses: imageStatuses,
                        onOpen: (index) => openStatusPreview(imageStatuses, index),
                        onSave: saveStatus,
                        isVideoGrid: false,
                        onRefresh: loadStatuses,
                      ),
                      StatusGrid(
                        statuses: videoStatuses,
                        onOpen: (index) => openStatusPreview(videoStatuses, index),
                        onSave: saveStatus,
                        isVideoGrid: true,
                        onRefresh: loadStatuses,
                      ),
                    ],
                  ),
      ),
    );
  }
}