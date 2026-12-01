import 'package:flutter/material.dart';
import '../theme.dart';
import '../models/media_item.dart';
import '../services/hybrid_service.dart';
import 'detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  MediaType _selectedType = MediaType.manga;
  late SourceConfig _selectedSource;
  final TextEditingController _searchController = TextEditingController();
  List<MediaItem> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedSource = HybridService.defaultMangaSources.first;
    _runSearch('');
  }

  List<SourceConfig> get _currentSources => _selectedType == MediaType.manga
      ? HybridService.defaultMangaSources
      : HybridService.defaultAnimeSources;

  Future<void> _runSearch(String query) async {
    setState(() => _loading = true);
    final list = await HybridService.searchBySource(_selectedSource, query);
    setState(() {
      _results = list;
      _loading = false;
    });
  }

  Future<void> _editSourceUrlDialog() async {
    final currentUrl = await HybridService.resolveBaseUrl(_selectedSource);
    final ctrl = TextEditingController(text: currentUrl);
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('URL — ${_selectedSource.name}'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Adresse du site (ex: https://...)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              await HybridService.setCustomUrl(_selectedSource.name, ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              _runSearch(_searchController.text);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explorer — Sources FR'),
        actions: [
          IconButton(
            icon: const Icon(Icons.link_rounded),
            tooltip: 'Modifier l’URL de la source',
            onPressed: _editSourceUrlDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Choix Mangas / Animes
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Mangas (Scans FR)')),
                    selected: _selectedType == MediaType.manga,
                    selectedColor: AppTheme.accent,
                    backgroundColor: AppTheme.surface,
                    onSelected: (_) {
                      setState(() {
                        _selectedType = MediaType.manga;
                        _selectedSource = HybridService.defaultMangaSources.first;
                      });
                      _runSearch(_searchController.text);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Animes (4 Sources)')),
                    selected: _selectedType == MediaType.anime,
                    selectedColor: AppTheme.accentAnime,
                    backgroundColor: AppTheme.surface,
                    onSelected: (_) {
                      setState(() {
                        _selectedType = MediaType.anime;
                        _selectedSource = HybridService.defaultAnimeSources.first;
                      });
                      _runSearch(_searchController.text);
                    },
                  ),
                ),
              ],
            ),
          ),

          // Liste horizontale des sources actives
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _currentSources.length,
              itemBuilder: (context, index) {
                final src = _currentSources[index];
                final active = src.name == _selectedSource.name;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(src.name),
                    selected: active,
                    selectedColor: AppTheme.surfaceLight,
                    backgroundColor: AppTheme.surface,
                    checkmarkColor: AppTheme.accent,
                    onSelected: (_) {
                      setState(() => _selectedSource = src);
                      _runSearch(_searchController.text);
                    },
                  ),
                );
              },
            ),
          ),

          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _searchController,
              onSubmitted: _runSearch,
              decoration: InputDecoration(
                hintText: 'Rechercher un titre sur ${_selectedSource.name}...',
                filled: true,
                fillColor: AppTheme.surface,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: () => _runSearch(_searchController.text),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Résultats
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final item = _results[index];
                      return Card(
                        color: AppTheme.surface,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(item.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            item.synopsis,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailScreen(item: item),
                            ),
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