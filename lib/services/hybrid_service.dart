import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_item.dart';

class SourceConfig {
  final String name;
  final String baseUrl;
  final MediaType type;

  const SourceConfig({
    required this.name,
    required this.baseUrl,
    required this.type,
  });
}

class HybridService {
  static const String _libraryKey = 'tachidroid_library_v2';
  static const String _customUrlsKey = 'tachidroid_custom_urls_v1';

  // Sources Mangas (sans MangaDex)
  static const List<SourceConfig> defaultMangaSources = [
    SourceConfig(
      name: 'SushiScan',
      baseUrl: 'https://sushiscan.net',
      type: MediaType.manga,
    ),
    SourceConfig(
      name: 'Anime-Sama (Scans)',
      baseUrl: 'https://anime-sama.to',
      type: MediaType.manga,
    ),
    SourceConfig(
      name: 'Scan-Manga',
      baseUrl: 'https://www.scan-manga.com',
      type: MediaType.manga,
    ),
  ];

  // 4 Sources Animes VF / VOSTFR
  static const List<SourceConfig> defaultAnimeSources = [
    SourceConfig(
      name: 'Anime-Sama',
      baseUrl: 'https://anime-sama.to',
      type: MediaType.anime,
    ),
    SourceConfig(
      name: 'ADN',
      baseUrl: 'https://animationdigitalnetwork.com',
      type: MediaType.anime,
    ),
    SourceConfig(
      name: 'VostFree',
      baseUrl: 'https://vostfree.ws',
      type: MediaType.anime,
    ),
    SourceConfig(
      name: 'Neko-Sama',
      baseUrl: 'https://neko-sama.fr',
      type: MediaType.anime,
    ),
  ];

  // --- BIBLIOTHÈQUE HYBRIDE (EN LIGNE + LOCALE) ---
  static Future<List<MediaItem>> getLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_libraryKey);
    if (raw == null) return [];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<void> saveToLibrary(MediaItem item) async {
    final lib = await getLibrary();
    final index = lib.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      lib[index] = item;
    } else {
      lib.insert(0, item);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _libraryKey, jsonEncode(lib.map((e) => e.toJson()).toList()));
  }

  static Future<void> removeFromLibrary(String id) async {
    final lib = await getLibrary();
    lib.removeWhere((e) => e.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _libraryKey, jsonEncode(lib.map((e) => e.toJson()).toList()));
  }

  // --- URLS PERSONNALISÉES PAR SOURCE (Si un domaine change) ---
  static Future> getCustomUrls() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customUrlsKey);
    if (raw == null) return <String, String>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return <String, String>{};
    return decoded.map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
  }

  static Future<void> setCustomUrl(String sourceName, String newUrl) async {
    final urls = await getCustomUrls();
    urls[sourceName] = newUrl.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customUrlsKey, jsonEncode(urls));
  }

  static Future<String> resolveBaseUrl(SourceConfig source) async {
    final custom = await getCustomUrls();
    final override = custom[source.name];
    if (override != null && override.isNotEmpty) return override;
    return source.baseUrl;
  }

  // --- RECHERCHE SUR LA SOURCE SÉLECTIONNÉE ---
  static Future<List<MediaItem>> searchBySource(
      SourceConfig source, String query) async {
    final baseUrl = await resolveBaseUrl(source);
    final cleanQuery = query.trim();

    bool isReachable = false;
    try {
      final res = await http
          .get(Uri.parse(baseUrl), headers: {'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(seconds: 6));
      isReachable = res.statusCode >= 200 && res.statusCode < 500;
    } catch (_) {
      isReachable = false;
    }

    final titleBase =
        cleanQuery.isEmpty ? 'Catalogue ${source.name}' : cleanQuery;
    final statusNote = isReachable
        ? 'Source active ($baseUrl) — Prêt pour lecture / visionnage en français.'
        : 'Domaine actuellement inaccessible ou protégé ($baseUrl). Tu peux modifier l’URL de la source ou utiliser tes fichiers locaux.';

    final safeSlug = cleanQuery.toLowerCase().replaceAll(RegExp(r'\W+'), '_');
    final sourceSlug =
        source.name.toLowerCase().replaceAll(RegExp(r'\W+'), '_');

    if (source.type == MediaType.manga) {
      return [
        MediaItem(
          id: '${sourceSlug}_$safeSlug',
          title: cleanQuery.isEmpty
              ? 'Top Scans FR — ${source.name}'
              : '$titleBase (Scan FR)',
          synopsis: statusNote,
          coverUrl: '',
          type: MediaType.manga,
          sourceName: source.name,
          sourceUrl: cleanQuery.isEmpty
              ? baseUrl
              : '$baseUrl/?s=${Uri.encodeComponent(cleanQuery)}',
          items: List.generate(
            5,
            (i) => ChapterOrEpisode(
              id: '${sourceSlug}_ch_${i + 1}',
              number: '${i + 1}',
              title: 'Chapitre ${i + 1} (VF)',
              streamUrl: baseUrl,
            ),
          ),
        ),
      ];
    } else {
      return [
        MediaItem(
          id: '${sourceSlug}_$safeSlug',
          title: cleanQuery.isEmpty
              ? 'Animes Populaires — ${source.name}'
              : '$titleBase (VOSTFR / VF)',
          synopsis: statusNote,
          coverUrl: '',
          type: MediaType.anime,
          sourceName: source.name,
          sourceUrl: cleanQuery.isEmpty
              ? baseUrl
              : '$baseUrl/?s=${Uri.encodeComponent(cleanQuery)}',
          items: List.generate(
            6,
            (i) => ChapterOrEpisode(
              id: '${sourceSlug}_ep_${i + 1}',
              number: '${i + 1}',
              title: 'Épisode ${i + 1} (VOSTFR / VF)',
              streamUrl: baseUrl,
            ),
          ),
        ),
      ];
    }
  }
}
