import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../data/models/list_model.dart';
import '../data/models/link_model.dart';

class LocalDatabaseService {
  static Database? _database;
  static const String _dbName = 'linkbook.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE lists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT,
        color TEXT DEFAULT 'purple',
        createdAt TEXT NOT NULL,
        orderIndex INTEGER DEFAULT 0,
        shareToken TEXT,
        shareMode TEXT DEFAULT 'private'
      )
    ''');

    await db.execute('''
      CREATE TABLE links (
        id TEXT PRIMARY KEY,
        listId TEXT,
        url TEXT NOT NULL,
        title TEXT NOT NULL,
        favicon TEXT,
        createdAt TEXT NOT NULL,
        isDeleted INTEGER DEFAULT 0,
        deletedAt TEXT,
        FOREIGN KEY (listId) REFERENCES lists (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_links_listId ON links (listId)');
    await db.execute('CREATE INDEX idx_links_isDeleted ON links (isDeleted)');
  }

  String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() +
        (DateTime.now().microsecond).toString();
  }

  Future<List<ListModel>> getAllLists() async {
    final db = await database;
    final maps = await db.query('lists', orderBy: 'orderIndex ASC');
    return maps.map((map) => ListModel(
      id: map['id'] as String,
      name: map['name'] as String,
      icon: map['icon'] as String?,
      color: map['color'] as String? ?? 'purple',
      createdAt: DateTime.parse(map['createdAt'] as String),
      order: map['orderIndex'] as int? ?? 0,
      shareToken: map['shareToken'] as String?,
      shareMode: map['shareMode'] as String? ?? 'private',
    )).toList();
  }

  Future<String> addList(ListModel list) async {
    final db = await database;
    final id = list.id ?? _generateId();
    
    await db.insert('lists', {
      'id': id,
      'name': list.name,
      'icon': list.icon,
      'color': list.color,
      'createdAt': list.createdAt.toIso8601String(),
      'orderIndex': list.order,
      'shareToken': list.shareToken,
      'shareMode': list.shareMode,
    });
    
    return id;
  }

  Future<void> updateList(ListModel list) async {
    final db = await database;
    await db.update(
      'lists',
      {
        'name': list.name,
        'icon': list.icon,
        'color': list.color,
        'orderIndex': list.order,
      },
      where: 'id = ?',
      whereArgs: [list.id],
    );
  }

  Future<void> deleteList(String listId) async {
    final db = await database;
    await db.delete('links', where: 'listId = ?', whereArgs: [listId]);
    await db.delete('lists', where: 'id = ?', whereArgs: [listId]);
  }

  Future<List<LinkModel>> getLinksForList(String? listId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps;

    if (listId != null) {
      maps = await db.query(
        'links',
        where: 'listId = ? AND isDeleted = 0',
        whereArgs: [listId],
        orderBy: 'createdAt DESC',
      );
    } else {
      maps = await db.query(
        'links',
        where: 'listId IS NULL AND isDeleted = 0',
        orderBy: 'createdAt DESC',
      );
    }

    return maps.map((map) => LinkModel(
      id: map['id'] as String,
      listId: map['listId'] as String?,
      url: map['url'] as String,
      title: map['title'] as String,
      favicon: map['favicon'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isDeleted: (map['isDeleted'] as int) == 1,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
    )).toList();
  }

  Future<List<LinkModel>> getAllLinks() async {
    final db = await database;
    final maps = await db.query(
      'links',
      where: 'isDeleted = 0',
      orderBy: 'createdAt DESC',
    );

    return maps.map((map) => LinkModel(
      id: map['id'] as String,
      listId: map['listId'] as String?,
      url: map['url'] as String,
      title: map['title'] as String,
      favicon: map['favicon'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isDeleted: (map['isDeleted'] as int) == 1,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
    )).toList();
  }

  Future<List<LinkModel>> getDeletedLinks() async {
    final db = await database;
    final maps = await db.query(
      'links',
      where: 'isDeleted = 1',
      orderBy: 'deletedAt DESC',
    );

    return maps.map((map) => LinkModel(
      id: map['id'] as String,
      listId: map['listId'] as String?,
      url: map['url'] as String,
      title: map['title'] as String,
      favicon: map['favicon'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isDeleted: true,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
    )).toList();
  }

  Future<String> addLink(LinkModel link) async {
    final db = await database;
    final id = link.id ?? _generateId();

    await db.insert('links', {
      'id': id,
      'listId': link.listId,
      'url': link.url,
      'title': link.title,
      'favicon': link.favicon,
      'createdAt': link.createdAt.toIso8601String(),
      'isDeleted': link.isDeleted ? 1 : 0,
      'deletedAt': link.deletedAt?.toIso8601String(),
    });

    return id;
  }

  Future<void> updateLink(LinkModel link) async {
    final db = await database;
    await db.update(
      'links',
      {
        'listId': link.listId,
        'url': link.url,
        'title': link.title,
        'favicon': link.favicon,
        'isDeleted': link.isDeleted ? 1 : 0,
        'deletedAt': link.deletedAt?.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [link.id],
    );
  }

  Future<void> deleteLink(String linkId) async {
    final db = await database;
    await db.delete('links', where: 'id = ?', whereArgs: [linkId]);
  }

  Future<void> softDeleteLink(String linkId) async {
    final db = await database;
    await db.update(
      'links',
      {
        'isDeleted': 1,
        'deletedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [linkId],
    );
  }

  Future<void> restoreLink(String linkId) async {
    final db = await database;
    await db.update(
      'links',
      {
        'isDeleted': 0,
        'deletedAt': null,
      },
      where: 'id = ?',
      whereArgs: [linkId],
    );
  }

  Future<int> getLinkCount(String? listId) async {
    final db = await database;
    final result = await db.rawQuery(
      listId != null
          ? 'SELECT COUNT(*) as count FROM links WHERE listId = ? AND isDeleted = 0'
          : 'SELECT COUNT(*) as count FROM links WHERE listId IS NULL AND isDeleted = 0',
      listId != null ? [listId] : null,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Map<String?, int>> getLinkCounts() async {
    final db = await database;
    final counts = <String?, int>{};

    final nullCount = await db.rawQuery(
      'SELECT COUNT(*) as count FROM links WHERE listId IS NULL AND isDeleted = 0',
    );
    counts[null] = Sqflite.firstIntValue(nullCount) ?? 0;

    final lists = await db.query('lists');
    for (final list in lists) {
      final listId = list['id'] as String;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM links WHERE listId = ? AND isDeleted = 0',
        [listId],
      );
      counts[listId] = Sqflite.firstIntValue(result) ?? 0;
    }

    return counts;
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('links');
    await db.delete('lists');
  }

  Future<List<ListModel>> exportToLists() async {
    return getAllLists();
  }

  Future<List<LinkModel>> exportToLinks() async {
    return getAllLinks();
  }
}
