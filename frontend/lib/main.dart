import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

void main() {
  runApp(const HarmoniaApp());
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

class Song {
  final String title;
  final String artist;
  final List<String> tags;

  Song(this.title, this.artist, this.tags);
}

class SongTile extends StatelessWidget {
  final Song song;
  const SongTile({required this.song, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // [Song Title]
          Text(
            song.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                song.artist,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 20,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: song.tags.map(
                      (tag) => Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ).toList(),
                  ),
                  // TODO: overflow tags fade-out effect
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(onPressed: () {}, icon: Icon(LucideIcons.listPlus)),
                  IconButton(onPressed: () {}, icon: Icon(LucideIcons.edit2)),
                  IconButton(onPressed: () {}, icon: Icon(LucideIcons.trash)),
                ],
              )
            ],
          ),
        ],
      ),
    );
  }
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final List<Song> songs = [
    Song('Yesterday', 'The Beatles', ['Pop', 'Acoustic', 'Classic']),
    Song('Imagine', 'John Lennon', ['Pop']),
    Song('Hotel California', 'Eagles', ['Rock']),
    Song('Hey Jude', 'The Beatles', ['Pop', 'Rock', 'Folk']),
    Song('Like a Rolling Stone', 'Bob Dylan', [
      'Rock',
      'Folk',
      'Blues',
      'Live',
      'Poetic',
      'Iconic',
      'Female',
      'Japanese'
    ]),
  ];

  String searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final filteredSongs = songs
        .where((song) =>
            song.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
            song.artist.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(LucideIcons.settings),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search',
                hintStyle: TextStyle(color: Color.fromARGB(120, 0, 0, 0)),
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                hintText: 'Filter by tag',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              items: [
                'All',
                ...songs.expand((s) => s.tags).toSet()
              ]
                  .map((tag) => DropdownMenuItem(
                        value: tag,
                        child: Text(tag),
                      ))
                  .toList(),
              onChanged: (tag) {
                if (tag == 'All' || tag == null) {
                  setState(() => searchQuery = '');
                } else {
                  setState(() => searchQuery = tag);
                }
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: filteredSongs.length,
                itemBuilder: (context, index) {
                  return SongTile(song: filteredSongs[index]);
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}