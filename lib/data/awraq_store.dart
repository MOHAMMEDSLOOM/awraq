import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class AwraqStore {
  AwraqStore._();

  static final AwraqStore instance = AwraqStore._();

  static const int _databaseVersion = 1;
  static const String _databaseName = 'awraq_complete.db';

  final Uuid _uuid = const Uuid();

  Database? _database;

  String newId() => _uuid.v4();

  String _now() => DateTime.now().toIso8601String();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    final directory = await getDatabasesPath();
    final path = p.join(directory, _databaseName);

    _database = await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );

    return _database!;
  }

  Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE sections (
        id TEXT PRIMARY KEY,
        parent_id TEXT,
        name TEXT NOT NULL,
        color TEXT NOT NULL DEFAULT '#0B6B4F',
        icon TEXT NOT NULL DEFAULT 'folder',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0,
        locked INTEGER NOT NULL DEFAULT 0,
        password_hash TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE notebooks (
        id TEXT PRIMARY KEY,
        section_id TEXT NOT NULL,
        name TEXT NOT NULL,
        color TEXT NOT NULL DEFAULT '#0B6B4F',
        icon TEXT NOT NULL DEFAULT 'book',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0,
        locked INTEGER NOT NULL DEFAULT 0,
        password_hash TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(section_id) REFERENCES sections(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        section_id TEXT,
        notebook_id TEXT,
        title TEXT NOT NULL DEFAULT '',
        content_json TEXT NOT NULL DEFAULT '',
        content_text TEXT NOT NULL DEFAULT '',
        tags_json TEXT NOT NULL DEFAULT '[]',
        color TEXT NOT NULL DEFAULT '#FFFFFF',
        pinned INTEGER NOT NULL DEFAULT 0,
        favorite INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0,
        locked INTEGER NOT NULL DEFAULT 0,
        password_hash TEXT,
        reminder_at TEXT,
        reminder_repeat TEXT NOT NULL DEFAULT 'none',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        word_count INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(section_id) REFERENCES sections(id),
        FOREIGN KEY(notebook_id) REFERENCES notebooks(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE attachments (
        id TEXT PRIMARY KEY,
        note_id TEXT NOT NULL,
        name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        mime_type TEXT,
        file_size INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY(note_id) REFERENCES notes(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE revisions (
        id TEXT PRIMARY KEY,
        note_id TEXT NOT NULL,
        title TEXT NOT NULL DEFAULT '',
        content_json TEXT NOT NULL DEFAULT '',
        content_text TEXT NOT NULL DEFAULT '',
        tags_json TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL,
        FOREIGN KEY(note_id) REFERENCES notes(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE activity (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        action TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_sections_parent ON sections(parent_id)',
    );

    await db.execute(
      'CREATE INDEX idx_notebooks_section ON notebooks(section_id)',
    );

    await db.execute(
      'CREATE INDEX idx_notes_notebook ON notes(notebook_id)',
    );

    await db.execute(
      'CREATE INDEX idx_notes_section ON notes(section_id)',
    );

    await db.execute(
      'CREATE INDEX idx_notes_updated ON notes(updated_at)',
    );

    await _insertDefaultData(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // ستضاف هنا ترقيات قاعدة البيانات عند تطوير إصدارات التطبيق.
  }

  Future<void> _insertDefaultData(Database db) async {
    final now = _now();

    final defaults = [
      {
        'name': 'أفكار',
        'color': '#F2C94C',
        'icon': 'lightbulb',
      },
      {
        'name': 'متابعة',
        'color': '#27AE60',
        'icon': 'check_circle',
      },
      {
        'name': 'يوميات',
        'color': '#9B51E0',
        'icon': 'book',
      },
    ];

    for (final item in defaults) {
      final id = newId();

      await db.insert('sections', {
        'id': id,
        'parent_id': null,
        'name': item['name'],
        'color': item['color'],
        'icon': item['icon'],
        'created_at': now,
        'updated_at': now,
      });
    }

    await db.insert(
      'app_settings',
      {
        'setting_key': 'theme',
        'setting_value': 'system',
      },
    );

    await db.insert(
      'app_settings',
      {
        'setting_key': 'primary_color',
        'setting_value': '#0B6B4F',
      },
    );

    await db.insert(
      'app_settings',
      {
        'setting_key': 'font_size',
        'setting_value': '16',
      },
    );

    await db.insert(
      'app_settings',
      {
        'setting_key': 'view_mode',
        'setting_value': 'grid',
      },
    );
  }

  // =========================
  // الأقسام
  // =========================

  Future<String> addSection({
    required String name,
    String? parentId,
    String color = '#0B6B4F',
    String icon = 'folder',
  }) async {
    final db = await database;
    final id = newId();
    final now = _now();

    await db.insert('sections', {
      'id': id,
      'parent_id': parentId,
      'name': name.trim(),
      'color': color,
      'icon': icon,
      'created_at': now,
      'updated_at': now,
    });

    await _log('section', id, 'create');

    return id;
  }

  Future<List<Map<String, dynamic>>> getSections({
    String? parentId,
    bool includeArchived = false,
    bool includeDeleted = false,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final args = <Object?>[];

    if (parentId == null) {
      conditions.add('parent_id IS NULL');
    } else {
      conditions.add('parent_id = ?');
      args.add(parentId);
    }

    if (!includeArchived) {
      conditions.add('archived = 0');
    }

    if (!includeDeleted) {
      conditions.add('deleted = 0');
    }

    return db.query(
      'sections',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'sort_order ASC, created_at ASC',
    );
  }

  Future<void> updateSection(
    String id, {
    String? name,
    String? color,
    String? icon,
    String? parentId,
  }) async {
    final db = await database;

    final values = <String, Object?>{
      'updated_at': _now(),
    };

    if (name != null) values['name'] = name.trim();
    if (color != null) values['color'] = color;
    if (icon != null) values['icon'] = icon;
    if (parentId != null) values['parent_id'] = parentId;

    await db.update(
      'sections',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );

    await _log('section', id, 'update');
  }

  Future<void> setSectionArchived(
    String id,
    bool archived,
  ) async {
    final db = await database;

    await db.update(
      'sections',
      {
        'archived': archived ? 1 : 0,
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    await _log(
      'section',
      id,
      archived ? 'archive' : 'restore',
    );
  }

  Future<void> setSectionDeleted(
    String id,
    bool deleted,
  ) async {
    final db = await database;

    await db.update(
      'sections',
      {
        'deleted': deleted ? 1 : 0,
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    await _log(
      'section',
      id,
      deleted ? 'delete' : 'restore',
    );
  }

  // =========================
  // الدفاتر
  // =========================

  Future<String> addNotebook({
    required String sectionId,
    required String name,
    String color = '#0B6B4F',
    String icon = 'book',
  }) async {
    final db = await database;
    final id = newId();
    final now = _now();

    await db.insert('notebooks', {
      'id': id,
      'section_id': sectionId,
      'name': name.trim(),
      'color': color,
      'icon': icon,
      'created_at': now,
      'updated_at': now,
    });

    await _log('notebook', id, 'create');

    return id;
  }

  Future<List<Map<String, dynamic>>> getNotebooks(
    String sectionId, {
    bool includeArchived = false,
    bool includeDeleted = false,
  }) async {
    final db = await database;

    final conditions = ['section_id = ?'];
    final args = <Object?>[sectionId];

    if (!includeArchived) conditions.add('archived = 0');
    if (!includeDeleted) conditions.add('deleted = 0');

    return db.query(
      'notebooks',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'sort_order ASC, created_at DESC',
    );
  }

  Future<void> updateNotebook(
    String id, {
    String? name,
    String? color,
    String? icon,
  }) async {
    final db = await database;

    final values = <String, Object?>{
      'updated_at': _now(),
    };

    if (name != null) values['name'] = name.trim();
    if (color != null) values['color'] = color;
    if (icon != null) values['icon'] = icon;

    await db.update(
      'notebooks',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );

    await _log('notebook', id, 'update');
  }

  // =========================
  // الأوراق
  // =========================

  Future<String> addNote({
    String? sectionId,
    String? notebookId,
    String title = '',
    String contentJson = '',
    String contentText = '',
    List<String> tags = const [],
    String color = '#FFFFFF',
  }) async {
    final db = await database;
    final id = newId();
    final now = _now();

    await db.insert('notes', {
      'id': id,
      'section_id': sectionId,
      'notebook_id': notebookId,
      'title': title,
      'content_json': contentJson,
      'content_text': contentText,
      'tags_json': jsonEncode(tags),
      'color': color,
      'created_at': now,
      'updated_at': now,
      'word_count': _countWords('$title $contentText'),
    });

    await _log('note', id, 'create');

    return id;
  }

  Future<Map<String, dynamic>?> getNote(String id) async {
    final db = await database;

    final result = await db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  Future<List<Map<String, dynamic>>> getNotes({
    String? notebookId,
    String? sectionId,
    bool includeArchived = false,
    bool includeDeleted = false,
    bool includeLocked = false,
    bool? pinned,
    bool? favorite,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final args = <Object?>[];

    if (notebookId != null) {
      conditions.add('notebook_id = ?');
      args.add(notebookId);
    }

    if (sectionId != null) {
      conditions.add('section_id = ?');
      args.add(sectionId);
    }

    if (!includeArchived) conditions.add('archived = 0');
    if (!includeDeleted) conditions.add('deleted = 0');
    if (!includeLocked) conditions.add('locked = 0');

    if (pinned != null) {
      conditions.add('pinned = ?');
      args.add(pinned ? 1 : 0);
    }

    if (favorite != null) {
      conditions.add('favorite = ?');
      args.add(favorite ? 1 : 0);
    }

    return db.query(
      'notes',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'pinned DESC, updated_at DESC',
    );
  }

    // =========================
  // تحديث الورقة والحفظ التلقائي
  // =========================

  Future<void> updateNote({
    required String id,
    required String title,
    required String contentJson,
    required String contentText,
    required List<String> tags,
    required String color,
  }) async {
    final db = await database;
    final now = _now();
    final tagsJson = jsonEncode(tags);
    final wordCount = _countWords('$title $contentText');

    bool changed = false;

    await db.transaction((txn) async {
      final results = await txn.query(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (results.isEmpty) {
        throw StateError('الورقة غير موجودة');
      }

      final oldNote = results.first;

      final contentChanged =
          oldNote['title'] != title ||
          oldNote['content_json'] != contentJson ||
          oldNote['content_text'] != contentText ||
          oldNote['tags_json'] != tagsJson;

      changed =
          contentChanged ||
          oldNote['color'] != color;

      if (!changed) return;

      // حفظ النسخة السابقة عند تغير المحتوى
      if (contentChanged) {
        await txn.insert('revisions', {
          'id': newId(),
          'note_id': id,
          'title': oldNote['title'] ?? '',
          'content_json': oldNote['content_json'] ?? '',
          'content_text': oldNote['content_text'] ?? '',
          'tags_json': oldNote['tags_json'] ?? '[]',
          'created_at': now,
        });
      }

      // تحديث بيانات الورقة
      await txn.update(
        'notes',
        {
          'title': title,
          'content_json': contentJson,
          'content_text': contentText,
          'tags_json': tagsJson,
          'color': color,
          'word_count': wordCount,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    if (changed) {
      await _log('note', id, 'update');
    }
  }

  Future<void> setNoteFlag(
    String id,
    String flag,
    bool value,
  ) async {
    const allowed = [
      'pinned',
      'favorite',
      'archived',
      'deleted',
      'locked',
    ];

    if (!allowed.contains(flag)) {
      throw ArgumentError('خاصية غير مسموح بها');
    }

    final db = await database;

    await db.update(
      'notes',
      {
        flag: value ? 1 : 0,
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    await _log('note', id, '$flag:${value ? 1 : 0}');
  }

  Future<void> moveNote(
    String noteId, {
    String? sectionId,
    String? notebookId,
  }) async {
    final db = await database;

    await db.update(
      'notes',
      {
        'section_id': sectionId,
        'notebook_id': notebookId,
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [noteId],
    );

    await _log('note', noteId, 'move');
  }

  Future<void> permanentlyDeleteNote(String id) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete(
        'attachments',
        where: 'note_id = ?',
        whereArgs: [id],
      );

      await txn.delete(
        'revisions',
        where: 'note_id = ?',
        whereArgs: [id],
      );

      await txn.delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    await _log('note', id, 'permanent_delete');
  }

    // =========================
  // البحث المتقدم والفلاتر
  // =========================

  Future<List<Map<String, dynamic>>> searchNotes(
    String query, {
    String? sectionId,
    bool includeArchived = false,
    String? color,
    bool? pinned,
    bool? favorite,
    String? tag,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final db = await database;

    final conditions = <String>[
      'deleted = 0',
      'locked = 0',
    ];

    final args = <Object?>[];

    final searchText = query.trim();

    if (searchText.isNotEmpty) {
      conditions.add('''
        (
          title LIKE ?
          OR content_text LIKE ?
          OR tags_json LIKE ?
        )
      ''');

      final pattern = '%$searchText%';

      args.addAll([
        pattern,
        pattern,
        pattern,
      ]);
    }

    if (!includeArchived) {
      conditions.add('archived = 0');
    }

    if (sectionId != null && sectionId.isNotEmpty) {
      conditions.add('section_id = ?');
      args.add(sectionId);
    }

    if (color != null && color.isNotEmpty) {
      conditions.add('color = ?');
      args.add(color);
    }

    if (pinned != null) {
      conditions.add('pinned = ?');
      args.add(pinned ? 1 : 0);
    }

    if (favorite != null) {
      conditions.add('favorite = ?');
      args.add(favorite ? 1 : 0);
    }

    if (tag != null && tag.trim().isNotEmpty) {
      conditions.add('tags_json LIKE ?');
      args.add('%${tag.trim()}%');
    }

    if (fromDate != null) {
      conditions.add('updated_at >= ?');
      args.add(fromDate.toIso8601String());
    }

    if (toDate != null) {
      final endOfDay = DateTime(
        toDate.year,
        toDate.month,
        toDate.day,
        23,
        59,
        59,
        999,
      );

      conditions.add('updated_at <= ?');
      args.add(endOfDay.toIso8601String());
    }

    return db.query(
      'notes',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'pinned DESC, updated_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getAllNoteColors() async {
    final db = await database;

    return db.rawQuery('''
      SELECT DISTINCT color
      FROM notes
      WHERE deleted = 0
        AND archived = 0
        AND locked = 0
      ORDER BY color ASC
    ''');
  }

  Future<List<Map<String, dynamic>>> getSearchSections() async {
    final db = await database;

    return db.query(
      'sections',
      columns: ['id', 'name', 'color', 'icon'],
      where: 'deleted = 0 AND archived = 0 AND locked = 0',
      orderBy: 'name ASC',
    );
  }

  // =========================
  // سجل التعديلات
  // =========================

  Future<void> _saveRevision(
    Map<String, dynamic> note,
  ) async {
    final db = await database;

    await db.insert('revisions', {
      'id': newId(),
      'note_id': note['id'],
      'title': note['title'],
      'content_json': note['content_json'],
      'content_text': note['content_text'],
      'tags_json': note['tags_json'],
      'created_at': _now(),
    });
  }

  Future<List<Map<String, dynamic>>> getRevisions(
    String noteId,
  ) async {
    final db = await database;

    return db.query(
      'revisions',
      where: 'note_id = ?',
      whereArgs: [noteId],
      orderBy: 'created_at DESC',
    );
  }

  Future<void> restoreRevision(
    String revisionId,
  ) async {
    final db = await database;

    final revisions = await db.query(
      'revisions',
      where: 'id = ?',
      whereArgs: [revisionId],
      limit: 1,
    );

    if (revisions.isEmpty) return;

    final revision = revisions.first;

    await db.update(
      'notes',
      {
        'title': revision['title'],
        'content_json': revision['content_json'],
        'content_text': revision['content_text'],
        'tags_json': revision['tags_json'],
        'updated_at': _now(),
      },
      where: 'id = ?',
      whereArgs: [revision['note_id']],
    );

    await _log('note', revision['note_id'].toString(), 'revision_restore');
  }

  // =========================
  // المرفقات
  // =========================

  Future<String> addAttachment({
    required String noteId,
    required String name,
    required String filePath,
    String? mimeType,
    int fileSize = 0,
  }) async {
    final db = await database;
    final id = newId();

    await db.insert('attachments', {
      'id': id,
      'note_id': noteId,
      'name': name,
      'file_path': filePath,
      'mime_type': mimeType,
      'file_size': fileSize,
      'created_at': _now(),
    });

    return id;
  }

  Future<List<Map<String, dynamic>>> getAttachments(
    String noteId,
  ) async {
    final db = await database;

    return db.query(
      'attachments',
      where: 'note_id = ?',
      whereArgs: [noteId],
      orderBy: 'created_at ASC',
    );
  }

  Future<void> deleteAttachment(String id) async {
    final db = await database;

    await db.delete(
      'attachments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================
  // الإعدادات
  // =========================

  Future<void> setSetting(
    String key,
    String value,
  ) async {
    final db = await database;

    await db.insert(
      'app_settings',
      {
        'setting_key': key,
        'setting_value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await database;

    final result = await db.query(
      'app_settings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first['setting_value'] as String;
  }

  // =========================
  // الإحصاءات
  // =========================

  Future<Map<String, int>> getStatistics() async {
    final db = await database;

    Future<int> count(
      String table, {
      String? where,
    }) async {
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $table'
        '${where == null ? '' : ' WHERE $where'}',
      );

      return (result.first['total'] as int?) ?? 0;
    }

    final words = await db.rawQuery(
      'SELECT SUM(word_count) AS total FROM notes '
      'WHERE deleted = 0 AND archived = 0',
    );

    return {
      'sections': await count('sections', where: 'deleted = 0'),
      'notebooks': await count('notebooks', where: 'deleted = 0'),
      'notes': await count('notes', where: 'deleted = 0 AND archived = 0'),
      'archived': await count('notes', where: 'archived = 1 AND deleted = 0'),
      'deleted': await count('notes', where: 'deleted = 1'),
      'pinned': await count('notes', where: 'pinned = 1 AND deleted = 0'),
      'favorite': await count('notes', where: 'favorite = 1 AND deleted = 0'),
      'words': (words.first['total'] as int?) ?? 0,
    };
  }

  // =========================
  // سجل النشاط
  // =========================

  Future<void> _log(
    String type,
    String id,
    String action,
  ) async {
    final db = await database;

    await db.insert('activity', {
      'id': newId(),
      'entity_type': type,
      'entity_id': id,
      'action': action,
      'created_at': _now(),
    });
  }

  Future<List<Map<String, dynamic>>> getActivity({
    int limit = 100,
  }) async {
    final db = await database;

    return db.query(
      'activity',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  int _countWords(String text) {
    final trimmed = text.trim();

    if (trimmed.isEmpty) return 0;

    return trimmed
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }

  // =========================
  // إغلاق قاعدة البيانات
  // =========================

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }

    _database = null;
  }
}
