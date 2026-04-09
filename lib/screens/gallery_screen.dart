import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:location/location.dart';
import 'package:video_player/video_player.dart';

import '../models/media_item.dart';
import '../services/local_store.dart';
import 'media_viewer_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final ImagePicker _picker = ImagePicker();
  final Location _location = Location();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LocalStore.instance,
      builder: (context, _) {
        final items = LocalStore.instance.getMediaItems();
        return Scaffold(
          appBar: AppBar(title: const Text('Галерея')),
          body: items.isEmpty
              ? const Center(child: Text('Пока нет фото или видео'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MediaViewerScreen(
                              items: items,
                              initialIndex: index,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Card(
                          clipBehavior: Clip.hardEdge,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 280,
                                width: double.infinity,
                                child: item.type == MediaType.photo
                                    ? Image.file(
                                        File(item.path),
                                        fit: BoxFit.cover,
                                      )
                                    : _InlineVideoPreview(path: item.path),
                              ),
                              if (item.latitude != null && item.longitude != null)
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    'Геопозиция: ${item.latitude!.toStringAsFixed(5)}, '
                                    '${item.longitude!.toStringAsFixed(5)}',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton(
                heroTag: 'photo',
                onPressed: _addPhoto,
                child: const Icon(Icons.photo),
              ),
              const SizedBox(height: 10),
              FloatingActionButton(
                heroTag: 'video',
                onPressed: _addVideo,
                child: const Icon(Icons.videocam),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _addPhoto() async {
    final photo = await _picker.pickImage(source: ImageSource.gallery);
    if (photo == null) return;

    final coordinates = await _tryGetLocation();
    final item = MediaItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      path: photo.path,
      isLocalFile: true,
      type: MediaType.photo,
      createdAt: DateTime.now(),
      latitude: coordinates?.$1,
      longitude: coordinates?.$2,
    );
    await LocalStore.instance.addMediaItem(item);
  }

  Future<void> _addVideo() async {
    final video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video == null) return;

    final item = MediaItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      path: video.path,
      isLocalFile: true,
      type: MediaType.video,
      createdAt: DateTime.now(),
    );
    await LocalStore.instance.addMediaItem(item);
  }

  Future<(double, double)?> _tryGetLocation() async {
    final serviceEnabled = await _location.serviceEnabled() ||
        await _location.requestService();
    if (!serviceEnabled) return null;

    var permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
    }
    if (permission != PermissionStatus.granted &&
        permission != PermissionStatus.grantedLimited) {
      return null;
    }

    final data = await _location.getLocation();
    if (data.latitude == null || data.longitude == null) return null;
    return (data.latitude!, data.longitude!);
  }
}

class _InlineVideoPreview extends StatefulWidget {
  const _InlineVideoPreview({required this.path});

  final String path;

  @override
  State<_InlineVideoPreview> createState() => _InlineVideoPreviewState();
}

class _InlineVideoPreviewState extends State<_InlineVideoPreview> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.path));
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        Expanded(
          child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
        ),
        VideoProgressIndicator(_controller, allowScrubbing: true),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: () async {
                final pos = await _controller.position ?? Duration.zero;
                await _controller.seekTo(pos - const Duration(seconds: 10));
              },
              icon: const Icon(Icons.replay_10),
            ),
            IconButton(
              onPressed: () {
                if (_controller.value.isPlaying) {
                  _controller.pause();
                } else {
                  _controller.play();
                }
                setState(() {});
              },
              icon: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            ),
            IconButton(
              onPressed: () async {
                final pos = await _controller.position ?? Duration.zero;
                await _controller.seekTo(pos + const Duration(seconds: 10));
              },
              icon: const Icon(Icons.forward_10),
            ),
          ],
        ),
      ],
    );
  }
}
