import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/song.dart';
import 'models/tag.dart';
import 'pages/library_page.dart';
import 'services/music_player_service.dart';
import 'package:provider/provider.dart';
import 'services/tag_store.dart';
import 'package:just_audio_background/just_audio_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TagAdapter());
  Hive.registerAdapter(SongAdapter());
  await Hive.openBox<Song>('songs');
  await Hive.openBox<Tag>('tags');

  await JustAudioBackground.init(
    androidNotificationChannelId: 'harmonia.player.channel',
    androidNotificationChannelName: 'Harmonia Playback',
    androidNotificationOngoing: true,
  );
  
  // Initialize music player service
  await MusicPlayerService().initialize();
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => TagStore()..load(),
      child: const HarmoniaApp(),
    ),
  );
}

class HarmoniaApp extends StatelessWidget {
  const HarmoniaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Harmonia',
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const LibraryPage(),
    );
  }
}