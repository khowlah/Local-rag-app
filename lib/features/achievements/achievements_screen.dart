import 'package:flutter/material.dart';
import '../../data/repositories/achievement_repository.dart';
import '../../domain/entities/achievement_entity.dart';
import '../../domain/services/achievement_service.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final AchievementService _achievementService = AchievementService();
  final AchievementRepository _repo = AchievementRepository();

  List<StickerEntity> _stickers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStickers();
  }

  Future<void> _loadStickers() async {
    setState(() => _isLoading = true);
    await _achievementService.checkAndAwardAchievements();
    final list = await _repo.getAllStickers();
    if (mounted) {
      setState(() {
        _stickers = list;
        _isLoading = false;
      });
    }
  }

  void _showStickerDetails(StickerEntity sticker) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              sticker.isEarned ? Icons.stars : Icons.lock_outline,
              color: sticker.isEarned ? Colors.amber.shade800 : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(sticker.name),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sticker.description, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            if (sticker.isEarned) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 16, color: Colors.green.shade800),
                    const SizedBox(width: 6),
                    Text(
                      'تم الحصول عليه في: ${sticker.earnedAt != null ? sticker.earnedAt!.toLocal().toString().substring(0, 10) : "سابقاً"}',
                      style: TextStyle(fontSize: 12, color: Colors.green.shade900),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    const Text('هذا الإنجاز مقفل حالياً. استمر بالدراسة للحصول عليه!', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final earnedCount = _stickers.where((s) => s.isEarned).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('دفتر الإنجازات والملصقات'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _loadStickers,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade800, Colors.orange.shade900],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.emoji_events, color: Colors.white, size: 36),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'دفتر إنجازاتك الدراسية 🏆',
                              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'جمعت $earnedCount من أصل ${_stickers.length} ملصق',
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'شبكة الملصقات',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Stickers Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: _stickers.length,
                  itemBuilder: (ctx, idx) => _buildStickerTile(_stickers[idx]),
                ),
              ],
            ),
    );
  }

  Widget _buildStickerTile(StickerEntity sticker) {
    final isEarned = sticker.isEarned;

    return InkWell(
      onTap: () => _showStickerDetails(sticker),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isEarned ? Colors.amber.shade50 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isEarned ? Colors.amber.shade400 : Colors.grey.shade300,
            width: isEarned ? 2 : 1,
          ),
          boxShadow: isEarned
              ? [BoxShadow(color: Colors.amber.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 3))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: isEarned ? Colors.amber.shade100 : Colors.grey.shade300,
              child: Icon(
                isEarned ? Icons.military_tech : Icons.lock_outline,
                color: isEarned ? Colors.amber.shade900 : Colors.grey.shade600,
                size: 32,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              sticker.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isEarned ? Colors.black87 : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              isEarned ? 'مكتسب ✨' : 'مقفل 🔒',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isEarned ? Colors.green.shade800 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
