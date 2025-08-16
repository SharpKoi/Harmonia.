import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/song.dart';
import '../services/music_player_service.dart';
import '../pages/music_player_page.dart';

class MusicControlPane extends StatefulWidget {
  const MusicControlPane({super.key});

  @override
  State<MusicControlPane> createState() => _MusicControlPaneState();
}

class _MusicControlPaneState extends State<MusicControlPane> {
  final MusicPlayerService _playerService = MusicPlayerService();
  
  Song? _currentSong;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration? _duration;
  bool _isDragging = false;
  bool _hasSongsInQueue = false;

  @override
  void initState() {
    super.initState();
    _initializeStreams();
    // 立即同步現有 currentSong
    final song = _playerService.playQueue.currentSong;
    if (song != null) {
      _currentSong = song;
    }
  }

  void _initializeStreams() {
    _playerService.currentSongStream.listen((song) {
      if (mounted) {
        setState(() {
          _currentSong = song ?? _playerService.playQueue.currentSong;
        });
      }
    });

    _playerService.isPlayingStream.listen((isPlaying) {
      if (mounted) {
        setState(() {
          _isPlaying = isPlaying;
        });
      }
    });

    _playerService.positionStream.listen((position) {
      if (mounted && !_isDragging) {
        setState(() {
          _position = position;
        });
      }
    });

    _playerService.durationStream.listen((duration) {
      if (mounted) {
        setState(() {
          _duration = duration;
        });
      }
    });

    _playerService.queueStream.listen((queue) {
      if (mounted) {
        setState(() {
          _hasSongsInQueue = queue.isNotEmpty;
        });
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void _showPlayer() async {
    final song = _currentSong ?? _playerService.playQueue.currentSong;
    if (song == null) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.95,
          minChildSize: 0.5,
          maxChildSize: 1.0,
          expand: false,
          builder: (context, scrollController) {
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: MusicPlayerPage(
                key: ValueKey(song.filePath ?? ''),
                song: song,
                backgroundImage: 'assets/app_icon.png',
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasSongsInQueue) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: _showPlayer,
      onVerticalDragUpdate: (details) {
        if (details.primaryDelta != null && details.primaryDelta! < -10) {
          _showPlayer();
        }
      },
      child: AnimatedOpacity(
        opacity: 1.0,
        duration: const Duration(milliseconds: 300),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Progress bar
              Container(
                height: 4,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                    activeTrackColor: Colors.black,
                    inactiveTrackColor: Theme.of(context).scaffoldBackgroundColor,
                    thumbColor: Colors.black,
                    overlayColor: Colors.black,
                  ),
                  child: Slider(
                    value: _duration != null && _duration!.inMilliseconds > 0
                        ? _position.inMilliseconds.toDouble()
                        : 0.0,
                    max: _duration != null ? _duration!.inMilliseconds.toDouble() : 1.0,
                    onChanged: (value) {
                      setState(() {
                        _isDragging = true;
                        _position = Duration(milliseconds: value.toInt());
                      });
                    },
                    onChangeEnd: (value) {
                      setState(() {
                        _isDragging = false;
                      });
                      _playerService.seekTo(Duration(milliseconds: value.toInt()));
                    },
                  ),
                ),
              ),
              // Main controls
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      // Song info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentSong?.title ?? _playerService.playQueue.currentSong?.title ?? 'No song playing',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _currentSong?.artist ?? _playerService.playQueue.currentSong?.artist ?? '',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (_duration != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '${_formatDuration(_position)} / ${_formatDuration(_duration!)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Playback controls
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: _playerService.previous,
                            icon: const Icon(LucideIcons.skipBack, size: 20),
                            tooltip: 'Previous',
                          ),
                          IconButton(
                            onPressed: () {
                              if (_isPlaying) {
                                _playerService.pause();
                              } else {
                                _playerService.play();
                              }
                            },
                            icon: Icon(
                              _isPlaying ? LucideIcons.pause : LucideIcons.play,
                              size: 24,
                            ),
                            tooltip: _isPlaying ? 'Pause' : 'Play',
                          ),
                          IconButton(
                            onPressed: _playerService.next,
                            icon: const Icon(LucideIcons.skipForward, size: 20),
                            tooltip: 'Next',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 