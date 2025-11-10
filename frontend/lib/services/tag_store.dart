import 'package:flutter/foundation.dart';
import '../models/tag.dart';
import 'tag_storage_service.dart';

class TagStore extends ChangeNotifier {
  Map<String, Tag> _tagMap = {};
  Map<String, Tag> get tagMap => _tagMap;

  Future<void> load() async {
    final tags = await TagStorageService.loadTags();
    _tagMap = {for (final t in tags) t.name: t};
    notifyListeners();
  }

  Future<void> add(Tag tag) async {
    await TagStorageService.addTag(tag);
    _tagMap[tag.name] = tag;
    notifyListeners();
  }

  Future<void> remove(String tagName) async {
    await TagStorageService.removeTag(tagName);
    _tagMap.remove(tagName);
    notifyListeners();
  }
}


