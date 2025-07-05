import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../models/song.dart';
import '../models/tag.dart';
import '../services/tag_storage_service.dart';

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

  void _createNewTag() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final TextEditingController tagController = TextEditingController();
        Color selectedColor = Colors.blue;
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create New Tag'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: tagController,
                    decoration: const InputDecoration(
                      labelText: 'Tag Name',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Select Color:'),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          final Color? pickedColor = await showDialog<Color>(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text('Pick a color'),
                                content: SingleChildScrollView(
                                  child: ColorPicker(
                                    pickerColor: selectedColor,
                                    onColorChanged: (Color color) {
                                      setDialogState(() {
                                        selectedColor = color;
                                      });
                                    },
                                    pickerAreaHeightPercent: 0.8,
                                  ),
                                ),
                                actions: <Widget>[
                                  TextButton(
                                    child: const Text('Cancel'),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                    },
                                  ),
                                  TextButton(
                                    child: const Text('Select'),
                                    onPressed: () {
                                      Navigator.of(context).pop(selectedColor);
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                          if (pickedColor != null) {
                            setDialogState(() {
                              selectedColor = pickedColor;
                            });
                          }
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: selectedColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey, width: 2),
                          ),
                          child: const Icon(
                            Icons.colorize,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final tagName = tagController.text.trim();
                    if (tagName.isNotEmpty) {
                      final newTag = Tag(name: tagName, color: selectedColor.value);
                      await TagStorageService.addTag(newTag);
                      setState(() {
                        _tagMap[tagName] = newTag;
                        if (!_selectedTags.contains(tagName)) {
                          _selectedTags.add(tagName);
                        }
                      });
                      widget.onTagsUpdated();
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showTagSelectionDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Select Tags'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Choose tags to add to this song:'),
                    const SizedBox(height: 16),
                    Flexible(
                      child: GridView.builder(
                        shrinkWrap: true,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _tagMap.length,
                        itemBuilder: (context, index) {
                          final tag = _tagMap.values.elementAt(index);
                          final isSelected = _selectedTags.contains(tag.name);
                          
                          return CheckboxListTile(
                            title: Text(
                              tag.name,
                              style: const TextStyle(fontSize: 14),
                            ),
                            value: isSelected,
                            onChanged: (bool? value) {
                              setDialogState(() {
                                if (value == true) {
                                  _selectedTags.add(tag.name);
                                } else {
                                  _selectedTags.remove(tag.name);
                                }
                              });
                            },
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                            tileColor: Color(tag.color).withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: Color(tag.color),
                                width: 1,
                              ),
                            ),
                          );
                        },
                      ),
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
                    setState(() {});
                    Navigator.of(context).pop();
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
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
                  onPressed: _showTagSelectionDialog,
                  icon: const Icon(LucideIcons.tags, size: 20),
                  tooltip: 'Select existing tags',
                ),
                IconButton(
                  onPressed: _createNewTag,
                  icon: const Icon(LucideIcons.plus, size: 20),
                  tooltip: 'Create new tag',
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