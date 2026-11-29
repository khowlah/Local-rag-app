import 'package:uuid/uuid.dart';
import '../../data/repositories/achievement_repository.dart';
import '../../domain/contracts/contracts.dart';
import '../../domain/entities/achievement_entity.dart';

class AchievementService implements AchievementServiceContract {
  final AchievementRepository _repo;
  final Uuid _uuid = const Uuid();

  AchievementService({AchievementRepository? repo}) : _repo = repo ?? AchievementRepository();

  @override
  Future<void> recordEvent({
    required String eventType,
    required String referenceId,
    String? details,
  }) async {
    final event = AchievementEventEntity(
      id: _uuid.v4(),
      eventType: eventType,
      referenceId: referenceId,
      eventDetails: details,
      createdAt: DateTime.now().toUtc(),
    );
    await _repo.recordEvent(event);
    await checkAndAwardAchievements();
  }

  @override
  Future<List<StickerEntity>> getAllStickers() async {
    return await _repo.getAllStickers();
  }

  @override
  Future<List<StickerEntity>> checkAndAwardAchievements() async {
    final stickers = await _repo.getAllStickers();
    final List<StickerEntity> newlyEarned = [];

    for (final sticker in stickers) {
      if (sticker.isEarned) continue;

      final count = await _repo.getEventCount(sticker.achievementType);
      if (count >= sticker.achievementThreshold) {
        final userSticker = UserStickerEntity(
          id: _uuid.v4(),
          stickerId: sticker.id,
          earnedAt: DateTime.now().toUtc(),
          achievementDetails: 'تم تحقيق الشروط: $count من ${sticker.achievementThreshold}',
        );
        await _repo.awardSticker(userSticker);
        newlyEarned.add(StickerEntity(
          id: sticker.id,
          name: sticker.name,
          description: sticker.description,
          imageAsset: sticker.imageAsset,
          achievementType: sticker.achievementType,
          achievementThreshold: sticker.achievementThreshold,
          isActive: sticker.isActive,
          isEarned: true,
          earnedAt: DateTime.now().toUtc(),
        ));
      }
    }

    return newlyEarned;
  }
}
