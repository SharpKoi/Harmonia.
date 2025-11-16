import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../services/tag_store.dart';


Color getTagColor(BuildContext context, String tagName) {
    final tagStore = Provider.of<TagStore>(context, listen: false);
    final tag = tagStore.tagMap[tagName];
    return Color(tag?.color ?? Colors.indigo.shade100.value);
  }

Color getTagTextColor(Color backgroundColor) {
  // Calculate luminance to determine if color is light or dark
  final luminance = backgroundColor.computeLuminance();
  // If luminance > 0.5, the color is light, use black text
  // If luminance <= 0.5, the color is dark, use white text
  return luminance > 0.5 ? Colors.black : Colors.white;
}

Future<Directory> getMusicImportsDir() async {
  final appDir = await getApplicationDocumentsDirectory();
  
  return Directory(p.join(appDir.path, "Imports"));
}

Future<String> getMusicFilePath(String fileName) async {
  final importsDir = await getMusicImportsDir();
  return p.join(importsDir.path, fileName);
}
