class SongModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String uri; // The actual file path or network URL
  final Duration duration;
  final String? artworkPath; // Nullable, as some local files lack album art

  const SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.uri,
    required this.duration,
    this.artworkPath,
  });

  // Factory constructor to easily map from third-party packages (like on_audio_query)
  // to your app's clean domain model.
  factory SongModel.fromDevice(Map<String, dynamic> deviceAudio) {
    return SongModel(
      id: deviceAudio['_id'].toString(),
      title: deviceAudio['title'] ?? 'Unknown Title',
      artist: deviceAudio['artist'] ?? 'Unknown Artist',
      album: deviceAudio['album'] ?? 'Unknown Album',
      uri: deviceAudio['_data'], // The absolute file path on the device
      duration: Duration(milliseconds: deviceAudio['duration'] ?? 0),
      // Artwork usually requires a separate query in local storage, 
      // but we prep the field here.
    );
  }

  // Convert to Map for JSON-based local storage (Playlists, History)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'uri': uri,
      'duration': duration.inMilliseconds,
      'artworkPath': artworkPath,
    };
  }

  // Create from JSON Map (Reading from local storage)
  factory SongModel.fromMap(Map<String, dynamic> map) {
    return SongModel(
      id: map['id'] ?? '',
      title: map['title'] ?? 'Unknown Title',
      artist: map['artist'] ?? 'Unknown Artist',
      album: map['album'] ?? 'Unknown Album',
      uri: map['uri'] ?? '',
      duration: Duration(milliseconds: map['duration'] ?? 0),
      artworkPath: map['artworkPath'],
    );
  }

  // A handy copyWith method for state immutability
  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? uri,
    Duration? duration,
    String? artworkPath,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      uri: uri ?? this.uri,
      duration: duration ?? this.duration,
      artworkPath: artworkPath ?? this.artworkPath,
    );
  }
}