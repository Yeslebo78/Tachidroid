import 'package:flutter/material.dart';
import '../theme.dart';
import '../models/media_item.dart';
import '../services/hybrid_service.dart';
import 'manga_reader.dart';
import 'anime_player.dart';

class DetailScreen extends StatefulWidget {
  final MediaItem item;
  const DetailScreen({super.key, required this.item});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _checkSaved();
  }

  Future<void> _checkSaved() async {
    final lib = await HybridService.getLibrary();
    setState(() => _saved = lib.any((e) => e.id == widget.item.id));
  }

  Future<void> _toggleSave() async {
    if (_saved) {
      await HybridService.removeFromLibrary(widget.item.id);
    } else {
      await HybridService.saveToLibrary(widget.item);
    }
    _checkSaved();
  }

  void _openChapterOrEpisode(ChapterOrEpisode entry) {
    if (widget.item.type == MediaType.manga) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MangaReaderScreen(
            title: '${widget.item.title} — ${entry.title}',
            isLocal: entry.isLocal,
            localPath: entry.localPath,
            imageUrls: entry.pageUrls,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AnimePlayerScreen(
            title: '${widget.item.title} — ${entry.title}',
            isLocal: entry.isLocal,
            localPath: entry.localPath,
            streamUrl: entry.streamUrl,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isManga = widget.item.type == MediaType.manga;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.sourceName),
        actions: [
          IconButton(
            icon: Icon(_saved
                ? Icons.bookmark_rounded
                : Icons.bookmark_add_outlined),
            color: _saved ? AppTheme.accent : null,
            onPressed: _toggleSave,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.item.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            isManga ? 'Catégorie : Manga / Scan' : 'Catégorie : Anime',
            style: const TextStyle(color: AppTheme.accent, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Text(
            widget.item.synopsis,
            style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 20),
          Text(
            isManga ? 'Chapitres disponibles' : 'Épisodes disponibles',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...widget.item.items.map(
            (entry) => Card(
              color: AppTheme.surface,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  isManga ? Icons.auto_stories_rounded : Icons.play_arrow_rounded,
                  color: AppTheme.accent,
                ),
                title: Text(entry.title),
                subtitle: Text(
                  entry.isLocal
                      ? 'Lecture hors-ligne (fichier local)'
                      : 'Source : ${widget.item.sourceName}',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary),
                ),
                onTap: () => _openChapterOrEpisode(entry),
              ),
            ),
          ),
        ],
      ),
    );
  }
}