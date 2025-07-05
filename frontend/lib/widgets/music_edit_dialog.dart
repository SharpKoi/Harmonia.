import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../models/song.dart';
import '../models/tag.dart';
import '../widgets/tag_management_dialog.dart';

class MusicEditDialog extends StatefulWidget {
  final Song song;
  final Map<String, Tag> tagMap;
  final Function(Song) onSongUpdated;
  final Function() onTagsUpdated;

  const MusicEditDialog({
    required this.song,
    required this.tagMap,
    required this.onSongUpdated,
    required this.onTagsUpdated,
    super.key,
  });

  @override
  State<MusicEditDialog> createState() => _MusicEditDialogState();
}

class _MusicEditDialogState extends State<MusicEditDialog> {
  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late List<String> _selectedTags;
  late Map<String, Tag> _tagMap;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.song.title);
    _artistController = TextEditingController(text: widget.song.artist);
    _selectedTags = List.from(widget.song.tags);
    _tagMap = Map.from(widget.tagMap);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    super.dispose();
  }



  void _removeTag(String tagName) {
    setState(() {
      _selectedTags.remove(tagName);
    });
  }



  void _showTagManagementDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) => TagManagementDialog(
        tagMap: _tagMap,
        selectedTags: _selectedTags,
        onTagsSelected: (List<String> selectedTags) {
          setState(() {
            _selectedTags = selectedTags;
          });
        },
        onTagsUpdated: () {
          widget.onTagsUpdated();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('✍️ Edit Music', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _artistController,
              decoration: const InputDecoration(
                labelText: 'Artist',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Tags:', style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  onPressed: _showTagManagementDialog,
                  icon: const Icon(LucideIcons.plus, size: 20),
                  tooltip: 'Add tags',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_selectedTags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedTags.map((tagName) {
                  final tag = _tagMap[tagName];
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: tag != null ? Color(tag.color) : Colors.grey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tagName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => _removeTag(tagName),
                          child: const Icon(
                            LucideIcons.x,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              )
            else
              const Text(
                'No tags',
                style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final updatedSong = widget.song.copyWith(
              title: _titleController.text.trim(),
              artist: _artistController.text.trim(),
              tags: _selectedTags,
            );
            widget.onSongUpdated(updatedSong);
            Navigator.of(context).pop();
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
} 