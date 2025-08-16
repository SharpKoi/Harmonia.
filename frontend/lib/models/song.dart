import 'package:hive/hive.dart';

part 'song.g.dart';

@HiveType(typeId: 1)
class Song {
  @HiveField(0)
  final String title;

  @HiveField(1)
  final String artist;

  @HiveField(2)
  final List<String> tags;

  @HiveField(3)
  final String? filePath;

  @HiveField(4)
  final int? fileSize;

  @HiveField(5)
  final String? lyrics;

  Song(this.title, this.artist, this.tags, {this.filePath, this.fileSize, this.lyrics});

  // 從 JSON 創建 Song 物件
  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      json['title'] as String,
      json['artist'] as String,
      List<String>.from(json['tags']),
      filePath: json['filePath'] as String?,
      fileSize: json['fileSize'] as int?,
      lyrics: json['lyrics'] as String?,
    );
  }

  // 將 Song 物件轉換為 JSON
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'artist': artist,
      'tags': tags,
      'filePath': filePath,
      'fileSize': fileSize,
      'lyrics': lyrics,
    };
  }

  // 複製並修改 Song 物件
  Song copyWith({
    String? title,
    String? artist,
    List<String>? tags,
    String? filePath,
    int? fileSize,
    String? lyrics,
  }) {
    return Song(
      title ?? this.title,
      artist ?? this.artist,
      tags ?? this.tags,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      lyrics: lyrics ?? this.lyrics,
    );
  }
} 