import 'package:hive/hive.dart';
import 'package:logger/logger.dart';
import '../models/song.dart';

final logger = Logger();

class MusicStorageService {
  static const String _songsBox = 'songs';
  
  // 儲存歌曲列表到本地（覆蓋全部）
  static Future<void> saveSongs(List<Song> songs) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      await box.clear();
      await box.addAll(songs);
      logger.i('Successfully saved [32m${songs.length}[0m songs to local storage');
    } catch (e) {
      logger.e('Error saving songs to local storage: $e');
      rethrow;
    }
  }
  
  // 從本地載入歌曲列表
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
  
  // 添加新歌曲到本地儲存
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
  
  // 清除所有歌曲資料
  static Future<void> clearSongs() async {
    try {
      final box = Hive.box<Song>(_songsBox);
      await box.clear();
      logger.i('Successfully cleared all songs from local storage');
    } catch (e) {
      logger.e('Error clearing songs from local storage: $e');
      rethrow;
    }
  }
  
  // 檢查歌曲是否已存在（基於檔案路徑）
  static Future<bool> isSongExists(String filePath) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      return box.values.any((song) => song.filePath == filePath);
    } catch (e) {
      logger.e('Error checking if song exists: $e');
      return false;
    }
  }
  
  // 移除單首歌曲
  static Future<bool> removeSong(String filePath) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      final key = box.keys.firstWhere(
        (k) => box.get(k)?.filePath == filePath,
        orElse: () => null,
      );
      if (key != null) {
        await box.delete(key);
        logger.i('Successfully removed song with file path: $filePath');
        return true;
      } else {
        logger.w('Song not found for removal: $filePath');
        return false;
      }
    } catch (e) {
      logger.e('Error removing song: $e');
      return false;
    }
  }
  
  // 更新歌曲資訊
  static Future<bool> updateSong(Song updatedSong) async {
    try {
      final box = Hive.box<Song>(_songsBox);
      final key = box.keys.firstWhere(
        (k) => box.get(k)?.filePath == updatedSong.filePath,
        orElse: () => null,
      );
      if (key != null) {
        await box.put(key, updatedSong);
        logger.i('Successfully updated song: ${updatedSong.title}');
        return true;
      } else {
        logger.w('Song not found for update: ${updatedSong.filePath}');
        return false;
      }
    } catch (e) {
      logger.e('Error updating song: $e');
      return false;
    }
  }
} 