import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import '../models/tag.dart';
import '../services/tag_storage_service.dart';

final logger = Logger();

class TagFilterDialog extends StatefulWidget {
  final Map<String, Tag> tagMap;
  final Set<String> selectedTags;
  final Function(Set<String>) onTagsSelected;
  final Function() onTagsUpdated;
  final Function(String) onTagDeleted;

  const TagFilterDialog({
    super.key,
    required this.tagMap,
    required this.selectedTags,
    required this.onTagsSelected,
    required this.onTagsUpdated,
    required this.onTagDeleted,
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
        await TagStorageService.removeTag(tag.name);
        
        // Notify parent to handle song updates
        widget.onTagDeleted(tag.name);
        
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
                itemCount: widget.tagMap.length,
                itemBuilder: (context, index) {
                  final tag = widget.tagMap.values.elementAt(index);
                  final isSelected = tempSelectedTags.contains(tag.name);
                  
                  return GestureDetector(
                    onLongPress: () {
                      setState(() {
                        isDeleteMode = !isDeleteMode;
                      });
                    },
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Color(tag.color).withAlpha(25),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Color(tag.color),
                              width: 1,
                            ),
                          ),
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
                              Expanded(
                                child: Text(
                                  tag.name,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isDeleteMode)
                          Positioned(
                            top: 4,
                            right: 4,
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