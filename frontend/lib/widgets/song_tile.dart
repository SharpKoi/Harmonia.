import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../models/tag.dart';
import '../services/music_player_service.dart';

class SongTile extends StatefulWidget {
  final Song song;
  final VoidCallback? onRemove;
  final VoidCallback? onEdit;
  
  const SongTile({
    required this.song, 
    this.onRemove,
    this.onEdit,
    super.key,
  });

  @override
  State<SongTile> createState() => _SongTileState();
}

class _SongTileState extends State<SongTile> {
  final MusicPlayerService _playerService = MusicPlayerService();
  bool _isInQueue = false;
  StreamSubscription? _queueSubscription;

  @override
  void initState() {
    super.initState();
    _checkQueueStatus();
    _queueSubscription = _playerService.queueStream.listen((_) {
      _checkQueueStatus();
    });
  }

  @override
  void didUpdateWidget(SongTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Check queue status when widget is updated (e.g., after filtering)
    _checkQueueStatus();
  }

  void _checkQueueStatus() {
    if (mounted) {
      setState(() {
        _isInQueue = _playerService.playQueue.contains(widget.song);
      });
    }
  }

  @override
  void dispose() {
    _queueSubscription?.cancel();
    super.dispose();
  }

  void _toggleQueue() async {
    if (_isInQueue) {
      await _playerService.removeFromQueue(widget.song);
    } else {
      await _playerService.addToQueue(widget.song);
    }
  }

  Color _getTagColor(BuildContext context, String tagName) {
    final tagMap = Provider.of<Map<String, Tag>>(context, listen: false);
    return Color(tagMap[tagName]?.color ?? Colors.indigo.shade100.toARGB32());
  }

  Color _getTagTextColor(Color backgroundColor) {
    // Calculate luminance to determine if color is light or dark
    final luminance = backgroundColor.computeLuminance();
    // If luminance > 0.5, the color is light, use black text
    // If luminance <= 0.5, the color is dark, use white text
    return luminance > 0.5 ? Colors.black : Colors.white;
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
              widget.song.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            // const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  widget.song.artist,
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
                      children: widget.song.tags.map((tag) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: _getTagColor(context, tag),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(tag, style: TextStyle(fontSize: 10, color: _getTagTextColor(_getTagColor(context, tag)))),
                      )).toList(),
                    ),
                    // TODO: overflow tags fade-out effect
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _toggleQueue,
                      icon: Icon(_isInQueue ? LucideIcons.check : LucideIcons.listPlus, size: 16),
                      tooltip: _isInQueue ? 'Remove from queue' : 'Add to queue',
                    ),
                    IconButton(
                      onPressed: widget.onEdit,
                      icon: const Icon(LucideIcons.edit2),
                      tooltip: '編輯音樂',
                    ),
                    IconButton(
                      onPressed: widget.onRemove,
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