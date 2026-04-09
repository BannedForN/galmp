import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/music_track.dart';
import '../services/local_store.dart';

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  final AudioPlayer _player = AudioPlayer();
  String? _currentTrackId;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LocalStore.instance,
      builder: (context, _) {
        final tracks = LocalStore.instance.getMusicTracks();
        return Scaffold(
          appBar: AppBar(title: const Text('Музыка')),
          body: tracks.isEmpty
              ? const Center(child: Text('Добавьте первый аудиофайл или URL'))
              : ListView.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return ListTile(
                      title: Text(track.title),
                      subtitle: Text(track.source),
                      trailing: StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          final isCurrent = _currentTrackId == track.id;
                          final icon = (playing && isCurrent)
                              ? Icons.pause_circle
                              : Icons.play_circle;
                          return IconButton(
                            icon: Icon(icon),
                            onPressed: () => _toggleTrack(track),
                          );
                        },
                      ),
                      onTap: () => _toggleTrack(track),
                    );
                  },
                ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton(
                heroTag: 'pick_audio',
                onPressed: _pickAudioFile,
                child: const Icon(Icons.upload_file),
              ),
              const SizedBox(height: 10),
              FloatingActionButton(
                heroTag: 'url_audio',
                onPressed: _addUrlAudio,
                child: const Icon(Icons.link),
              ),
            ],
          ),
          bottomNavigationBar: _NowPlayingBar(player: _player),
        );
      },
    );
  }

  Future<void> _pickAudioFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    final filePath = result?.files.single.path;
    if (filePath == null) return;

    final title = result!.files.single.name;
    final track = MusicTrack(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      source: filePath,
      isLocalFile: true,
      title: title,
      createdAt: DateTime.now(),
    );
    await LocalStore.instance.addMusicTrack(track);
  }

  Future<void> _addUrlAudio() async {
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить URL аудио'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'https://...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (url == null || url.isEmpty) return;
    final track = MusicTrack(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      source: url,
      isLocalFile: false,
      title: Uri.tryParse(url)?.pathSegments.last.isNotEmpty == true
          ? Uri.parse(url).pathSegments.last
          : 'URL Track',
      createdAt: DateTime.now(),
    );
    await LocalStore.instance.addMusicTrack(track);
  }

  Future<void> _toggleTrack(MusicTrack track) async {
    final isCurrent = _currentTrackId == track.id;
    final isPlaying = _player.playing;

    if (isCurrent && isPlaying) {
      await _player.pause();
      setState(() {});
      return;
    }

    if (!isCurrent) {
      if (track.isLocalFile) {
        await _player.setFilePath(File(track.source).path);
      } else {
        await _player.setUrl(track.source);
      }
      _currentTrackId = track.id;
    }
    await _player.play();
    setState(() {});
  }
}

class _NowPlayingBar extends StatelessWidget {
  const _NowPlayingBar({required this.player});

  final AudioPlayer player;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, posSnapshot) {
            final position = posSnapshot.data ?? Duration.zero;
            final duration = player.duration ?? Duration.zero;
            final max = duration.inMilliseconds == 0
                ? 1.0
                : duration.inMilliseconds.toDouble();
            final value =
                position.inMilliseconds.toDouble().clamp(0.0, max).toDouble();

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Slider(
                  value: value,
                  max: max,
                  onChanged: (newValue) {
                    player.seek(Duration(milliseconds: newValue.round()));
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(position)),
                    Text(_fmt(duration)),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}
