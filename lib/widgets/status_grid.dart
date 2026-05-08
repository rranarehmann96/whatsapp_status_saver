import 'dart:io';

import 'package:flutter/material.dart';
import 'video_thumbnail_view.dart';

class StatusGrid extends StatelessWidget {
  const StatusGrid({
    super.key,
    required this.statuses,
    required this.onOpen,
    required this.onSave,
    required this.isVideoGrid,
    required this.onRefresh,
  });

  final List<FileSystemEntity> statuses;
  final void Function(int index) onOpen;
  final Future<void> Function(File file) onSave;
  final bool isVideoGrid;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) {
      return Center(
        child: Text(isVideoGrid ? 'No video status found' : 'No image status found'),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: GridView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: statuses.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.72,
        ),
        itemBuilder: (context, index) {
          final file = File(statuses[index].path);
          final isVideo = file.path.toLowerCase().endsWith('.mp4');

          return InkWell(
            onTap: () => onOpen(index),
            borderRadius: BorderRadius.circular(10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (!isVideo)
                    Image.file(file, fit: BoxFit.cover)
                  else
                    VideoThumbnailView(videoPath: file.path),
                  if (isVideo)
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: Icon(Icons.play_circle_fill, size: 42, color: Colors.white),
                      ),
                    ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSave(file),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.download_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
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
}
