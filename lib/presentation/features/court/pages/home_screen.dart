import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_nav.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../../common_widgets/main_footer.dart';
import '../../activity/pages/activity_screen.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../../ai/providers/smart_rebooking_provider.dart';
import '../../auth/providers/user_provider.dart';
import '../../booking/pages/booking_screen.dart';
import '../../community/pages/community_screen.dart';
import '../../community/pages/match_join_handler.dart';
import '../../community/providers/community_provider.dart';
import '../../community/widgets/match_detail_dialog.dart';
import '../../notification/pages/notification_screen.dart';
import '../providers/court_provider.dart';
import 'court_detail_screen.dart';
import 'court_search_screen.dart';

/// Màn hình 03 · Trang chủ người chơi (Cầu Nối)
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const List<String> _courtImages = [
    'assets/images/chitiet.png',
    'assets/images/san1.jpg',
    'assets/images/san2.jpg',
    'assets/images/san3.jpg',
    'assets/images/san4.jpg',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userDataProvider);
    final courtAsync = ref.watch(singleCourtProvider);
    final subCourtsAsync = ref.watch(homeSubCourtsProvider);
    final activitiesAsync = ref.watch(userActivitiesProvider);
    final postsAsync = ref.watch(communityPostsProvider);
    final smartAsync = ref.watch(smartRebookingProvider);

    final formatter = NumberFormat('#,###', 'vi_VN');
    final userData = userAsync.value;
    final fullName = (userData?['full_name'] ?? 'Bạn').toString();
    final shortName = fullName.trim().split(RegExp(r'\s+')).last;
    final avatarBase64 = userData?['avatar_base64']?.toString();

    final court = courtAsync.value;
    final courtName = court?.name ?? 'Sân cầu lông';
    final courtAddress = court?.address.isNotEmpty == true
        ? court!.address
        : 'TP. Hồ Chí Minh';
    final pricePerHour =
        (court?.pricePerHour ?? 0) > 0 ? court!.pricePerHour.toInt() : 120000;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(homeSubCourtsProvider);
            ref.invalidate(singleCourtProvider);
            ref.invalidate(communityPostsProvider);
            ref.invalidate(smartRebookingProvider);
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Bar: Logo + Bell + Avatar
                      Row(
                        children: [
                          const CauNoiLogo(iconSize: 34, fontSize: 21),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Thông báo',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const NotificationScreen(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => CauNoiNav.navigateToTab(context, 0, 4),
                            child: CauNoiAvatar(
                              name: fullName,
                              avatarBase64: avatarBase64,
                              radius: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Location
                      const Text(
                        'VỊ TRÍ CỦA BẠN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              courtAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Greeting Headline
                      Text(
                        'Chào $shortName,\nhôm nay lên sân nhé?',
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          height: 1.18,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Search Bar
                      const Text(
                        'Tìm sân gần bạn',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => CauNoiNav.navigateToTab(context, 0, 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Tên sân, khu vực hoặc địa chỉ',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Upcoming Booking Section
                      _buildUpcomingSection(context, activitiesAsync, formatter),

                      // AI Suggestion Card (Smart Rebooking / AI Chat)
                      _buildAiSuggestionCard(
                        context,
                        smartAsync,
                        subCourtsAsync.value ?? [],
                        courtName,
                      ),
                      const SizedBox(height: 24),

                      // Courts Near You Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sân gần bạn',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => CauNoiNav.navigateToTab(context, 0, 1),
                            child: const Text(
                              'Xem bản đồ',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Courts List
              subCourtsAsync.when(
                data: (subCourts) {
                  if (subCourts.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: CauNoiCard(
                          child: Center(
                            child: Text(
                              'Hiện chưa có sân nào được mở.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  final displayCourts = subCourts.take(4).toList();
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: displayCourts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final sc = displayCourts[index];
                        final img = _courtImages[index % _courtImages.length];
                        return CauNoiCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourtDetailScreen(
                                  courtName: courtName,
                                  subCourt: sc,
                                ),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: AspectRatio(
                                  aspectRatio: 16 / 9,
                                  child: Image.asset(
                                    img,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppColors.primarySoft,
                                      child: const Icon(
                                        Icons.sports_tennis_rounded,
                                        color: AppColors.primary,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$courtName · ${sc.subCourtName}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          courtAddress,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const CauNoiPill(
                                    label: '4,8',
                                    icon: Icons.star_rounded,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  CauNoiPill(
                                    label: 'Thảm PVC',
                                    backgroundColor: AppColors.surfaceMuted,
                                    textColor: AppColors.textSecondary,
                                  ),
                                  CauNoiPill(
                                    label: 'Có chỗ gửi xe',
                                    backgroundColor: AppColors.surfaceMuted,
                                    textColor: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    sc.isActive
                                        ? 'Còn khung giờ trống'
                                        : 'Tạm đóng',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: sc.isActive
                                          ? AppColors.primary
                                          : AppColors.error,
                                    ),
                                  ),
                                  Text(
                                    '${formatter.format(pricePerHour)} đ',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Giá mỗi giờ · Chưa bao gồm thuê vợt',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('Lỗi tải sân: $e'),
                  ),
                ),
              ),

              // Community Matches Preview
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tìm bạn cùng chơi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => CauNoiNav.navigateToTab(context, 0, 3),
                            child: const Text(
                              'Khám phá',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      postsAsync.when(
                        data: (posts) {
                          final openPosts =
                              posts.where((p) => p.status != 'full').take(2).toList();
                          if (openPosts.isEmpty) {
                            return CauNoiCard(
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Chưa có kèo nào đang tuyển. Tạo bài mới trong mục Cộng đồng nhé!',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        CauNoiNav.navigateToTab(context, 0, 3),
                                    child: const Text('Mở'),
                                  ),
                                ],
                              ),
                            );
                          }
                          final currentUid =
                              FirebaseAuth.instance.currentUser?.uid ?? '';
                          return Column(
                            children: openPosts.map((match) {
                              final isMyPost = match.hostId == currentUid ||
                                  match.memberIds.contains(currentUid);
                              final joinedCount = match.memberIds.length;
                              final remaining = match.slotsNeeded.clamp(0, 99);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: CauNoiCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          const CauNoiPill(label: 'Đang tuyển'),
                                          CauNoiPill(
                                            label: match.skillLevel,
                                            backgroundColor:
                                                AppColors.surfaceMuted,
                                            textColor: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        match.title,
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${DateFormat('dd/MM/yyyy').format(match.bookingDate)} · ${match.startTime}–${match.endTime}\n${match.courtName} · ${match.subCourtName}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                          height: 1.45,
                                        ),
                                      ),
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 12),
                                        child: Divider(),
                                      ),
                                      Row(
                                        children: [
                                          CauNoiAvatar(
                                            name: match.hostName,
                                            radius: 18,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  match.hostName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const Text(
                                                  'Chủ trận · Cộng đồng Cầu Nối',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          CauNoiPill(
                                            label:
                                                'Đã có $joinedCount người · Cần thêm $remaining chỗ',
                                            backgroundColor:
                                                AppColors.accentLime,
                                            textColor: AppColors.primaryDark,
                                          ),
                                          Text(
                                            '${(match.hostReliabilityScore / 100 * 5).toStringAsFixed(1)} ★',
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      OutlinedButton(
                                        onPressed: () {
                                          if (isMyPost) {
                                            showDialog(
                                              context: context,
                                              builder: (_) => MatchDetailDialog(
                                                match: match,
                                              ),
                                            );
                                          } else {
                                            MatchJoinHandler.handleJoinMatch(
                                              context,
                                              ref,
                                              match,
                                            );
                                          }
                                        },
                                        child: Text(
                                          isMyPost
                                              ? 'Xem chi tiết trận'
                                              : 'Xem trận & tham gia',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const Center(
                          child: CircularProgressIndicator(),
                        ),
                        error: (e, _) => Text('Lỗi tải trận: $e'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
        currentIndex: 0,
        onTap: (index) => CauNoiNav.navigateToTab(context, 0, index),
      ),
    );
  }

  Widget _buildUpcomingSection(
    BuildContext context,
    AsyncValue<List<Map<String, dynamic>>> activitiesAsync,
    NumberFormat formatter,
  ) {
    final activities = activitiesAsync.value ?? [];
    final now = DateTime.now();
    final upcoming = activities.where((a) {
      final status = (a['status'] ?? '').toString();
      if (status != 'confirmed' && status != 'ongoing') return false;
      final date = (a['booking_date'] as Timestamp).toDate();
      return !date.isBefore(DateTime(now.year, now.month, now.day));
    }).toList();

    if (upcoming.isEmpty) return const SizedBox.shrink();
    final nextBooking = upcoming.first;
    final date = (nextBooking['booking_date'] as Timestamp).toDate();
    final dateStr = DateFormat('dd/MM/yyyy').format(date);
    final startTime = nextBooking['start_time'] ?? '';
    final endTime = nextBooking['end_time'] ?? '';
    final subCourtName = nextBooking['sub_court_name'] ?? 'Sân';
    final courtName = nextBooking['court_name'] ?? 'Sân cầu lông';
    final total = (nextBooking['total_price'] ?? 0) as num;
    final bookingId = nextBooking['id'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Lịch hẹn sắp tới',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () => CauNoiNav.navigateToTab(context, 0, 2),
              child: const Text(
                'Xem tất cả',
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
          color: AppColors.primarySoft,
          borderColor: AppColors.primary.withValues(alpha: 0.18),
          onTap: () => CauNoiNav.navigateToTab(context, 0, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CauNoiPill(
                label: 'Đã xác nhận',
                backgroundColor: Colors.white,
                textColor: AppColors.primary,
              ),
              const SizedBox(height: 10),
              Text(
                '$courtName · $subCourtName',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$dateStr · $startTime–$endTime',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$bookingId · ${formatter.format(total.toInt())} đ',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Text(
                    'Xem vé & lịch đặt',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildAiSuggestionCard(
    BuildContext context,
    AsyncValue<RebookingSuggestion?> smartAsync,
    List subCourts,
    String courtName,
  ) {
    final suggestion = smartAsync.value;
    if (suggestion != null) {
      final startHour =
          int.tryParse(suggestion.startTime.split(':').first) ?? 18;
      final dateLabel = DateFormat('dd/MM/yyyy').format(suggestion.suggestedDate);
      return CauNoiAiBannerCard(
        title: 'Đặt lại khung giờ quen thuộc.',
        subtitle:
            '${suggestion.subCourtName} · ${suggestion.startTime} · $dateLabel',
        description:
            'Gợi ý thông minh dựa trên lịch sử lên sân gần đây của bạn. Nhấn để đặt nhanh khung giờ này.',
        actionLabel: 'Đặt nhanh khung giờ này',
        onTap: () {
          final matched = subCourts.where(
            (s) => s.subCourtId == suggestion.subCourtId,
          );
          if (matched.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookingScreen(
                  courtName: courtName,
                  subCourt: matched.first,
                  initialDate: suggestion.suggestedDate,
                  initialStartHour: startHour,
                ),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            );
          }
        },
      );
    }

    return CauNoiAiBannerCard(
      title: 'Hôm nay lên sân cùng gu.',
      subtitle: 'Trợ lý AI Gemini · Gợi ý sân trống & tìm kèo phù hợp',
      description:
          'Hỏi nhanh về lịch chơi tuần này, sân còn trống tối nay hoặc gợi ý đặt lại khung giờ yêu thích.',
      actionLabel: 'Trò chuyện với Trợ lý AI',
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AiChatScreen()),
        );
      },
    );
  }
}
