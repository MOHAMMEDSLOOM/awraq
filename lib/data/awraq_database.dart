import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AwraqDatabase {
  AwraqDatabase._();
  static final instance = AwraqDatabase._();
  Database? _db;
  final _uuid = const Uuid();
  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(p.join(root, 'awraq.db'), version: 1, onCreate: (db, version) async {
      await db.execute('''CREATE TABLE sections(id TEXT PRIMARY KEY, parent_id TEXT, name TEXT NOT NULL, color INTEGER NOT NULL, icon TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, archived INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0, locked INTEGER NOT NULL DEFAULT 0, pin TEXT)''');
      await db.execute('''CREATE TABLE notebooks(id TEXT PRIMARY KEY, section_id TEXT NOT NULL, name TEXT NOT NULL, color INTEGER NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0)''');
      await db.execute('''CREATE TABLE notes(id TEXT PRIMARY KEY, section_id TEXT, notebook_id TEXT, title TEXT NOT NULL, content TEXT NOT NULL, tags TEXT NOT NULL DEFAULT '', color INTEGER NOT NULL, pinned INTEGER NOT NULL DEFAULT 0, favorite INTEGER NOT NULL DEFAULT 0, archived INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0, locked INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, reminder_at TEXT)''');
      await db.execute('''CREATE TABLE revisions(id TEXT PRIMARY KEY, note_id TEXT NOT NULL, title TEXT NOT NULL, content TEXT NOT NULL, saved_at TEXT NOT NULL)''');
      await db.insert('sections', {'id':'ideas','name':'أفكار','parent_id':null,'color':0xFFFFC857,'icon':'lightbulb','created_at':DateTime.now().toIso8601String(),'updated_at':DateTime.now().toIso8601String()});
      await db.insert('sections', {'id':'follow','name':'متابعة','parent_id':null,'color':0xFF43A982,'icon':'check','created_at':DateTime.now().toIso8601String(),'updated_at':DateTime.now().toIso8601String()});
      await db.insert('sections', {'id':'diary','name':'يوميات','parent_id':null,'color':0xFF9B82D8,'icon':'book','created_at':DateTime.now().toIso8601String(),'updated_at':DateTime.now().toIso8601String()});
      await db.insert('notes', {'id':const Uuid().v4(),'section_id':'ideas','title':'مرحباً بك في أوراق','content':'هذه ورقتك الأولى. دوّن أفكارك ورتّبها بهدوء. يمكنك تعديلها أو حذفها.','tags':'بداية','color':0xFFFFF1CC,'created_at':DateTime.now().toIso8601String(),'updated_at':DateTime.now().toIso8601String()});
    });
    return _db!;
  }
  String id() => _uuid.v4();
  Future<List<Map<String,Object?>>> sections({bool includeArchived=false}) async => (await database).query('sections', where: includeArchived ? 'deleted=0' : 'deleted=0 AND archived=0', orderBy:'created_at');
  Future<List<Map<String,Object?>>> notes({String? query, bool archived=false, bool deleted=false}) async {
    final db=await database; final where=StringBuffer('deleted=? AND archived=?'); final args=<Object?>[deleted?1:0,archived?1:0];
    if(query!=null && query.trim().isNotEmpty){where.write(' AND (title LIKE ? OR content LIKE ? OR tags LIKE ?)'); final q='%${query.trim()}%'; args.addAll([q,q,q]);}
    return db.query('notes',where:where.toString(),whereArgs:args,orderBy:'pinned DESC, updated_at DESC');
  }
  Future<void> saveNote(Map<String,Object?> note) async {
    final db=await database; final now=DateTime.now().toIso8601String();
    if(note['id']==null || note['id']=='') note['id']=id();
    final existing=await db.query('notes',where:'id=?',whereArgs:[note['id']]);
    if(existing.isNotEmpty){await db.insert('revisions',{'id':id(),'note_id':note['id'],'title':existing.first['title'],'content':existing.first['content'],'saved_at':now});}
    note['updated_at']=now; note.putIfAbsent('created_at',()=>now);
    await db.insert('notes',note,conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<void> addSection(String name,{String? parentId,int color=0xFF0B6B4F}) async {final now=DateTime.now().toIso8601String(); await (await database).insert('sections',{'id':id(),'parent_id':parentId,'name':name,'color':color,'icon':'folder','created_at':now,'updated_at':now});}
  Future<void> addNotebook(String sectionId,String name) async {final now=DateTime.now().toIso8601String(); await (await database).insert('notebooks',{'id':id(),'section_id':sectionId,'name':name,'color':0xFF0B6B4F,'created_at':now,'updated_at':now});}
  Future<void> softDelete(String id) async => (await database).update('notes',{'deleted':1,'updated_at':DateTime.now().toIso8601String()},where:'id=?',whereArgs:[id]);
  Future<void> archive(String id,bool value) async => (await database).update('notes',{'archived':value?1:0},where:'id=?',whereArgs:[id]);
  Future<void> flag(String id,String field,bool value) async => (await database).update('notes',{field:value?1:0,'updated_at':DateTime.now().toIso8601String()},where:'id=?',whereArgs:[id]);
  Future<void> restore(String id) async => (await database).update('notes',{'deleted':0},where:'id=?',whereArgs:[id]);
  Future<void> permanentlyDelete(String id) async {final db=await database; await db.delete('revisions',where:'note_id=?',whereArgs:[id]); await db.delete('notes',where:'id=?',whereArgs:[id]);}
  Future<List<Map<String,Object?>>> revisions(String id) async => (await database).query('revisions',where:'note_id=?',whereArgs:[id],orderBy:'saved_at DESC');
  Future<void> restoreRevision(Map<String,Object?> revision) async {final db=await database; await db.update('notes',{'title':revision['title'],'content':revision['content'],'updated_at':DateTime.now().toIso8601String()},where:'id=?',whereArgs:[revision['note_id']]);}
  Future<Map<String,Object?>> backupData() async {final db=await database; return {'sections':await db.query('sections'),'notebooks':await db.query('notebooks'),'notes':await db.query('notes'),'revisions':await db.query('revisions')};}
  Future<void> replaceData(Map<String,dynamic> data) async {final db=await database; await db.transaction((txn) async {for(final table in ['revisions','notes','notebooks','sections']){await txn.delete(table); for(final row in (data[table] as List? ?? [])){await txn.insert(table,Map<String,Object?>.from(row as Map));}}});}
}
