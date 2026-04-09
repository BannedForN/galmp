enum MediaType { photo, video }

class MediaItem {
  const MediaItem({
    required this.id,
    required this.path,
    required this.isLocalFile,
    required this.type,
    required this.createdAt,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String path;
  final bool isLocalFile;
  final MediaType type;
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'path': path,
      'isLocalFile': isLocalFile,
      'type': type.name,
      'createdAt': createdAt.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory MediaItem.fromMap(Map<dynamic, dynamic> map) {
    return MediaItem(
      id: map['id'] as String,
      path: map['path'] as String,
      isLocalFile: map['isLocalFile'] as bool? ?? true,
      type: (map['type'] as String? ?? 'photo') == 'video'
          ? MediaType.video
          : MediaType.photo,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
