import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/song.dart';
import '../services/music_player_service.dart';
import '../widgets/play_queue_dialog.dart';

class MusicPlayerPage extends StatefulWidget {
  final Song song;
  final String backgroundImage;
  const MusicPlayerPage({
    super.key,
    required this.song,
    required this.backgroundImage,
  });

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage> {
  final MusicPlayerService _playerService = MusicPlayerService();
  late Song _song;
  late String _backgroundImage;
  bool _isPlaying = false;
  bool _isShuffle = false;
  int _repeatMode = 0; // 0: 無循環, 1: 循環, 2: 單曲
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _song = widget.song;
    _backgroundImage = widget.backgroundImage;
    _isPlaying = _playerService.isPlaying;
    _position = _playerService.position;
    _duration = _playerService.duration ?? Duration.zero;
    _playerService.isPlayingStream.listen((v) {
      if (mounted) setState(() => _isPlaying = v);
    });
    _playerService.positionStream.listen((v) {
      if (mounted && !_isDragging) setState(() => _position = v);
    });
    _playerService.durationStream.listen((v) {
      if (mounted && v != null) setState(() => _duration = v);
    });
    // 這裡可根據你的 service 實作 shuffle/repeat 狀態流
  }

  void _togglePlay() {
    if (_isPlaying) {
      _playerService.pause();
    } else {
      _playerService.play();
    }
  }

  void _next() => _playerService.next();
  void _prev() => _playerService.previous();
  void _toggleShuffle() {
    setState(() => _isShuffle = !_isShuffle);
    _playerService.shuffle(); // 這裡假設 shuffle 只打亂一次
  }
  void _toggleRepeat() {
    setState(() => _repeatMode = (_repeatMode + 1) % 3);
    // 這裡可根據 repeatMode 設定 service
  }

  @override
  Widget build(BuildContext context) {
    final lyricsLines = _song.lyrics?.split('\n') ?? [];
    return Scaffold(
      body: Stack(
        children: [
          // 背景圖+模糊+黑遮罩
          Positioned.fill(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    _backgroundImage,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                    child: Container(color: Colors.black.withOpacity(0.8)),
                  ),
                ),
              ],
            ),
          ),
          // 內容
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 50),
                // 標題
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _song.title,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _LyricsView(lyricsLines: lyricsLines),
                ),
                const SizedBox(height: 8),
                // 進度條
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      Text(_formatDuration(_position), style: const TextStyle(color: Colors.white70)),
                      Expanded(
                        child: Slider(
                          value: _duration.inMilliseconds > 0 ? _position.inMilliseconds.toDouble() : 0.0,
                          max: _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0,
                          onChanged: (value) {
                            setState(() {
                              _isDragging = true;
                              _position = Duration(milliseconds: value.toInt());
                            });
                          },
                          onChangeEnd: (value) {
                            setState(() => _isDragging = false);
                            _playerService.seekTo(Duration(milliseconds: value.toInt()));
                          },
                          activeColor: Colors.white,
                          inactiveColor: Colors.white24,
                        ),
                      ),
                      Text(_formatDuration(_duration), style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                // 控制按鈕
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(_isShuffle ? FontAwesomeIcons.shuffle : LucideIcons.listOrdered, color: Colors.white),
                        onPressed: _toggleShuffle,
                      ),
                      IconButton(
                        icon: const FaIcon(FontAwesomeIcons.backwardStep, color: Colors.white),
                        onPressed: _prev,
                      ),
                      IconButton(
                        icon: FaIcon(_isPlaying ? FontAwesomeIcons.pause : FontAwesomeIcons.play, color: Colors.white),
                        onPressed: _togglePlay,
                      ),
                      IconButton(
                        icon: const FaIcon(FontAwesomeIcons.forwardStep, color: Colors.white),
                        onPressed: _next,
                      ),
                      IconButton(
                        icon: Icon(
                          _repeatMode == 2
                              ? LucideIcons.repeat1
                              : _repeatMode == 1
                                  ? LucideIcons.repeat
                                  : LucideIcons.repeat,
                          color: _repeatMode == 0 ? Colors.white38 : Colors.white,
                        ),
                        onPressed: _toggleRepeat,
                      ),
                    ],
                  ),
                ),
                // 播放佇列提示
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => DraggableScrollableSheet(
                        initialChildSize: 0.7,
                        minChildSize: 0.5,
                        maxChildSize: 0.95,
                        expand: false,
                        builder: (context, scrollController) => PlayQueueDialog(
                          scrollController: scrollController,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Play Queue',
                          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 24),
                    ],
                  ),
                ),
                const SizedBox(height: 10,)
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(d.inMinutes)}:${twoDigits(d.inSeconds % 60)}';
  }
}

class _LyricsView extends StatelessWidget {
  final List<String> lyricsLines;
  const _LyricsView({required this.lyricsLines});

  @override
  Widget build(BuildContext context) {
    final hasLyrics = lyricsLines.isNotEmpty && (lyricsLines.length != 1 || lyricsLines[0].trim().isNotEmpty);
    final showLines = hasLyrics ? lyricsLines : ['No lyrics available'];
    return LayoutBuilder(
      builder: (context, constraints) {
        final lineCount = showLines.length > 5 ? 5 : showLines.length;
        final fontSize = (constraints.maxHeight / (lineCount * 1.3)).clamp(20.0, 28.0);
        if (!hasLyrics) {
          // 無歌詞時完全置中
          return Center(
            child: Text(
              'No lyrics available',
              style: const TextStyle(fontSize: 18, color: Colors.grey, fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lineCount,
          itemBuilder: (context, idx) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
            child: Text(
              showLines[idx],
              style: TextStyle(fontSize: fontSize, color: Colors.white, height: 1.3),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
} 