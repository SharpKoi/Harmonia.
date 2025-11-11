import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/song.dart';
import '../services/music_player_service.dart';

class PlayQueueDialog extends StatefulWidget {
  final ScrollController? scrollController;
  
  const PlayQueueDialog({
    super.key,
    this.scrollController,
  });

  @override
  State<PlayQueueDialog> createState() => _PlayQueueDialogState();
}

class _PlayQueueDialogState extends State<PlayQueueDialog> {
  final MusicPlayerService _playerService = MusicPlayerService();
  List<Song> _songs = [];
  int _currentIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadQueue();
    _playerService.queueStream.listen((_) {
      _loadQueue();
    });
    _playerService.currentSongStream.listen((_) {
      _loadQueue();
    });
  }

  void _loadQueue() {
    if (mounted) {
      setState(() {
        _songs = _playerService.playQueue.songs;
        _currentIndex = _playerService.playQueue.currentIndex;
      });
    }
  }

  Future<void> _removeSong(Song song) async {
    await _playerService.removeFromQueue(song);
  }

  Future<void> _jumpToSong(int index) async {
    await _playerService.jumpTo(index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                const Text(
                  'Play Queue',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Queue list
          Expanded(
            child: _songs.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.queue_music, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'Queue is empty',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: widget.scrollController,
                    itemCount: _songs.length + (_songs.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _songs.length) {
                        // Footer
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            '${_songs.length} song${_songs.length == 1 ? '' : 's'} in queue',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      final song = _songs[index];
                      final isCurrent = index == _currentIndex;
                      return InkWell(
                        onTap: () => _jumpToSong(index),
                        child: Container(
                          color: isCurrent
                              ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
                              : Colors.transparent,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                // Song info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: isCurrent
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isCurrent
                                              ? Theme.of(context).colorScheme.primary
                                              : null,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        song.artist,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                // Remove button
                                IconButton(
                                  onPressed: () => _removeSong(song),
                                  icon: const Icon(
                                    LucideIcons.x,
                                    size: 20,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Remove from queue',
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
