import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_stats.dart';
import '../models/journal_entry.dart';
import '../models/tag_model.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'journal.db');

    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE journal_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        mood TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        word_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE entry_tags (
        entry_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (entry_id, tag_id),
        FOREIGN KEY (entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_entries_created_at ON journal_entries(created_at)');
    await db.execute('CREATE INDEX idx_entries_mood ON journal_entries(mood)');
    await db.execute('CREATE INDEX idx_tags_name ON tags(name)');

    await _seedInitialTags(db);
  }

  Future<void> _seedInitialTags(Database db) async {
    final now = DateTime.now().toIso8601String();
    const initialTags = [
      {'name': 'Робота', 'color': '#3B82F6'},
      {'name': 'Навчання', 'color': '#8B5CF6'},
      {'name': 'Сімʼя', 'color': '#10B981'},
      {'name': 'Ідеї', 'color': '#F59E0B'},
      {'name': 'Подорожі', 'color': '#EC4899'},
    ];

    for (final tag in initialTags) {
      await db.insert('tags', {
        'name': tag['name'],
        'color': tag['color'],
        'created_at': now,
      });
    }
  }

  int calculateWordCount(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return 0;
    return normalized.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
  }

  Future<int> insertTag(TagModel tag) async {
    final db = await database;
    try {
      return await db.insert('tags', tag.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    } catch (e) {
      throw Exception('Не вдалося створити тег: $e');
    }
  }

  Future<List<TagModel>> getAllTags() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT t.*, COUNT(et.entry_id) as usage_count
      FROM tags t
      LEFT JOIN entry_tags et ON t.id = et.tag_id
      GROUP BY t.id
      ORDER BY t.name COLLATE NOCASE ASC
    ''');
    return result.map(TagModel.fromMap).toList();
  }

  Future<int> updateTag(TagModel tag) async {
    final db = await database;
    if (tag.id == null) throw Exception('Tag id is required for update');
    return db.update('tags', tag.toMap(), where: 'id = ?', whereArgs: [tag.id]);
  }

  Future<int> deleteTag(int id) async {
    final db = await database;
    return db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TagModel>> getTagsForEntry(int entryId, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await database;
    final result = await exec.rawQuery('''
      SELECT t.*
      FROM tags t
      INNER JOIN entry_tags et ON t.id = et.tag_id
      WHERE et.entry_id = ?
      ORDER BY t.name COLLATE NOCASE ASC
    ''', [entryId]);
    return result.map(TagModel.fromMap).toList();
  }

  Future<int> insertEntry(JournalEntry entry, List<int> tagIds) async {
    final db = await database;
    try {
      return await db.transaction((txn) async {
        final entryId = await txn.insert('journal_entries', entry.toMap());
        for (final tagId in tagIds.toSet()) {
          await txn.insert('entry_tags', {'entry_id': entryId, 'tag_id': tagId});
        }
        return entryId;
      });
    } catch (e) {
      throw Exception('Не вдалося зберегти запис: $e');
    }
  }

  Future<int> updateEntry(JournalEntry entry, List<int> tagIds) async {
    final db = await database;
    if (entry.id == null) throw Exception('Entry id is required for update');

    return db.transaction((txn) async {
      final count = await txn.update(
        'journal_entries',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );

      await txn.delete('entry_tags', where: 'entry_id = ?', whereArgs: [entry.id]);
      for (final tagId in tagIds.toSet()) {
        await txn.insert('entry_tags', {'entry_id': entry.id, 'tag_id': tagId});
      }
      return count;
    });
  }

  Future<int> deleteEntry(int id) async {
    final db = await database;
    return db.delete('journal_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleFavorite(JournalEntry entry) async {
    if (entry.id == null) return;
    final db = await database;
    await db.update(
      'journal_entries',
      {
        'is_favorite': entry.isFavorite ? 0 : 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<JournalEntry?> getEntryById(int id) async {
    final db = await database;
    final result = await db.query('journal_entries', where: 'id = ?', whereArgs: [id], limit: 1);
    if (result.isEmpty) return null;
    final tags = await getTagsForEntry(id);
    return JournalEntry.fromMap(result.first, tags: tags);
  }

  Future<List<JournalEntry>> getEntries({
    String searchQuery = '',
    String? mood,
    int? tagId,
    bool favoritesOnly = false,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final args = <Object?>[];
    final joinTag = tagId != null;

    if (searchQuery.trim().isNotEmpty) {
      conditions.add('(je.title LIKE ? OR je.content LIKE ?)');
      args.add('%${searchQuery.trim()}%');
      args.add('%${searchQuery.trim()}%');
    }
    if (mood != null && mood.isNotEmpty) {
      conditions.add('je.mood = ?');
      args.add(mood);
    }
    if (favoritesOnly) {
      conditions.add('je.is_favorite = 1');
    }
    if (tagId != null) {
      conditions.add('etf.tag_id = ?');
      args.add(tagId);
    }

    final query = StringBuffer()
      ..writeln('SELECT DISTINCT je.* FROM journal_entries je')
      ..writeln(joinTag ? 'INNER JOIN entry_tags etf ON je.id = etf.entry_id' : '')
      ..writeln(conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '')
      ..writeln('ORDER BY datetime(je.created_at) DESC');

    final entryMaps = await db.rawQuery(query.toString(), args);
    final entries = <JournalEntry>[];

    for (final map in entryMaps) {
      final entryId = map['id'] as int;
      final tags = await getTagsForEntry(entryId);
      entries.add(JournalEntry.fromMap(map, tags: tags));
    }

    return entries;
  }

  Future<Map<DateTime, List<JournalEntry>>> getEntriesGroupedByDate({
    String searchQuery = '',
    String? mood,
    int? tagId,
    bool favoritesOnly = false,
  }) async {
    final entries = await getEntries(
      searchQuery: searchQuery,
      mood: mood,
      tagId: tagId,
      favoritesOnly: favoritesOnly,
    );

    final grouped = <DateTime, List<JournalEntry>>{};
    for (final entry in entries) {
      final key = DateTime(entry.createdAt.year, entry.createdAt.month, entry.createdAt.day);
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    return grouped;
  }

  Future<Map<DateTime, List<JournalEntry>>> getEntriesForMonth(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    final result = await db.query(
      'journal_entries',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'datetime(created_at) DESC',
    );

    final map = <DateTime, List<JournalEntry>>{};
    for (final row in result) {
      final entryId = row['id'] as int;
      final tags = await getTagsForEntry(entryId);
      final entry = JournalEntry.fromMap(row, tags: tags);
      final day = DateTime(entry.createdAt.year, entry.createdAt.month, entry.createdAt.day);
      map.putIfAbsent(day, () => []).add(entry);
    }
    return map;
  }

  Future<AppStats> getStatistics() async {
    final db = await database;

    final totalResult = await db.rawQuery('SELECT COUNT(*) as total FROM journal_entries');
    final totalEntries = Sqflite.firstIntValue(totalResult) ?? 0;

    final moodRows = await db.rawQuery('''
      SELECT mood, COUNT(*) as count
      FROM journal_entries
      GROUP BY mood
      ORDER BY count DESC
    ''');
    final moodBreakdown = {
      for (final row in moodRows) row['mood'] as String: row['count'] as int,
    };

    final monthRows = await db.rawQuery('''
      SELECT strftime('%Y-%m', created_at) as month_key, COUNT(*) as count
      FROM journal_entries
      GROUP BY month_key
      ORDER BY month_key DESC
    ''');
    final entriesPerMonth = {
      for (final row in monthRows) row['month_key'] as String: row['count'] as int,
    };

    final tagsRows = await db.rawQuery('''
      SELECT t.name, t.color, COUNT(et.entry_id) as count
      FROM tags t
      LEFT JOIN entry_tags et ON t.id = et.tag_id
      GROUP BY t.id
      HAVING count > 0
      ORDER BY count DESC, t.name ASC
      LIMIT 5
    ''');
    final mostUsedTags = tagsRows
        .map((row) => {
              'name': row['name'],
              'color': row['color'],
              'count': row['count'],
            })
        .toList();

    final streak = await _calculateWritingStreak();

    return AppStats(
      totalEntries: totalEntries,
      moodBreakdown: moodBreakdown,
      entriesPerMonth: entriesPerMonth,
      mostUsedTags: mostUsedTags,
      writingStreak: streak,
    );
  }

  Future<int> _calculateWritingStreak() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT date(created_at) as day
      FROM journal_entries
      ORDER BY day DESC
    ''');

    if (rows.isEmpty) return 0;

    final uniqueDays = rows.map((row) => DateTime.parse(row['day'] as String)).toList();
    final today = DateTime.now();
    DateTime cursor = DateTime(today.year, today.month, today.day);
    int streak = 0;

    final firstDay = uniqueDays.first;
    final firstNormalized = DateTime(firstDay.year, firstDay.month, firstDay.day);
    final diff = cursor.difference(firstNormalized).inDays;

    if (diff > 1) return 0;
    if (diff == 1) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    for (final day in uniqueDays) {
      final normalized = DateTime(day.year, day.month, day.day);
      if (normalized == cursor) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (normalized.isBefore(cursor)) {
        break;
      }
    }

    return streak;
  }
}
