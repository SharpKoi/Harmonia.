import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../models/tag.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final VoidCallback? onRemove;
  final VoidCallback? onEdit;
  
  const SongTile({
    required this.song, 
    this.onRemove,
    this.onEdit,
    super.key,
  });

  Color _getTagColor(BuildContext context, String tagName) {
    final tagMap = Provider.of<Map<String, Tag>>(context, listen: false);
    return Color(tagMap[tagName]?.color ?? Colors.indigo.shade100.value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        onTap: () {
          // TODO: Handle song tile tap
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // [Song Title]
            Text(
              song.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            // const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  song.artist,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: SizedBox(
                    height: 20,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: song.tags.map((tag) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: _getTagColor(context, tag),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(tag, style: const TextStyle(fontSize: 10, color: Colors.white)),
                      )).toList(),
                    ),
                    // TODO: overflow tags fade-out effect
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(onPressed: () {}, icon: const Icon(LucideIcons.listPlus)),
                    IconButton(
                      onPressed: onEdit,
                      icon: const Icon(LucideIcons.edit2),
                      tooltip: '編輯音樂',
                    ),
                    IconButton(
                      onPressed: onRemove,
                      icon: const Icon(LucideIcons.trash, color: Color.from(alpha: 1, red: 0.9, green: 0, blue: 0)),
                      tooltip: '移除音樂',
                    ),
                  ],
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
} 