enum AchievementType {
  firstStep, // أول اختبار مكتمل
  knowledgeExplorer, // استيراد أول ملف ومعالجته
  reviewHero, // إكمال جلسة مراجعة
  brightMind, // تحقيق نتيجة ممتازة في اختبار
  perseverant, // إكمال 5 جلسات مراجعة
  conceptMaster, // إتقان مجموعة من البطاقات
}

class StickerEntity {
  final String id;
  final String name;
  final String description;
  final String imageAsset;
  final String achievementType;
  final int achievementThreshold;
  final bool isActive;
  final bool isEarned;
  final DateTime? earnedAt;

  StickerEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.imageAsset,
    required this.achievementType,
    this.achievementThreshold = 1,
    this.isActive = true,
    this.isEarned = false,
    this.earnedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image_asset': imageAsset,
      'achievement_type': achievementType,
      'achievement_threshold': achievementThreshold,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory StickerEntity.fromMap(Map<String, dynamic> map, {bool isEarned = false, DateTime? earnedAt}) {
    return StickerEntity(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      imageAsset: map['image_asset'] as String,
      achievementType: map['achievement_type'] as String,
      achievementThreshold: map['achievement_threshold'] as int? ?? 1,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      isEarned: isEarned,
      earnedAt: earnedAt,
    );
  }
}

class UserStickerEntity {
  final String id;
  final String stickerId;
  final DateTime earnedAt;
  final String? achievementEventId;
  final String? achievementDetails;

  UserStickerEntity({
    required this.id,
    required this.stickerId,
    required this.earnedAt,
    this.achievementEventId,
    this.achievementDetails,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sticker_id': stickerId,
      'earned_at': earnedAt.toUtc().toIso8601String(),
      'achievement_event_id': achievementEventId,
      'achievement_details': achievementDetails,
    };
  }

  factory UserStickerEntity.fromMap(Map<String, dynamic> map) {
    return UserStickerEntity(
      id: map['id'] as String,
      stickerId: map['sticker_id'] as String,
      earnedAt: DateTime.parse(map['earned_at'] as String),
      achievementEventId: map['achievement_event_id'] as String?,
      achievementDetails: map['achievement_details'] as String?,
    );
  }
}

class AchievementEventEntity {
  final String id;
  final String eventType;
  final String referenceId;
  final String? eventDetails;
  final DateTime createdAt;

  AchievementEventEntity({
    required this.id,
    required this.eventType,
    required this.referenceId,
    this.eventDetails,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'event_type': eventType,
      'reference_id': referenceId,
      'event_details': eventDetails,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory AchievementEventEntity.fromMap(Map<String, dynamic> map) {
    return AchievementEventEntity(
      id: map['id'] as String,
      eventType: map['event_type'] as String,
      referenceId: map['reference_id'] as String,
      eventDetails: map['event_details'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
