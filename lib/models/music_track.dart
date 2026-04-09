class MusicTrack {
  const MusicTrack({
    required this.id,
    required this.source,
    required this.isLocalFile,
    required this.title,
    required this.createdAt,
  });

  final String id;
  final String source;
  final bool isLocalFile;
  final String title;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'source': source,
      'isLocalFile': isLocalFile,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MusicTrack.fromMap(Map<dynamic, dynamic> map) {
    return MusicTrack(
      id: map['id'] as String,
      source: map['source'] as String,
      isLocalFile: map['isLocalFile'] as bool? ?? true,
      title: map['title'] as String? ?? 'Unknown track',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
