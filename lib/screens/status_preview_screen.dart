import 'dart:io';

import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';
import '../widgets/video_thumbnail_view.dart';

class StatusPreviewScreen extends StatefulWidget {
  const StatusPreviewScreen({
    super.key,
    required this.files,
    required this.initialIndex,
    required this.onSave,
  });

  final List<File> files;
  final int initialIndex;
  final Future<void> Function(File file) onSave;

  @override
  State<StatusPreviewScreen> createState() => _StatusPreviewScreenState();
}

class _StatusPreviewScreenState extends State<StatusPreviewScreen> {
  VideoPlayerController? _controller;
  late final PageController _pageController;
  late int _currentIndex;
  int _controllerSession = 0;
  String? _videoError;

  File get _currentFile => widget.files[_currentIndex];
  bool get _isVideo => _currentFile.path.toLowerCase().endsWith('.mp4');

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _prepareCurrentMedia();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _controller?.removeListener(_onVideoTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isVideo ? 'Video Preview' : 'Image Preview'),
        actions: [
          IconButton(
            onPressed: () => widget.onSave(_currentFile),
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.files.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                  _videoError = null;
                });
                _prepareCurrentMedia();
              },
              itemBuilder: (context, index) {
                final file = widget.files[index];
                final isVideo = file.path.toLowerCase().endsWith('.mp4');
                if (isVideo) {
                  if (index != _currentIndex) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        VideoThumbnailView(
                          videoPath: file.path,
                          fit: BoxFit.contain,
                        ),
                        Container(color: Colors.black26),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill,
                            color: Colors.white,
                            size: 56,
                          ),
                        ),
                      ],
                    );
                  }
                  return Center(child: _buildVideoPlayer());
                }
                return PhotoView(
                  imageProvider: FileImage(file),
                  backgroundDecoration: const BoxDecoration(
                    color: Colors.transparent,
                  ),
                );
              },
            ),
          ),
          if (_isVideo && _controller?.value.isInitialized == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                60,
              ), // 👈 space for FAB
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VideoProgressIndicator(
                    _controller!,
                    allowScrubbing: true,
                    colors: VideoProgressColors(
                      playedColor: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(_controller!.value.position)),
                      Text(_formatDuration(_controller!.value.duration)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: _isVideo && _controller?.value.isInitialized == true
          ? FloatingActionButton(
              onPressed: () {
                final playing = _controller!.value.isPlaying;
                if (playing) {
                  _controller!.pause();
                } else {
                  _controller!.play();
                }
                setState(() {});
              },
              child: Icon(
                _controller!.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            )
          : null,
    );
  }

  Widget _buildVideoPlayer() {
    if (_videoError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 10),
            Text(_videoError!, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return const CircularProgressIndicator();
    }

    return GestureDetector(
      onTap: () {
        final isPlaying = _controller!.value.isPlaying;
        if (isPlaying) {
          _controller!.pause();
        } else {
          _controller!.play();
        }
        setState(() {});
      },
      child: AspectRatio(
        aspectRatio: _controller!.value.aspectRatio,
        child: VideoPlayer(_controller!),
      ),
    );
  }

  Future<void> _prepareCurrentMedia() async {
    _controller?.removeListener(_onVideoTick);
    await _controller?.dispose();
    _controller = null;
    _videoError = null;
    if (!_isVideo) {
      if (mounted) setState(() {});
      return;
    }

    try {
      final controller = VideoPlayerController.file(_currentFile);
      final session = ++_controllerSession;
      _controller = controller;
      await controller.initialize();
      if (session != _controllerSession || !mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onVideoTick);
      if (!mounted) return;
      await controller.play();
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _videoError = 'Unable to play this video. Try another status.';
      });
    }
  }

  void _onVideoTick() {
    if (mounted) setState(() {});
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }
}
