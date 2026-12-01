import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:archive/archive.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme.dart';

class MangaReaderScreen extends StatefulWidget {
  final String title;
  final bool isLocal;
  final String? localPath;
  final List<String> imageUrls;

  const MangaReaderScreen({
    super.key,
    required this.title,
    this.isLocal = false,
    this.localPath,
    this.imageUrls = const [],
  });

  @override
  State<MangaReaderScreen> createState() => _MangaReaderScreenState();
}

class _MangaReaderScreenState extends State<MangaReaderScreen> {
  bool _verticalWebtoon = true;
  List<Uint8List> _localPages = [];
  bool _loadingLocal = false;

  @override
  void initState() {
    super.initState();
    if (widget.isLocal && widget.localPath != null) {
      _loadLocalArchive(widget.localPath!);
    }
  }

  Future<void> _loadLocalArchive(String path) async {
    setState(() => _loadingLocal = true);
    try {
      final bytes = await File(path).readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);
      final pages = <Uint8List>[];

      final imageFiles = archive.files
          .where((f) =>
              f.isFile &&
              RegExp(r'\.(jpg|jpeg|png|webp)$', caseSensitive: false)
                  .hasMatch(f.name))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      for (final f in imageFiles) {
        pages.add(Uint8List.fromList(f.content as List<int>));
      }

      setState(() {
        _localPages = pages;
        _loadingLocal = false;
      });
    } catch (_) {
      setState(() => _loadingLocal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 15)),
        actions: [
          IconButton(
            icon: Icon(_verticalWebtoon
                ? Icons.swap_vert_rounded
                : Icons.swap_horiz_rounded),
            tooltip: 'Changer le sens de lecture',
            onPressed: () => setState(() => _verticalWebtoon = !_verticalWebtoon),
          ),
        ],
      ),
      body: _loadingLocal
          ? const Center(child: CircularProgressIndicator())
          : widget.isLocal
              ? _localPages.isEmpty
                  ? const Center(
                      child: Text(
                        'Aucune image trouvée dans cette archive (.cbz/.zip).',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    )
                  : _verticalWebtoon
                      ? ListView.builder(
                          itemCount: _localPages.length,
                          itemBuilder: (_, i) => Image.memory(
                            _localPages[i],
                            fit: BoxFit.fitWidth,
                          ),
                        )
                      : PageView.builder(
                          itemCount: _localPages.length,
                          itemBuilder: (_, i) => InteractiveViewer(
                            child: Center(
                              child: Image.memory(_localPages[i],
                                  fit: BoxFit.contain),
                            ),
                          ),
                        )
              : widget.imageUrls.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Aucune page directe chargée pour ce chapitre.\nUtilise l’importation locale (.cbz / .zip) dans la Bibliothèque pour lire tes scans hors-ligne.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: widget.imageUrls.length,
                      itemBuilder: (_, i) => CachedNetworkImage(
                        imageUrl: widget.imageUrls[i],
                        fit: BoxFit.fitWidth,
                        placeholder: (_, __) => const SizedBox(
                          height: 220,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      ),
                    ),
    );
  }
}