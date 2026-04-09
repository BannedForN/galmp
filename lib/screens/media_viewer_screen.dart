import 'dart:io';

import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';

import '../models/media_item.dart';

class MediaViewerScreen extends StatefulWidget {
  const MediaViewerScreen({
    super.key,
    required this.items,
    required this.initialIndex,
  });

  final List<MediaItem> items;
  final int initialIndex;

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Просмотр')),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          if (item.type == MediaType.photo) {
            return PhotoView(
              imageProvider: item.isLocalFile
                  ? FileImage(File(item.path))
                  : NetworkImage(item.path) as ImageProvider,
              backgroundDecoration:
                  BoxDecoration(color: Theme.of(context).colorScheme.surface),
            );
          }
          return _VideoViewer(path: item.path, isLocalFile: item.isLocalFile);
        },
      ),
    );
  }
}

class _VideoViewer extends StatefulWidget {
  const _VideoViewer({required this.path, required this.isLocalFile});

  final String path;
  final bool isLocalFile;

  @override
  State<_VideoViewer> createState() => _VideoViewerState();
}

class _VideoViewerState extends State<_VideoViewer> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.isLocalFile
        ? VideoPlayerController.file(File(widget.path))
        : VideoPlayerController.networkUrl(Uri.parse(widget.path));
    _controller!.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final ctrl = _controller!;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: ctrl.value.aspectRatio,
              child: VideoPlayer(ctrl),
            ),
          ),
        ),
        VideoProgressIndicator(
          ctrl,
          allowScrubbing: true,
          colors: VideoProgressColors(
            playedColor: Theme.of(context).colorScheme.primary,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.replay_10),
              onPressed: () async {
                final pos = await ctrl.position ?? Duration.zero;
                await ctrl.seekTo(pos - const Duration(seconds: 10));
              },
            ),
            IconButton(
              icon: Icon(
                ctrl.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
              onPressed: () {
                if (ctrl.value.isPlaying) {
                  ctrl.pause();
                } else {
                  ctrl.play();
                }
                setState(() {});
              },
            ),
            IconButton(
              icon: const Icon(Icons.forward_10),
              onPressed: () async {
                final pos = await ctrl.position ?? Duration.zero;
                await ctrl.seekTo(pos + const Duration(seconds: 10));
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
