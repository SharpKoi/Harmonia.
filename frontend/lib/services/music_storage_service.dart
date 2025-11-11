import 'package:hive/hive.dart';
import 'package:logger/logger.dart';
import '../models/song.dart';

final logger = Logger();

class MusicStorageService {
  static const String _songsBox = 'songs';
  
  static Future<List<Song>> loadSongs() async {
    try {
      final box = Hive.box<Song>(_songsBox);
      final songs = box.values.toList();
      logger.i('Successfully loaded [32m${songs.length}[0m songs from local storage');
      return songs;
    } catch (e) {
      logger.e('Error loading songs from local storage: $e');
      return [];
    }
  }
  
  static Future<void> addSongs(List<Song> newSongs) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      await box.addAll(newSongs);
      logger.i('Successfully added [32m${newSongs.length}[0m new songs to local storage');
    } catch (e) {
      logger.e('Error adding songs to local storage: $e');
      rethrow;
    }
  }
  
  static Future<bool> isSongExists(String fileName) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      return box.values.any((song) => song.fileName == fileName);
    } catch (e) {
      logger.e('Error checking if song exists: $e');
      return false;
    }
  }
  
  static Future<bool> removeSong(String fileName) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      final key = box.keys.firstWhere(
        (k) => box.get(k)?.fileName == fileName,
        orElse: () => null,
      );
      if (key != null) {
        await box.delete(key);
        logger.i('Successfully removed song with file path: $fileName');
        return true;
      } else {
        logger.w('Song not found for removal: $fileName');
        return false;
      }
    } catch (e) {
      logger.e('Error removing song: $e');
      return false;
    }
  }
  
  static Future<bool> updateSong(Song updatedSong) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      final key = box.keys.firstWhere(
        (k) => box.get(k)?.fileName == updatedSong.fileName,
        orElse: () => null,
      );
      if (key != null) {
        await box.put(key, updatedSong);
        logger.i('Successfully updated song: ${updatedSong.title}');
        return true;
      } else {
        logger.w('Song not found for update: ${updatedSong.fileName}');
        return false;
      }
    } catch (e) {
      logger.e('Error updating song: $e');
      return false;
    }
  }
} 