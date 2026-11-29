import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../domain/entities/achievement_entity.dart';

class AchievementRepository {
  final AppDatabase _dbHelper;
  AchievementRepository({AppDatabase? dbHelper}) : _dbHelper = dbHelper ?? AppDatabase();

  Future<void> recordEvent(AchievementEventEntity event) async {
    final db = await _dbHelper.database;
    await db.insert('achievement_events', event.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<int> getEventCount(String eventType) async {
    final db = await _dbHelper.database;
    final res = await db.rawQuery('SELECT COUNT(*) as count FROM achievement_events WHERE event_type = ?', [eventType]);
    if (res.isEmpty) return 0;
    return (res.first['count'] as int? ?? 0);
  }

  Future<List<StickerEntity>> getAllStickers() async {
    final db = await _dbHelper.database;
    final stickersMap = await db.query('stickers', where: 'is_active = 1');
    final userStickers = await db.query('user_stickers');

    final earnedMap = <String, DateTime>{};
    for (final us in userStickers) {
      earnedMap[us['sticker_id'] as String] = DateTime.parse(us['earned_at'] as String);
    }

    return stickersMap.map((s) {
      final id = s['id'] as String;
      final isEarned = earnedMap.containsKey(id);
      return StickerEntity.fromMap(s, isEarned: isEarned, earnedAt: earnedMap[id]);
    }).toList();
  }

  Future<void> awardSticker(UserStickerEntity userSticker) async {
    final db = await _dbHelper.database;
    await db.insert('user_stickers', userSticker.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<bool> isStickerEarned(String stickerId) async {
    final db = await _dbHelper.database;
    final res = await db.query('user_stickers', where: 'sticker_id = ?', whereArgs: [stickerId]);
    return res.isNotEmpty;
  }
}
