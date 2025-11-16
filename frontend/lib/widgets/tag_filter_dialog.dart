import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import '../models/tag.dart';
import 'package:provider/provider.dart';
import '../services/tag_store.dart';
import '../utils/utils.dart';

final logger = Logger();

class TagFilterDialog extends StatefulWidget {
  final Set<String> selectedTags;
  final Function(Set<String>) onTagsSelected;

  const TagFilterDialog({
    super.key,
    required this.selectedTags,
    required this.onTagsSelected,
  });

  @override
  State<TagFilterDialog> createState() => _TagFilterDialogState();
}

class _TagFilterDialogState extends State<TagFilterDialog> {
  late Set<String> tempSelectedTags;
  bool isDeleteMode = false;

  @override
  void initState() {
    super.initState();
    tempSelectedTags = Set.from(widget.selectedTags);
  }

  @override
  void didUpdateWidget(TagFilterDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update tempSelectedTags when widget.selectedTags changes
    if (oldWidget.selectedTags != widget.selectedTags) {
      tempSelectedTags = Set.from(widget.selectedTags);
    }
  }

  Future<void> _deleteTag(Tag tag) async {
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
        
        // Update local state
        setState(() {
          tempSelectedTags.remove(tag.name);
        });
        
        setState(() {
          isDeleteMode = false;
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
        logger.e('Error deleting tag: $e');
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
    // Check if TagStore provider is available
    try {
      context.read<TagStore>();
    } catch (e) {
      logger.e('TagStore provider not found: $e');
      return AlertDialog(
        title: const Text('Error'),
        content: const Text('Tag store is not available. Please restart the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    }
    
    final tagMap = context.select<TagStore, Map<String, Tag>>((s) => s.tagMap);
    return AlertDialog(
      title: Row(
        children: [
          const Text('✅ Filter by Tags', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // if (!isDeleteMode) const Text('Select tags to filter music:'),
            if (isDeleteMode) const Text('Long press to exit delete mode', style: TextStyle(color: Colors.blueGrey),),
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
                itemCount: tagMap.length,
                itemBuilder: (context, index) {
                  final tag = tagMap.values.elementAt(index);
                  final isSelected = tempSelectedTags.contains(tag.name);
                  
                  final tagColor = getTagColor(context, tag.name);
                  final textColor = getTagTextColor(tagColor);
                  
                  return GestureDetector(
                    onLongPress: () {
                      setState(() {
                        isDeleteMode = !isDeleteMode;
                      });
                    },
                    child: Row(
                      children: [
                        Checkbox(
                          value: isSelected,
                          onChanged: isDeleteMode ? null : (bool? value) {
                            setState(() {
                              if (value == true) {
                                tempSelectedTags.add(tag.name);
                              } else {
                                tempSelectedTags.remove(tag.name);
                              }
                            });
                          },
                        ),
                        // const SizedBox(width: 2),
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
                                  top: 0,
                                  right: 0,
                                  child: GestureDetector(
                                    onTap: () => _deleteTag(tag),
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
            widget.onTagsSelected(tempSelectedTags);
            Navigator.of(context).pop();
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
} 