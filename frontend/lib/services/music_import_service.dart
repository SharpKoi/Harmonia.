import 'dart:io';
import 'package:logger/logger.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/song.dart';
import 'music_storage_service.dart';

final logger = Logger();

class MusicImportService {
  /// 檢查並請求必要的權限
  static Future<bool> requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        // Android 權限處理
        var storageStatus = await Permission.storage.status;
        var manageExternalStorageStatus = await Permission.manageExternalStorage.status;
        
        logger.i('Storage permission status: $storageStatus');
        logger.i('Manage external storage permission status: $manageExternalStorageStatus');
        
        // 如果沒有權限，請求權限
        if (!storageStatus.isGranted) {
          storageStatus = await Permission.storage.request();
          logger.i('Requested storage permission, result: $storageStatus');
        }
        
        // 對於Android 11+，還需要請求管理外部存儲權限
        if (!manageExternalStorageStatus.isGranted) {
          manageExternalStorageStatus = await Permission.manageExternalStorage.request();
          logger.i('Requested manage external storage permission, result: $manageExternalStorageStatus');
        }
        
        return storageStatus.isGranted || manageExternalStorageStatus.isGranted;
      } else if (Platform.isIOS) {
        // iOS 權限處理 - 主要使用文件選擇器，不需要特殊權限
        logger.i('iOS platform detected - using file picker approach');
        return true;
      }
      
      return false;
    } catch (e) {
      logger.e('Error requesting permissions: $e');
      return false;
    }
  }

  static Future<List<File>> findMusicFiles(Directory dir) async {
    final List<File> musicFiles = [];
    
    // 首先檢查權限
    bool hasPermission = await requestPermissions();
    if (!hasPermission) {
      logger.w('No storage permission granted');
      throw Exception('Storage permission is required to access music files.');
    }
    
    await _findMusicFilesRecursive(dir, musicFiles);
    return musicFiles;
  }

  static Future<void> _findMusicFilesRecursive(Directory dir, List<File> musicFiles) async {
    try {
      logger.i('Scanning directory: ${dir.path}');
      
      List<FileSystemEntity> entities = [];
      
      try {
        entities = await dir.list().toList();
      } catch (e) {
        logger.w('Error listing directory ${dir.path}: $e');
        // 嘗試使用同步方法
        try {
          entities = dir.listSync();
        } catch (syncError) {
          logger.e('Sync listing also failed for ${dir.path}: $syncError');
          return;
        }
      }
      
      for (final entity in entities) {
        if (entity is File) {
          final extension = entity.path.split('.').last.toLowerCase();
          if (['mp3', 'wav', 'flac', 'm4a', 'aac', 'ogg'].contains(extension)) {
            logger.d('Found music file: ${entity.path}');
            musicFiles.add(entity);
          }
        } else if (entity is Directory) {
          final dirName = entity.path.split('/').last;
          if (!dirName.startsWith('.') && 
              !['Android', 'DCIM', '.thumbnails', 'Pictures', 'Documents'].contains(dirName)) {
            await _findMusicFilesRecursive(entity, musicFiles);
          }
        }
      }
    } catch (e) {
      logger.w('Error accessing directory ${dir.path}: $e');
    }
  }

  static Future<Map<String, dynamic>> processMusicFiles(List<File> musicFiles) async {
    final List<Song> newSongs = [];
    int duplicateCount = 0;
    
    logger.i('Processing ${musicFiles.length} music files for duplicates...');
    
    for (var file in musicFiles) {
      final filePath = file.path;
      
      // 檢查是否已存在相同路徑的歌曲
      bool isDuplicate = await MusicStorageService.isSongExists(filePath);
      
      if (isDuplicate) {
        duplicateCount++;
        continue;
      }
      
      final fileName = file.path.split('/').last;
      final dotIndex = fileName.lastIndexOf('.');
      final nameWithoutExtension = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
      newSongs.add(Song(
        nameWithoutExtension, 
        'Unknown Artist', 
        [], 
        filePath: filePath,
        fileSize: file.lengthSync(),
      ));
    }
    
    logger.i('Processed ${musicFiles.length} files: ${newSongs.length} new, $duplicateCount duplicates');
    return {
      'songs': newSongs,
      'stats': {
        'added': newSongs.length,
        'duplicates': duplicateCount,
      }
    };
  }
} 