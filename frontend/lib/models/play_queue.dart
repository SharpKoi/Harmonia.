import 'song.dart';

class PlayQueue {
  final List<Song> _songs = [];
  int _currentIndex = -1;

  List<Song> get songs => List.unmodifiable(_songs);
  int get currentIndex => _currentIndex;
  Song? get currentSong => _currentIndex >= 0 && _currentIndex < _songs.length ? _songs[_currentIndex] : null;
  bool get isEmpty => _songs.isEmpty;
  bool get isNotEmpty => _songs.isNotEmpty;
  int get length => _songs.length;
  bool get hasNext => _currentIndex < _songs.length - 1;
  bool get hasPrevious => _currentIndex > 0;

  void addSong(Song song) {
    _songs.add(song);
    if (_currentIndex == -1) {
      _currentIndex = 0;
    }
  }

  void addSongs(List<Song> songs) {
    _songs.addAll(songs);
    if (_currentIndex == -1 && songs.isNotEmpty) {
      _currentIndex = 0;
    }
  }

  void removeSong(int index) {
    if (index >= 0 && index < _songs.length) {
      _songs.removeAt(index);
      if (_songs.isEmpty) {
        _currentIndex = -1;
      } else if (_currentIndex >= _songs.length) {
        _currentIndex = _songs.length - 1;
      } else if (_currentIndex > index) {
        _currentIndex--;
      }
    }
  }

  void removeSongByPath(String filePath) {
    final index = _songs.indexWhere((song) => song.filePath == filePath);
    if (index != -1) {
      removeSong(index);
    }
  }

  void clear() {
    _songs.clear();
    _currentIndex = -1;
  }

  void next() {
    if (hasNext) {
      _currentIndex++;
    }
  }

  void previous() {
    if (hasPrevious) {
      _currentIndex--;
    }
  }

  void jumpTo(int index) {
    if (index >= 0 && index < _songs.length) {
      _currentIndex = index;
    }
  }

  void jumpToSong(Song song) {
    final index = _songs.indexWhere((s) => s.filePath == song.filePath);
    if (index != -1) {
      _currentIndex = index;
    }
  }

  bool contains(Song song) {
    return _songs.any((s) => s.filePath == song.filePath);
  }

  void shuffle() {
    _songs.shuffle();
    if (_currentIndex >= 0) {
      final currentSong = _songs[_currentIndex];
      _songs.removeAt(_currentIndex);
      _songs.insert(0, currentSong);
      _currentIndex = 0;
    }
  }
} 