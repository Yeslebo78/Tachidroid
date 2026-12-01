enum MediaType { manga, anime }

class ChapterOrEpisode {
  final String id;
  final String title;
  final String number;
  final bool isLocal;
  final String? localPath;
  final String? streamUrl;
  final List<String> pageUrls;

  ChapterOrEpisode({
    required this.id,
    required this.title,
    required this.number,
    this.isLocal = false,
    this.localPath,
    this.streamUrl,
    this.pageUrls = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'number': number,
        'isLocal': isLocal,
        'localPath': localPath,
        'streamUrl': streamUrl,
        'pageUrls': pageUrls,
      };

  factory ChapterOrEpisode.fromJson(Map<String, dynamic> json) =>
      ChapterOrEpisode(
        id: json['id'],
        title: json['title'],
        number: json['number'],
        isLocal: json['isLocal'] ?? false,
        localPath: json['localPath'],
        streamUrl: json['streamUrl'],
        pageUrls: List<String>.from(json['pageUrls'] ?? []),
      );
}

class MediaItem {
  final String id;
  final String title;
  final String synopsis;
  final String coverUrl;
  final MediaType type;
  final String sourceName;
  final String sourceUrl;
  final bool isLocal;
  final List<ChapterOrEpisode> items;

  MediaItem({
    required this.id,
    required this.title,
    required this.synopsis,
    required this.coverUrl,
    required this.type,
    required this.sourceName,
    this.sourceUrl = '',
    this.isLocal = false,
    this.items = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'synopsis': synopsis,
        'coverUrl': coverUrl,
        'type': type == MediaType.manga ? 'manga' : 'anime',
        'sourceName': sourceName,
        'sourceUrl': sourceUrl,
        'isLocal': isLocal,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'],
        title: json['title'],
        synopsis: json['synopsis'] ?? 'Aucune description disponible.',
        coverUrl: json['coverUrl'] ?? '',
        type: json['type'] == 'manga' ? MediaType.manga : MediaType.anime,
        sourceName: json['sourceName'] ?? 'Source FR',
        sourceUrl: json['sourceUrl'] ?? '',
        isLocal: json['isLocal'] ?? false,
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => ChapterOrEpisode.fromJson(e))
            .toList(),
      );
}