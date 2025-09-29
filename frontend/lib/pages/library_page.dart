import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:filesystem_picker/filesystem_picker.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/song.dart';
import '../models/tag.dart';
import '../widgets/song_tile.dart';
import '../widgets/tag_filter_dialog.dart';
import '../services/music_import_service.dart';
import '../services/music_storage_service.dart';
import '../services/tag_storage_service.dart';
import '../widgets/music_edit_dialog.dart';
import '../widgets/music_control_pane.dart';

final logger = Logger();

/// A page that displays the music library with search, filtering, and import capabilities.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final List<Song> songs = [];
  Map<String, Tag> tagMap = {};
  String searchQuery = '';
  bool isLoading = true;
  bool isSearchFocused = false;
  Set<String> selectedTags = {};

  @override
  void initState() {
    super.initState();
    _loadSongsFromStorage();
    _loadTagsFromStorage();
  }

  Future<void> _loadTagsFromStorage() async {
    try {
      final tags = await TagStorageService.loadTags();
      setState(() {
        tagMap = {for (var tag in tags) tag.name: tag};
      });
    } catch (e) {
      logger.e('Error loading tags from storage: $e');
    }
  }

  /// Loads songs from persistent storage and updates the UI state.
  /// Handles errors gracefully with user feedback.
  Future<void> _loadSongsFromStorage() async {
    try {
      setState(() => isLoading = true);
      final loadedSongs = await MusicStorageService.loadSongs();
      if (mounted) {
        setState(() {
          songs.clear();
          songs.addAll(loadedSongs);
          isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Error loading songs from storage: $e');
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('載入音樂資料失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Initiates the music import process by requesting permissions and showing import options.
  /// Handles both file and folder import methods based on user selection.
  Future<void> _importMusic() async {
    try {
      bool hasPermission = await MusicImportService.requestPermissions();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Storage permission is required to access music files, please grant permission in settings.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      // On iOS, skip the dialog and go straight to importing files via Files app
      if (Platform.isIOS) {
        await _importMusicFiles();
        return;
      }

      final choice = await showDialog<String>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: const Text('How do you want to import music?'),
          content: const Text('Import music from a folder or individual files?'),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop('folder'), child: const Text('Import from a folder')),
            TextButton(onPressed: () => Navigator.of(context).pop('files'), child: const Text('Import by files')),
            TextButton(onPressed: () => Navigator.of(context).pop('cancel'), child: const Text('Cancel')),
          ],
        ),
      );

      if (choice == 'cancel' || choice == null) return;
      if (choice == 'files') {
        await _importMusicFiles();
      } else if (choice == 'folder') {
        await _importMusicFolder();
      }
    } catch (e) {
      logger.e('Import error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Imports individual music files by allowing users to select multiple files one by one.
  /// Continues prompting until user chooses to finish or cancels.
  Future<void> _importMusicFiles() async {
    try {
      List<File> files = [];
      if (Platform.isIOS) {
        // Use Files app picker on iOS, then copy into app documents for stable paths
        final result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          type: FileType.custom,
          allowedExtensions: ['mp3', 'wav', 'flac', 'm4a', 'aac', 'ogg'],
          withData: false,
        );
        if (result == null || result.files.isEmpty) return;

        final docsDir = await getApplicationDocumentsDirectory();
        final importDir = Directory(p.join(docsDir.path, 'Imports'));
        if (!await importDir.exists()) {
          await importDir.create(recursive: true);
        }

        for (final picked in result.files) {
          try {
            final fileName = picked.name;
            final destPath = p.join(importDir.path, fileName);
            if (picked.path != null) {
              final srcFile = File(picked.path!);
              // Overwrite if exists to update
              await srcFile.copy(destPath);
              files.add(File(destPath));
            } else if (picked.bytes != null) {
              final destFile = File(destPath);
              await destFile.writeAsBytes(picked.bytes!, flush: true);
              files.add(destFile);
            }
          } catch (e) {
            logger.w('Failed to import file ${picked.name}: $e');
          }
        }
        if (files.isNotEmpty && mounted) {
          await _addSongsToLibrary(files);
        }
      } else {
        // Android: keep FilesystemPicker flow
        bool keepSelecting = true;
        while (keepSelecting && mounted) {
          if (mounted) {
            String? path = await FilesystemPicker.open(
              title: '選擇音樂檔案',
              context: context,
              rootDirectory: Directory('/storage/emulated/0/'),
              fsType: FilesystemType.file,
              pickText: '選擇',
              folderIconColor: Colors.indigo,
              allowedExtensions: ['.mp3', '.m4a', '.wav', '.flac', '.aac', '.ogg'],
              fileTileSelectMode: FileTileSelectMode.wholeTile,
            );
            if (path != null) {
              files.add(File(path));
              if (mounted) {
                keepSelecting = await showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('繼續選取？'),
                    content: const Text('是否要繼續選取其他音樂檔案？'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('完成'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('繼續'),
                      ),
                    ],
                  ),
                ) ?? false;
              }
            } else {
              keepSelecting = false;
            }
          }
        }
        if (files.isNotEmpty && mounted) {
          await _addSongsToLibrary(files);
        }
      }
    } catch (e) {
      logger.e('File picker import error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯入失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Imports all music files from a selected directory recursively.
  /// Shows progress dialog during scanning and handles empty directories.
  Future<void> _importMusicFolder() async {
    try {
      String? selectedDirectory = await FilesystemPicker.open(
        title: '選擇音樂資料夾',
        context: context,
        rootDirectory: Directory('/storage/emulated/0/'),
        fsType: FilesystemType.folder,
        pickText: '選擇這個資料夾',
        folderIconColor: Colors.indigo,
      );
      if (selectedDirectory == null) return;
      
      final directory = Directory(selectedDirectory);
      if (!await directory.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('選擇的資料夾不存在'), backgroundColor: Colors.red),
          );
        }
        return;
      }
      
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text('正在掃描音樂檔案...'),
              ],
            ),
          ),
        );
      }
      
      final List<File> musicFiles = await MusicImportService.findMusicFiles(directory);
      if (mounted) {
        Navigator.of(context).pop();
        if (musicFiles.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('在選擇的資料夾中沒有找到音樂檔案'), backgroundColor: Colors.orange),
          );
          return;
        }
        await _addSongsToLibrary(musicFiles);
      }
    } catch (e) {
      logger.e('Folder import error: $e');
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯入失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Processes and adds music files to the library with progress feedback.
  /// Handles duplicate detection and provides import statistics to the user.
  Future<void> _addSongsToLibrary(List<File> musicFiles) async {
    try {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text('Processing music files...'),
              ],
            ),
          ),
        );
      }

      // Process music files - this already handles duplicate detection
      final result = await MusicImportService.processMusicFiles(musicFiles);
      final newSongs = result['songs'] as List<Song>;
      final stats = result['stats'] as Map<String, int>;
      
      // Only add the songs that weren't duplicates
      if (newSongs.isNotEmpty) {
        await MusicStorageService.addSongs(newSongs);
        if (mounted) {
          setState(() => songs.addAll(newSongs));
        }
      }
      
      if (mounted) {
        Navigator.of(context).pop();
        String message = '成功匯入 ${stats['added']} 首音樂';
        if (stats['duplicates']! > 0) {
          message += '，跳過 ${stats['duplicates']} 首重複檔案';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: stats['duplicates']! > 0 ? Colors.orange : Colors.green,
          ),
        );
      }
    } catch (e) {
      logger.e('Error adding songs to library: $e');
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('處理音樂檔案失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Edits a song's information through a dialog.
  /// Allows users to modify title, artist, and tags.
  Future<void> _editSong(Song song) async {
    try {
      await showDialog(
        context: context,
        builder: (BuildContext context) => MusicEditDialog(
          song: song,
          tagMap: tagMap,
          onSongUpdated: (Song updatedSong) async {
            final success = await MusicStorageService.updateSong(updatedSong);
            if (success && mounted) {
              setState(() {
                final index = songs.indexWhere((s) => s.filePath == song.filePath);
                if (index != -1) {
                  songs[index] = updatedSong;
                }
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('已更新「${updatedSong.title}」'),
                  backgroundColor: Colors.green,
                ),
              );
            } else if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('更新失敗'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          onTagsUpdated: () {
            _loadTagsFromStorage();
          },
        ),
      );
    } catch (e) {
      logger.e('Error editing song: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('編輯失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Removes a song from the library after user confirmation.
  /// Shows a confirmation dialog and handles the removal process.
  Future<void> _removeSong(Song song) async {
    try {
      // 檢查 filePath 是否存在
      if (song.filePath == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('無法移除：缺少檔案路徑'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: const Text('🗑️'),
          content: Text('Ready to remove「${song.title}」?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Remove'),
            ),
          ],
        ),
      );

      if (confirmed == true && mounted) {
        final success = await MusicStorageService.removeSong(song.filePath!);
        if (success && mounted) {
          setState(() {
            songs.removeWhere((s) => s.filePath == song.filePath);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('已移除「${song.title}」'),
              backgroundColor: Colors.green,
            ),
          );
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('移除失敗'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      logger.e('Error removing song: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('移除失敗: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _handleTagDeleted(String tagName) async {
    try {
      // Remove tag from all songs
      for (int i = 0; i < songs.length; i++) {
        if (songs[i].tags.contains(tagName)) {
          final updatedTags = List<String>.from(songs[i].tags);
          updatedTags.remove(tagName);
          final updatedSong = songs[i].copyWith(tags: updatedTags);
          await MusicStorageService.updateSong(updatedSong);
          songs[i] = updatedSong;
        }
      }
      
      // Reload tags and update UI
      await _loadTagsFromStorage();
      setState(() {
        selectedTags.remove(tagName);
      });
    } catch (e) {
      logger.e('Error handling tag deletion: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating songs after tag deletion: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showTagFilterDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) => TagFilterDialog(
        key: ValueKey(tagMap.length),
        tagMap: tagMap,
        selectedTags: selectedTags,
        onTagsSelected: (Set<String> newSelectedTags) {
          setState(() {
            selectedTags = newSelectedTags;
          });
        },
        onTagsUpdated: () {
          _loadTagsFromStorage();
        },
        onTagDeleted: (String tagName) async {
          await _handleTagDeleted(tagName);
          if (mounted) {
            Navigator.of(context).pop();
            _showTagFilterDialog();
          }
        },
      ),
    );
  }

  List<Song> _getFilteredSongs() {
    List<Song> filtered = songs.where((song) =>
        song.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
        song.artist.toLowerCase().contains(searchQuery.toLowerCase()) ||
        song.tags.any((tag) => tag.toLowerCase().contains(searchQuery.toLowerCase())))
        .toList();

    // Apply tag filter if any tags are selected
    if (selectedTags.isNotEmpty) {
      filtered = filtered.where((song) {
        return selectedTags.every((selectedTag) => song.tags.contains(selectedTag));
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongs = _getFilteredSongs();

    return Provider<Map<String, Tag>>.value(
      value: tagMap,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('🏛️ Music Library', style: TextStyle(fontSize: 24)),
          actions: [
            IconButton(
              onPressed: _importMusic,
              icon: const Icon(LucideIcons.plus),
              tooltip: '匯入音樂',
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(LucideIcons.settings),
              tooltip: '設定',
            ),
          ],
        ),
        body: isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('正在載入音樂資料...'),
                  ],
                ),
              )
            : GestureDetector(
                onTap: () {
                  // Unfocus when tapping outside
                  FocusScope.of(context).unfocus();
                },
                child: FocusScope(
                  autofocus: false,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Focus(
                                onFocusChange: (hasFocus) {
                                  setState(() {
                                    isSearchFocused = hasFocus;
                                  });
                                },
                                child: SizedBox(
                                  height: 48,
                                  child: TextField(
                                    decoration: InputDecoration(
                                      hintText: 'Search',
                                      hintStyle: const TextStyle(color: Color.fromARGB(120, 0, 0, 0)),
                                      prefixIcon: const Icon(Icons.search, size: 20),
                                      filled: true,
                                      fillColor: isSearchFocused ? const Color.fromARGB(0, 220, 221, 223) : const Color.fromARGB(255, 214, 217, 223),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(25),
                                        borderSide: BorderSide.none,
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(25),
                                        borderSide: const BorderSide(color: Colors.indigo, width: 2),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(25),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    ),
                                    onChanged: (value) => setState(() => searchQuery = value),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _showTagFilterDialog,
                              icon: Icon(
                                LucideIcons.tags,
                                size: 28,
                                color: selectedTags.isNotEmpty ? Colors.blue : null,
                              ),
                              tooltip: 'Filter by tag',
                              style: IconButton.styleFrom(
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: filteredSongs.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.music_note, size: 64, color: Colors.grey[400]),
                                      const SizedBox(height: 16),
                                      Text(
                                        searchQuery.isEmpty && selectedTags.isEmpty
                                            ? 'No songs found. Import some music!'
                                            : 'No songs match the current filters',
                                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: filteredSongs.length,
                                  itemBuilder: (context, index) => SongTile(
                                    song: filteredSongs[index],
                                    onRemove: () => _removeSong(filteredSongs[index]),
                                    onEdit: () => _editSong(filteredSongs[index]),
                                  ),
                                ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
        bottomNavigationBar: const MusicControlPane(),
      ),
    );
  }
} 