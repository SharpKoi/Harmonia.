import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:audio_session/audio_session.dart';
import '../models/song.dart';
import '../models/play_queue.dart';
import '../utils/utils.dart';

import 'package:logger/logger.dart';


final logger = Logger();

class MusicPlayerService {
  static final MusicPlayerService _instance = MusicPlayerService._internal();
  factory MusicPlayerService() => _instance;
  MusicPlayerService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  final PlayQueue _playQueue = PlayQueue();

  late final AudioSession _audioSession;
  bool _isAudioSessionActive = false;

  // Track current song to avoid reloading same file
  Song? _currentLoadedSong;
  String? _currentLoadedPath;
  
  // Stream controllers for state management
  final StreamController<Song?> _currentSongController = StreamController<Song?>.broadcast();
  final StreamController<bool> _isPlayingController = StreamController<bool>.broadcast();
  final StreamController<Duration> _positionController = StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durationController = StreamController<Duration?>.broadcast();
  final StreamController<double> _volumeController = StreamController<double>.broadcast();
  final StreamController<PlayQueue> _queueController = StreamController<PlayQueue>.broadcast();

  // Getters
  PlayQueue get playQueue => _playQueue;
  Stream<Song?> get currentSongStream => _currentSongController.stream;
  Stream<bool> get isPlayingStream => _isPlayingController.stream;
  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<double> get volumeStream => _volumeController.stream;
  Stream<PlayQueue> get queueStream => _queueController.stream;

  Song? get currentSong => _playQueue.currentSong;
  bool get isPlaying => _audioPlayer.playing;
  Duration get position => _audioPlayer.position;
  Duration? get duration => _audioPlayer.duration;
  double get volume => _audioPlayer.volume;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Configure audio session
      _audioSession = await AudioSession.instance;
      await _audioSession.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          flags: AndroidAudioFlags.none,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ));

      // Listen to player state changes
      _audioPlayer.playerStateStream.listen(_onPlayerStateChanged);
      _audioPlayer.positionStream.listen(_onPositionChanged);
      _audioPlayer.durationStream.listen(_onDurationChanged);
      _audioPlayer.volumeStream.listen(_onVolumeChanged);

      _initialized = true;
    } catch (e) {
      // Error initializing music player
    }
  }

  void _onPlayerStateChanged(PlayerState state) {
    _isPlayingController.add(state.playing);
    
    // Handle playback completion
    if (state.processingState == ProcessingState.completed) {
      _playNext();
    }
  }

  void _onPositionChanged(Duration position) {
    _positionController.add(position);
  }

  void _onDurationChanged(Duration? duration) {
    _durationController.add(duration);
  }

  void _onVolumeChanged(double volume) {
    _volumeController.add(volume);
  }

  Future<void> addToQueue(Song song) async {
    if (!_playQueue.contains(song)) {
      _playQueue.addSong(song);
      _queueController.add(_playQueue);
      
      // If this is the first song, start playing
      if (_playQueue.length == 1) {
        await play();
      }
    }
  }

  Future<void> addSongsToQueue(List<Song> songs) async {
    final newSongs = songs.where((song) => !_playQueue.contains(song)).toList();
    if (newSongs.isNotEmpty) {
      _playQueue.addSongs(newSongs);
      _queueController.add(_playQueue);
      
      // If queue was empty, start playing
      if (_playQueue.length == newSongs.length) {
        await play();
      }
    }
  }

  Future<void> removeFromQueue(Song song) async {
    final wasCurrentSong = _currentLoadedSong?.fileName == song.fileName;
    final wasPlaying = _audioPlayer.playing;
    
    _playQueue.removeSongByName(song.fileName ?? '');
    _queueController.add(_playQueue);
    
    // If we removed the currently playing song
    if (wasCurrentSong) {
      if (_playQueue.isEmpty) {
        // No more songs in queue, stop playback
        await stop();
      } else {
        // Switch to next song in queue
        if (wasPlaying) {
          // If it was playing, continue playing the next song
          await play();
        } else {
          // If it was paused, just update the current song without playing
          final nextSong = _playQueue.currentSong;
          if (nextSong != null) {
            _currentLoadedSong = nextSong;
            _currentLoadedPath = null;
            _currentSongController.add(nextSong);
          }
        }
      }
    }
  }

  void clearQueue() {
    _playQueue.clear();
    _queueController.add(_playQueue);
    stop();
  }

  Future<void> _ensureAudioSessionActive() async {
    if (!_isAudioSessionActive) {
      await _audioSession.setActive(true);
      _isAudioSessionActive = true;
    }
  }

  Future<void> _deactivateAudioSession() async {
    if (_isAudioSessionActive) {
      await _audioSession.setActive(false);
      _isAudioSessionActive = false;
    }
  }

  Future<void> play() async {
    if (_playQueue.isEmpty) return;

    try {
      final song = _playQueue.currentSong;
      final fileName = song?.fileName;
      if (fileName != null) {
        await _ensureAudioSessionActive();
        // Only set file path if it's a different song
        final filePath = await getMusicFilePath(fileName);
        if (_currentLoadedPath != filePath) {
          final mediaItem = MediaItem(
            id: fileName,
            title: song?.title ?? fileName,
            artist: song?.artist,
          );
          final audioSource = AudioSource.uri(Uri.file(filePath), tag: mediaItem);
          await _audioPlayer.setAudioSource(audioSource);
          _currentLoadedSong = song;
          _currentLoadedPath = filePath;
        }
        await _audioPlayer.play();
        _currentSongController.add(song);
      }
    } catch (e) {
      logger.e(e);
    }
  }

  Future<void> pause() async {
    await _audioPlayer.pause();
    await _deactivateAudioSession();
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
    _currentLoadedSong = null;
    _currentLoadedPath = null;
    _currentSongController.add(null);
    await _deactivateAudioSession();
  }

  Future<void> _playNext() async {
    if (_playQueue.hasNext) {
      _playQueue.next();
      await play();
    } else {
      await stop();
    }
  }

  Future<void> _playPrevious() async {
    if (_playQueue.hasPrevious) {
      _playQueue.previous();
      await play();
    }
  }

  Future<void> next() async {
    await _playNext();
  }

  Future<void> previous() async {
    await _playPrevious();
  }

  Future<void> seekTo(Duration position) async {
    await _audioPlayer.seek(position);
  }

  Future<void> setVolume(double volume) async {
    await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
  }

  Future<void> jumpTo(int index) async {
    if (index >= 0 && index < _playQueue.length) {
      _playQueue.jumpTo(index);
      await play();
    }
  }

  Future<void> jumpToSong(Song song) async {
    _playQueue.jumpToSong(song);
    await play();
  }

  void shuffle() {
    _playQueue.shuffle();
    _queueController.add(_playQueue);
  }

  void dispose() {
    unawaited(_deactivateAudioSession());
    _audioPlayer.dispose();
    _currentSongController.close();
    _isPlayingController.close();
    _positionController.close();
    _durationController.close();
    _volumeController.close();
    _queueController.close();
  }
} 