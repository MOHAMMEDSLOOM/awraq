class AwraqSection {
  final String id;
  final String? parentId;
  final String name;
  final String color;
  final String icon;
  final bool archived;
  final bool deleted;
  final bool locked;

  const AwraqSection({
    required this.id,
    this.parentId,
    required this.name,
    required this.color,
    required this.icon,
    this.archived = false,
    this.deleted = false,
    this.locked = false,
  });

  factory AwraqSection.fromMap(Map<String, dynamic> map) {
    return AwraqSection(
      id: map['id'] as String,
      parentId: map['parent_id'] as String?,
      name: map['name'] as String,
      color: map['color'] as String,
      icon: map['icon'] as String,
      archived: map['archived'] == 1,
      deleted: map['deleted'] == 1,
      locked: map['locked'] == 1,
    );
  }
}

class AwraqNotebook {
  final String id;
  final String sectionId;
  final String name;
  final String color;
  final String icon;
  final bool archived;
  final bool deleted;
  final bool locked;

  const AwraqNotebook({
    required this.id,
    required this.sectionId,
    required this.name,
    required this.color,
    required this.icon,
    this.archived = false,
    this.deleted = false,
    this.locked = false,
  });

  factory AwraqNotebook.fromMap(Map<String, dynamic> map) {
    return AwraqNotebook(
      id: map['id'] as String,
      sectionId: map['section_id'] as String,
      name: map['name'] as String,
      color: map['color'] as String,
      icon: map['icon'] as String,
      archived: map['archived'] == 1,
      deleted: map['deleted'] == 1,
      locked: map['locked'] == 1,
    );
  }
}

class AwraqNote {
  final String id;
  final String? sectionId;
  final String? notebookId;
  final String title;
  final String contentText;
  final String contentJson;
  final List<String> tags;
  final String color;
  final bool pinned;
  final bool favorite;
  final bool archived;
  final bool deleted;
  final bool locked;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int wordCount;

  const AwraqNote({
    required this.id,
    this.sectionId,
    this.notebookId,
    required this.title,
    required this.contentText,
    required this.contentJson,
    required this.tags,
    required this.color,
    required this.pinned,
    required this.favorite,
    required this.archived,
    required this.deleted,
    required this.locked,
    required this.createdAt,
    required this.updatedAt,
    required this.wordCount,
  });

  factory AwraqNote.fromMap(Map<String, dynamic> map) {
    final rawTags = map['tags_json'] as String? ?? '[]';

    List<String> tags = [];

    try {
      final decoded = rawTags.isEmpty
          ? []
          : List<dynamic>.from(
              Uri.decodeComponent(rawTags) == rawTags
                  ? _decodeJson(rawTags)
                  : _decodeJson(rawTags),
            );

      tags = decoded.map((e) => e.toString()).toList();
    } catch (_) {
      tags = [];
    }

    return AwraqNote(
      id: map['id'] as String,
      sectionId: map['section_id'] as String?,
      notebookId: map['notebook_id'] as String?,
      title: map['title'] as String? ?? '',
      contentText: map['content_text'] as String? ?? '',
      contentJson: map['content_json'] as String? ?? '',
      tags: tags,
      color: map['color'] as String? ?? '#FFFFFF',
      pinned: map['pinned'] == 1,
      favorite: map['favorite'] == 1,
      archived: map['archived'] == 1,
      deleted: map['deleted'] == 1,
      locked: map['locked'] == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      wordCount: map['word_count'] as int? ?? 0,
    );
  }

  static dynamic _decodeJson(String value) {
    return const JsonDecoder().convert(value);
  }
}
