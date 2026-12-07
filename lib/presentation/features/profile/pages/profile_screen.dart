import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_nav.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../../common_widgets/main_footer.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../../auth/pages/login_screen.dart';
import '../../auth/providers/user_provider.dart';
import '../../notification/pages/notification_screen.dart';
import '../../review/pages/user_reviews_screen.dart';
import 'edit_profile_screen.dart';

/// Màn hình 16 · Hồ sơ cá nhân (Cầu Nối)
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userDataProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: userAsync.when(
          data: (userData) {
            if (userData == null) {
              return const Center(
                child: Text('Không tìm thấy thông tin người dùng'),
              );
            }

            final name = (userData['full_name'] ?? 'Người dùng').toString();
            final email = (userData['email'] ??
                    FirebaseAuth.instance.currentUser?.email ??
                    '')
                .toString();
            final avatar = userData['avatar_base64']?.toString();
            final skill = (userData['skill_level'] ?? 'Mới bắt đầu').toString();
            final gender = (userData['gender'] ?? 'Nam').toString();
            final reliabilityScore =
                ((userData['reliability_score'] ?? 100) as num).toDouble();

            final starsAsync = ref.watch(userAvgStarsProvider);
            final score = starsAsync.maybeWhen(
              data: (stars) => stars,
              orElse: () => (reliabilityScore / 100 * 5.0).clamp(0.0, 5.0),
            );

            final statsAsync = ref.watch(userStatsProvider);
            final totalMatches = statsAsync.maybeWhen(
              data: (stats) => stats['totalMatches'] ?? 0,
              orElse: () => 0,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
              children: [
                // Top Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cá nhân',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Chỉnh sửa thông tin',
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EditProfileScreen(userData: userData),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Avatar + Name + Skill Pill
                Center(
                  child: Column(
                    children: [
                      CauNoiAvatar(
                        name: name,
                        avatarBase64: avatar,
                        radius: 40,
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
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      CauNoiPill(label: 'Trình độ · $skill'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3 Stat Cards
                Row(
                  children: [
                    Expanded(
                      child: _statCard('$totalMatches', 'Buổi đã chơi'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statCard('${reliabilityScore.toInt()}%', 'Uy tín'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statCard(score.toStringAsFixed(1), 'Đánh giá ★'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Responsible Play Card (Soft Mint như mockup 16)
                const Text(
                  'Chơi có trách nhiệm',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                CauNoiCard(
                  color: AppColors.primarySoft,
                  borderColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Tỉ lệ có mặt · ',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '${reliabilityScore.toInt()}%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Điểm phản ánh lịch sử xác nhận của nhóm và check-in tại sân, giúp cộng đồng ghép trận minh bạch và đáng tin cậy.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () {
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          if (uid != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserReviewsScreen(userId: uid),
                              ),
                            );
                          }
                        },
                        child: const Text('Xem lịch sử & phản hồi'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Playing Preferences
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Sở thích lên sân',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EditProfileScreen(userData: userData),
                          ),
                        );
                      },
                      child: const Text(
                        'Chỉnh sửa',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                CauNoiCard(
                  child: Column(
                    children: [
                      _prefRow('Trình độ', skill),
                      const SizedBox(height: 10),
                      _prefRow('Giới tính', gender),
                      const SizedBox(height: 10),
                      _prefRow('Nội dung', 'Đánh đôi · Giao lưu'),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Account & Utilities Menu
                const Text(
                  'Tài khoản & tiện ích',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                CauNoiCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        _menuRow(
                          'Thông tin cá nhân',
                          Icons.person_outline_rounded,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EditProfileScreen(userData: userData),
                              ),
                            );
                          },
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        _menuRow(
                          'Lịch đặt & lịch sử chơi',
                          Icons.calendar_today_outlined,
                          () => CauNoiNav.navigateToTab(context, 4, 2),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        _menuRow(
                          'Thông báo & gợi ý thông minh',
                          Icons.notifications_none_rounded,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotificationScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        _menuRow(
                          'Trợ lý AI Gemini',
                          Icons.auto_awesome_rounded,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AiChatScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Logout
                Center(
                  child: TextButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      ref.invalidate(userDataProvider);
                      if (context.mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      }
                    },
                    child: const Text(
                      'Đăng xuất',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Lỗi: $err')),
        ),
      ),
      floatingActionButton: CauNoiAiFab(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AiChatScreen()),
          );
        },
      ),
      bottomNavigationBar: MainFooter(
        currentIndex: 4,
        onTap: (index) => CauNoiNav.navigateToTab(context, 4, index),
      ),
    );
  }

  Widget _statCard(String value, String label) {
    return CauNoiCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _prefRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuRow(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary, size: 20),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
        size: 20,
      ),
    );
  }
}
