import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/notification_model.dart';
import '../../../../data/repositories/notification_repository.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../../community/pages/community_screen.dart';

final _notificationRepoProvider = Provider((ref) => NotificationRepository());

final _userNotificationsProvider = StreamProvider<List<NotificationModel>>((ref) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value([]);
  return ref.watch(_notificationRepoProvider).streamNotifications(uid);
});

/// Màn hình 17 · Thông báo và gợi ý thông minh
class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  int _tabIndex = 0; // 0: Tất cả, 1: Chưa đọc

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(_userNotificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Thông báo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Đánh dấu tất cả đã đọc',
            icon: const Icon(Icons.done_all_rounded, color: AppColors.primary),
            onPressed: () async {
              final list = notifAsync.value ?? [];
              final repo = ref.read(_notificationRepoProvider);
              for (final item in list.where((n) => !n.isRead)) {
                await repo.markAsRead(item.notificationId);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: notifAsync.when(
          data: (notifications) {
            final unreadCount = notifications.where((n) => !n.isRead).length;
            final displayed = _tabIndex == 1
                ? notifications.where((n) => !n.isRead).toList()
                : notifications;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                const Text(
                  'Những điều cần biết trước khi lên sân.',
                  style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                CauNoiSegmentedTabs(
                  tabs: [
                    unreadCount > 0 ? 'Tất cả · $unreadCount mới' : 'Tất cả',
                    'Chưa đọc',
                  ],
                  selectedIndex: _tabIndex,
                  onChanged: (i) => setState(() => _tabIndex = i),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Gợi ý cho bạn',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                CauNoiAiBannerCard(
                  title: 'Lên sân cùng gu ngay hôm nay.',
                  subtitle: 'Gợi ý khung giờ & trận cầu phù hợp với lịch sử chơi của bạn',
                  description:
                      'Hỏi Trợ lý AI Gemini để tìm sân trống tối nay hoặc xem các kèo đang tuyển thành viên gần bạn.',
                  actionLabel: 'Mở Trợ lý AI Gemini',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AiChatScreen()),
                    );
                  },
                ),
                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cập nhật gần đây',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CommunityScreen()),
                        );
                      },
                      child: const Text(
                        'Xem cộng đồng',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (displayed.isEmpty)
                  CauNoiCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 40,
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Chưa có thông báo nào.',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Khi có lịch đặt, duyệt thanh toán hoặc thành viên mới, thông báo sẽ hiện tại đây.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...displayed.map((n) {
                    final timeStr = DateFormat('HH:mm · dd/MM').format(n.createdAt);
                    final isTx = n.type == 'transaction';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: CauNoiCard(
                        color: n.isRead ? Colors.white : AppColors.primarySoft,
                        borderColor: n.isRead
                            ? AppColors.border
                            : AppColors.primary.withValues(alpha: 0.25),
                        onTap: () {
                          if (!n.isRead) {
                            ref
                                .read(_notificationRepoProvider)
                                .markAsRead(n.notificationId);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                CauNoiPill(
                                  label: isTx
                                      ? 'Thanh toán · $timeStr'
                                      : 'Cộng đồng · $timeStr',
                                  backgroundColor: isTx
                                      ? AppColors.warningSoft
                                      : AppColors.primarySoft,
                                  textColor:
                                      isTx ? AppColors.warning : AppColors.primary,
                                ),
                                if (!n.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              n.title,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n.body,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Không thể tải thông báo: $e',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
