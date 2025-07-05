import 'package:hive/hive.dart';
import 'package:logger/logger.dart';
import '../models/tag.dart';

final logger = Logger();

class TagStorageService {
  static const String _tagsBox = 'tags';
  
  // 儲存標籤列表到本地（覆蓋全部）
  static Future<void> saveTags(List<Tag> tags) async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      await box.clear();
      await box.addAll(tags);
      logger.i('Successfully saved ${tags.length} tags to local storage');
    } catch (e) {
      logger.e('Error saving tags to local storage: $e');
      rethrow;
    }
  }
  
  // 從本地載入標籤列表
  static Future<List<Tag>> loadTags() async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      final tags = box.values.toList();
      logger.i('Successfully loaded ${tags.length} tags from local storage');
      return tags;
    } catch (e) {
      logger.e('Error loading tags from local storage: $e');
      return [];
    }
  }
  
  // 添加新標籤到本地儲存
  static Future<void> addTag(Tag tag) async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      await box.add(tag);
      logger.i('Successfully added tag "${tag.name}" to local storage');
    } catch (e) {
      logger.e('Error adding tag to local storage: $e');
      rethrow;
    }
  }
  
  // 檢查標籤是否已存在
  static Future<bool> isTagExists(String tagName) async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      return box.values.any((tag) => tag.name == tagName);
    } catch (e) {
      logger.e('Error checking if tag exists: $e');
      return false;
    }
  }
  
  // 移除標籤
  static Future<bool> removeTag(String tagName) async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      final key = box.keys.firstWhere(
        (k) => box.get(k)?.name == tagName,
        orElse: () => null,
      );
      if (key != null) {
        await box.delete(key);
        logger.i('Successfully removed tag: $tagName');
        return true;
      } else {
        logger.w('Tag not found for removal: $tagName');
        return false;
      }
    } catch (e) {
      logger.e('Error removing tag: $e');
      return false;
    }
  }
  
  // 清除所有標籤資料
  static Future<void> clearTags() async {
    try {
      final box = Hive.box<Tag>(_tagsBox);
      await box.clear();
      logger.i('Successfully cleared all tags from local storage');
    } catch (e) {
      logger.e('Error clearing tags from local storage: $e');
      rethrow;
    }
  }
} 