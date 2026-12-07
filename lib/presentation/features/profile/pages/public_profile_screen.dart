import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../auth/providers/user_profile_provider.dart';
import '../../review/pages/user_reviews_screen.dart';

/// Màn hình 18 · Hồ sơ người chơi công khai (Cầu Nối)
class PublicProfileScreen extends ConsumerWidget {
  final String userId;
  final String fallbackName;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.fallbackName = 'Người chơi',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider(userId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Hồ sơ người chơi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: profileAsync.when(
        data: (data) {
          final name = (data?['full_name'] ?? fallbackName).toString();
          final avatar = data?['avatar_base64']?.toString();
          final skill = (data?['skill_level'] ?? 'Chơi ổn').toString();
          final gender = (data?['gender'] ?? 'Chưa cập nhật').toString();
          final reliability = ((data?['reliability_score'] ?? 100) as num).toDouble();
          final rating = (reliability / 100 * 5).clamp(0.0, 5.0);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Center(
                child: Column(
                  children: [
                    CauNoiAvatar(
                      name: name,
                      avatarBase64: avatar,
                      radius: 42,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        CauNoiPill(label: 'Trình độ: $skill'),
                        CauNoiPill(
                          label: gender,
                          backgroundColor: AppColors.surfaceMuted,
                          textColor: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: CauNoiCard(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            '${reliability.toInt()}%',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tỉ lệ đúng hẹn',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CauNoiCard(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            '${rating.toStringAsFixed(1)} ★',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Đánh giá cộng đồng',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              CauNoiCard(
                color: AppColors.primarySoft,
                borderColor: AppColors.primary.withValues(alpha: 0.2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Chơi có trách nhiệm',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Điểm uy tín ${reliability.toInt()}% phản ánh lịch sử xác nhận và check-in thực tế cùng cộng đồng Cầu Nối.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UserReviewsScreen(userId: userId),
                          ),
                        );
                      },
                      child: const Text('Xem tất cả đánh giá'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Không thể tải hồ sơ: $e')),
      ),
    );
  }
}
