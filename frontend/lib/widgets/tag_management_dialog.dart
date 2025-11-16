import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/tag.dart';
import 'package:provider/provider.dart';
import '../services/tag_store.dart';
import '../utils/utils.dart';

class TagManagementDialog extends StatefulWidget {
  final List<String> selectedTags;
  final Function(List<String>) onTagsSelected;

  const TagManagementDialog({
    super.key,
    required this.selectedTags,
    required this.onTagsSelected,
  });

  @override
  State<TagManagementDialog> createState() => _TagManagementDialogState();
}

class _TagManagementDialogState extends State<TagManagementDialog> {
  late Map<String, Tag> _tagMap;
  late List<String> _selectedTags;
  bool isDeleteMode = false;
  final TextEditingController _newTagController = TextEditingController();
  Color _selectedColor = Colors.blue;

  @override
  void initState() {
    super.initState();
    // Initialize from store once; live updates will come via Selector in build
    _tagMap = {};
    _selectedTags = List.from(widget.selectedTags);
  }

  @override
  void dispose() {
    _newTagController.dispose();
    super.dispose();
  }

  Future<void> _createTag() async {
    final tagName = _newTagController.text.trim();
    if (tagName.isEmpty) return;
    
    if (_tagMap.containsKey(tagName)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tag "$tagName" already exists'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      final newTag = Tag(name: tagName, color: _selectedColor.toARGB32());
      await context.read<TagStore>().add(newTag);

      setState(() {
        _selectedTags.add(tagName);
      });

      _newTagController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Created tag "$tagName"'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create tag: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteTag(Tag tag, StateSetter setDialogState) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('🗑️'),
        content: Text('Are you sure you want to delete "${tag.name}"? This will remove it from all songs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await context.read<TagStore>().remove(tag.name);

        // Update dialog state
        setDialogState(() {
          _selectedTags.remove(tag.name);
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted tag "${tag.name}"'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete tag: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tagMapFromStore = context.select<TagStore, Map<String, Tag>>((s) => s.tagMap);
    _tagMap = tagMapFromStore;

    return AlertDialog(
      title: Row(
        children: [
          const Text('🏷️ Manage Tags', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          if (isDeleteMode) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red),
              ),
              child: const Text(
                'Delete Mode',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Create new tag section
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagController,
                        decoration: InputDecoration(
                          labelText: 'Create New Tag',
                          border: const OutlineInputBorder(),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.black,
                              width: 2.0,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onSubmitted: (tagName) async {
                          await _createTag();
                        },
                      ),
                    ),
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
                                  pickerColor: _selectedColor,
                                  onColorChanged: (Color color) {
                                    setDialogState(() {
                                      _selectedColor = color;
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
                                    Navigator.of(context).pop(_selectedColor);
                                  },
                                ),
                              ],
                            );
                          },
                        );
                        if (pickedColor != null) {
                          setDialogState(() {
                            _selectedColor = pickedColor;
                          });
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _selectedColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(50),
                              spreadRadius: 1,
                              blurRadius: 3,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(25),
                            spreadRadius: 1,
                            blurRadius: 3,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: () async {
                          await _createTag();
                        },
                        icon: const Icon(LucideIcons.plus, size: 24, color: Colors.black),
                        tooltip: 'Create tag',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // Existing tags section
                if (!isDeleteMode) const Text('Select existing tags:', style: TextStyle(fontWeight: FontWeight.bold)),
                if (isDeleteMode) const Text('Long press to exit delete mode', style: TextStyle(color: Colors.blueGrey)),
                const SizedBox(height: 8),
                if (_tagMap.isNotEmpty)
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
                        
                        final tagColor = getTagColor(context, tag.name);
                        final textColor = getTagTextColor(tagColor);
                        
                        return GestureDetector(
                          onLongPress: () {
                            setDialogState(() {
                              isDeleteMode = !isDeleteMode;
                            });
                          },
                          child: Row(
                            children: [
                              Checkbox(
                                value: isSelected,
                                onChanged: isDeleteMode ? null : (bool? value) {
                                  setDialogState(() {
                                    if (value == true) {
                                      _selectedTags.add(tag.name);
                                    } else {
                                      _selectedTags.remove(tag.name);
                                    }
                                  });
                                },
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Stack(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: tagColor,
                                        border: Border.all(color: Colors.black, width: 2),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        tag.name,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                    if (isDeleteMode)
                                      Positioned(
                                        top: -4,
                                        right: -4,
                                        child: GestureDetector(
                                          onTap: () => _deleteTag(tag, setDialogState),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                else
                  const Text(
                    'No existing tags',
                    style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            widget.onTagsSelected(_selectedTags);
            Navigator.of(context).pop();
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
} 