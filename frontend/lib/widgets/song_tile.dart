import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../models/song.dart';
import '../services/music_player_service.dart';
import '../utils/utils.dart';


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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: getTagColor(context, tag),
                          border: Border.all(color: Colors.black, width: 1.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(tag, style: TextStyle(fontSize: 10, color: getTagTextColor(getTagColor(context, tag)))),
                      )).toList(),
                    ),
                    // TODO: overflow tags fade-out effect
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _toggleQueue,
                      icon: Icon(_isInQueue ? LucideIcons.check : LucideIcons.listPlus, size: 20),
                      tooltip: _isInQueue ? 'Remove from queue' : 'Add to queue',
                    ),
                    IconButton(
                      onPressed: widget.onEdit,
                      icon: const Icon(LucideIcons.edit2, size: 20),
                      tooltip: 'edit',
                    ),
                    IconButton(
                      onPressed: widget.onRemove,
                      icon: const Icon(LucideIcons.trash, color: Color.from(alpha: 1, red: 0.9, green: 0, blue: 0), size: 20),
                      tooltip: 'remove',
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