import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../theme.dart';
import '../models/media_item.dart';
import '../services/hybrid_service.dart';
import 'detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<MediaItem> _items = [];
  String _filter = 'Tout'; // 'Tout', 'Mangas', 'Animes'
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    setState(() => _loading = true);
    final data = await HybridService.getLibrary();
    setState(() {
      _items = data;
      _loading = false;
    });
  }

  Future<void> _importLocalFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['cbz', 'zip', 'mp4', 'mkv', 'webm'],
    );

    if (result != null && result.files.single.path != null) {
      final file = result.files.single;
      final path = file.path!;
      final ext = (file.extension ?? '').toLowerCase();
      final isManga = ext == 'cbz' || ext == 'zip';
      final cleanName = file.name.replaceAll(
          RegExp(r'\.(cbz|zip|mp4|mkv|webm)$', caseSensitive: false), '');

      final newItem = MediaItem(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        title: cleanName,
        synopsis: 'Fichier local importé depuis le Galaxy A50 (.$ext).',
        coverUrl: '',
        type: isManga ? MediaType.manga : MediaType.anime,
        sourceName: 'Fichier Local',
        isLocal: true,
        items: [
          ChapterOrEpisode(
            id: 'local_ep_1',
            number: '1',
            title: isManga ? 'Scan / Tome local' : 'Vidéo locale',
            isLocal: true,
            localPath: path,
          ),
        ],
      );

      await HybridService.saveToLibrary(newItem);
      await _loadLibrary();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('« $cleanName » ajouté en mode local.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((item) {
      if (_filter == 'Mangas') return item.type == MediaType.manga;
      if (_filter == 'Animes') return item.type == MediaType.anime;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque Hybride'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadLibrary,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.white,
        onPressed: _importLocalFile,
        icon: const Icon(Icons.folder_open_rounded),
        label: const Text('Importer local'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['Tout', 'Mangas', 'Animes'].map((label) {
                final selected = _filter == label;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    selectedColor: AppTheme.accent,
                    backgroundColor: AppTheme.surface,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _filter = label),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Aucun titre enregistré.\nRecherche sur SushiScan ou Anime-Sama dans « Explorer », ou importe un fichier .cbz / .mp4.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 0.62,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isManga = item.type == MediaType.manga;
                          return GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailScreen(item: item),
                                ),
                              );
                              _loadLibrary();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppTheme.surfaceLight, width: 1),
                              ),
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isManga
                                          ? AppTheme.accent.withOpacity(0.2)
                                          : AppTheme.accentAnime
                                              .withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.sourceName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isManga
                                            ? AppTheme.accent
                                            : AppTheme.accentAnime,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    isManga
                                        ? Icons.menu_book_rounded
                                        : Icons.play_circle_fill_rounded,
                                    size: 32,
                                    color: AppTheme.textSecondary,
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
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