import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../models/media_item.dart';
import '../models/music_track.dart';

class LocalStore extends ChangeNotifier {
  LocalStore._();

  static final LocalStore instance = LocalStore._();

  static const _mediaBoxName = 'media_box';
  static const _musicBoxName = 'music_box';

  late final Box _mediaBox;
  late final Box _musicBox;
  bool _isReady = false;

  bool get isReady => _isReady;

  Future<void> init() async {
    if (_isReady) return;
    final appDir = await getApplicationDocumentsDirectory();
    Hive.init(appDir.path);
    _mediaBox = await Hive.openBox(_mediaBoxName);
    _musicBox = await Hive.openBox(_musicBoxName);
    _isReady = true;
    notifyListeners();
  }

  List<MediaItem> getMediaItems() {
    final items = _mediaBox.values
        .map((e) => MediaItem.fromMap((e as Map).cast<dynamic, dynamic>()))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  List<MusicTrack> getMusicTracks() {
    final items = _musicBox.values
        .map((e) => MusicTrack.fromMap((e as Map).cast<dynamic, dynamic>()))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> addMediaItem(MediaItem item) async {
    await _mediaBox.put(item.id, item.toMap());
    notifyListeners();
  }

  Future<void> addMusicTrack(MusicTrack track) async {
    await _musicBox.put(track.id, track.toMap());
    notifyListeners();
  }
}
