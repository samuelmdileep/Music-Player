import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/song_model.dart';

// Defines the three modes of playback for your UI button
enum PlaybackMode { sequence, repeatOne, shuffle }

class PlayerProvider extends ChangeNotifier {
  // 1. Hardware Equalizer & Audio Player Setup
  final AndroidEqualizer _equalizer = AndroidEqualizer();
  late final AudioPlayer _player;

  // --- Favorites State ---
  final Set<String> _favorites = {};
  Set<String> get favorites => _favorites;
  bool isFavorite(String id) => _favorites.contains(id);

  void toggleFavorite(String id) {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    notifyListeners();
  }

  // --- Sleep Timer & Stop After Current State ---
  Timer? _sleepTimer;
  bool _stopAfterCurrent = false; 
  Duration? _activeTimerDuration; 

  bool get isTimerActive => _sleepTimer != null && _sleepTimer!.isActive;
  bool get stopAfterCurrent => _stopAfterCurrent;
  Duration? get activeTimerDuration => _activeTimerDuration; 

  void startSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    _stopAfterCurrent = false; 
    _activeTimerDuration = duration; 
    
    _sleepTimer = Timer(duration, () {
      pause(); 
      _sleepTimer = null;
      _activeTimerDuration = null; 
      notifyListeners();
    });
    notifyListeners();
  }

  void setStopAfterCurrent() {
    _sleepTimer?.cancel(); 
    _sleepTimer = null;
    _stopAfterCurrent = true;
    _activeTimerDuration = null; 
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _stopAfterCurrent = false;
    _activeTimerDuration = null; 
    notifyListeners();
  }

  // --- Queue & Playlist State ---
  List<SongModel> _queue = [];
  int _currentIndex = 0;
  PlaybackMode _playbackMode = PlaybackMode.sequence;

  // Playback State
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  // VLC-Style Controls State
  double _playbackSpeed = 1.0;
  double _pitch = 1.0;

  // Equalizer Parameters
  AndroidEqualizerParameters? _eqParams;

  // Getters for the UI
  List<SongModel> get queue => _queue;
  SongModel? get currentTrack => _queue.isNotEmpty && _currentIndex < _queue.length ? _queue[_currentIndex] : null;
  bool get isPlaying => _isPlaying;
  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  double get playbackSpeed => _playbackSpeed;
  double get pitch => _pitch;
  
  PlaybackMode get playbackMode => _playbackMode;
  bool get isEqEnabled => _equalizer.enabled;
  AndroidEqualizerParameters? get eqParams => _eqParams;

  PlayerProvider() {
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [
          _equalizer, 
        ],
      ),
    );
    _initPlayer();
  }

  void _initPlayer() async {
    // 1. Listen to play/pause state changes
    _player.playingStream.listen((playing) {
      _isPlaying = playing;
      notifyListeners();
    });

    // 2. Listen to real-time position changes (for your UI slider)
    _player.positionStream.listen((position) {
      _currentPosition = position;
      notifyListeners();
    });

    // 3. Listen to total duration of the current track
    _player.durationStream.listen((duration) {
      _totalDuration = duration ?? Duration.zero;
      notifyListeners();
    });

    // 4. Listen to track changes (auto-advancing to the next song)
    _player.currentIndexStream.listen((index) {
      if (index != null && index != _currentIndex) {
        _currentIndex = index;
        notifyListeners();
        
        // Handle "Stop After Current" logic safely inside a playlist
        if (_stopAfterCurrent) {
          pause();
          _stopAfterCurrent = false;
          // Step back to the song that just finished so the UI doesn't jump forward
          seek(Duration.zero, index: _currentIndex - 1); 
        }
      }
    });

    // Initialize Hardware Equalizer
    try {
      _eqParams = await _equalizer.parameters;
      notifyListeners();
    } catch (e) {
      debugPrint("Equalizer not supported on this device: $e");
    }
  }

  // ==========================================
  // QUEUE & LOCK SCREEN INTEGRATION
  // ==========================================

 Future<void> setQueue(List<SongModel> songs, int startIndex) async {
    _queue = songs;
    _currentIndex = startIndex;
    
    final audioSources = songs.map((song) {
      return AudioSource.uri(
        Uri.parse(song.uri),
        tag: MediaItem(
          id: song.id,
          title: song.title,
          artist: song.artist,
          album: song.album,
          duration: song.duration, 
          
          // 👇 CHANGED: Tell the lock screen to use your custom neon background!
          artUri: Uri.parse('asset:///assets/default_bg.png'),
        ),
      );
    }).toList();

    final playlist = ConcatenatingAudioSource(children: audioSources);

    await _player.setAudioSource(
      playlist,
      initialIndex: startIndex,
      initialPosition: Duration.zero,
    );

    play();
  }
  // ==========================================
  // PLAYBACK CONTROLS
  // ==========================================

  Future<void> play() async => await _player.play();
  Future<void> pause() async => await _player.pause();
  Future<void> togglePlayPause() async => _isPlaying ? await pause() : await play();
  
  // Seek supports both position and skipping index
  Future<void> seek(Duration position, {int? index}) async {
    await _player.seek(position, index: index);
  }

  void skipNext() {
    if (_player.hasNext) {
      _player.seekToNext();
    }
  }

  void skipPrevious() {
    // If the song is past 3 seconds, restart it. Otherwise, go to the previous song.
    if (_currentPosition.inSeconds > 3) {
      seek(Duration.zero);
    } else if (_player.hasPrevious) {
      _player.seekToPrevious();
    }
  }

  // ==========================================
  // SHUFFLE & LOOP LOGIC (Synced with Native OS)
  // ==========================================

  void togglePlaybackMode() async {
    if (_playbackMode == PlaybackMode.sequence) {
      _playbackMode = PlaybackMode.repeatOne;
      await _player.setLoopMode(LoopMode.one);
      await _player.setShuffleModeEnabled(false);

    } else if (_playbackMode == PlaybackMode.repeatOne) {
      _playbackMode = PlaybackMode.shuffle;
      await _player.setLoopMode(LoopMode.all);
      await _player.setShuffleModeEnabled(true);

    } else {
      _playbackMode = PlaybackMode.sequence;
      await _player.setLoopMode(LoopMode.off);
      await _player.setShuffleModeEnabled(false);
    }
    notifyListeners();
  }

  // ==========================================
  // ADVANCED AUDIO CONTROLS (VLC Style)
  // ==========================================

  Future<void> setSpeed(double speed) async {
    _playbackSpeed = speed;
    await _player.setSpeed(speed);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch;
    await _player.setPitch(pitch);
    notifyListeners();
  }

  // ==========================================
  // EQUALIZER CONTROLS
  // ==========================================
  
  Future<void> toggleEqualizer(bool enable) async {
    await _equalizer.setEnabled(enable);
    notifyListeners();
  }

  Future<void> setEqBand(int bandIndex, double gain) async {
    if (_eqParams != null && bandIndex < _eqParams!.bands.length) {
      await _eqParams!.bands[bandIndex].setGain(gain);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _player.dispose(); 
    super.dispose();
  }
}