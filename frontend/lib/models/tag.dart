import 'package:hive/hive.dart';

part 'tag.g.dart';

@HiveType(typeId: 0)
class Tag {
  @HiveField(0)
  final String name;

  @HiveField(1)
  final int color; // 建議用 int 儲存顏色（Flutter Color value）

  Tag({required this.name, required this.color});

  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
        name: json['name'] as String,
        color: json['color'] as int,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'color': color,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tag && runtimeType == other.runtimeType && name == other.name;

  @override
  int get hashCode => name.hashCode;
} 