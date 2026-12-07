import 'package:badminton_app/presentation/features/review/providers/review_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/match_post_view_model.dart';
import '../../../../data/models/sub_court_model.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../booking/pages/booking_screen.dart';
import '../../community/pages/match_join_handler.dart';
import '../../community/providers/community_provider.dart';
import '../../community/widgets/match_card.dart';
import '../../community/widgets/match_detail_dialog.dart';
import '../../review/widgets/review_tile.dart';
import '../providers/court_provider.dart';
import '../widgets/court_detail_widgets.dart';

/// Màn hình 05 · Chi tiết sân (Cầu Nối)
class CourtDetailScreen extends ConsumerStatefulWidget {
  final String courtName;
  final SubCourtModel subCourt;

  const CourtDetailScreen({
    super.key,
    required this.courtName,
    required this.subCourt,
  });

  @override
  ConsumerState<CourtDetailScreen> createState() => _CourtDetailScreenState();
}

class _CourtDetailScreenState extends ConsumerState<CourtDetailScreen> {
  bool _isFavorite = false;
  int? _selectedStarFilter;

  final List<String> _courtImages = const [
    'assets/images/chitiet.png',
    'assets/images/chitiet1.png',
    'assets/images/chitiet2.png',
    'assets/images/san4.jpg',
  ];

  void _showMatchDetail(BuildContext context, MatchPostViewModel match) {
    showDialog(
      context: context,
      builder: (context) => MatchDetailDialog(match: match),
    );
  }

  @override
  Widget build(BuildContext context) {
    final courtAsync = ref.watch(singleCourtProvider);
    final postsAsync = ref.watch(communityPostsProvider);
    final reviewsAsync =
        ref.watch(courtReviewsProvider(widget.subCourt.subCourtId));

    final court = courtAsync.value;
    final address = court?.address.isNotEmpty == true
        ? court!.address
        : 'TP. Hồ Chí Minh';
    final pricePerHour =
        (court?.pricePerHour ?? 0) > 0 ? court!.pricePerHour.toInt() : 120000;
    final openTime =
        court?.openTime.isNotEmpty == true ? court!.openTime : '05:00';
    final closeTime =
        court?.closeTime.isNotEmpty == true ? court!.closeTime : '22:00';
    final mapCenter = (court != null && court.latitude != 0 && court.longitude != 0)
        ? LatLng(court.latitude, court.longitude)
        : const LatLng(10.73, 106.7);
    final formatter = NumberFormat('#,###', 'vi_VN');

    final reviewsList = reviewsAsync.value ?? [];
    final avgRating = reviewsList.isEmpty
        ? 4.8
        : reviewsList.map((r) => r.ratingScore).reduce((a, b) => a + b) /
            reviewsList.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chi tiết sân'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _isFavorite ? AppColors.error : AppColors.primary,
            ),
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Carousel
            SizedBox(
              height: 210,
              child: PageView.builder(
                itemCount: _courtImages.length,
                itemBuilder: (context, index) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      _courtImages[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.primarySoft,
                        child: const Icon(
                          Icons.sports_tennis_rounded,
                          size: 48,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Rating & Hours Badges
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CauNoiPill(
                  label:
                      '${avgRating.toStringAsFixed(1)} · ${reviewsList.length} đánh giá',
                  icon: Icons.star_rounded,
                ),
                CauNoiPill(
                  label: 'Mở cửa $openTime–$closeTime',
                  backgroundColor: AppColors.accentLime,
                  textColor: AppColors.primaryDark,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Title & Address
            Text(
              '${widget.courtName} · ${widget.subCourt.subCourtName}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              address,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Không gian cho trận hay',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Thảm PVC tiêu chuẩn êm chân, trần cao thoáng mát và ánh sáng đều. Phù hợp đánh đôi, tập luyện và giao lưu sau giờ làm.',
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),

            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CauNoiPill(
                  label: 'Thảm PVC',
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
                CauNoiPill(
                  label: 'Gửi xe miễn phí',
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
                CauNoiPill(
                  label: 'Phòng thay đồ',
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
                CauNoiPill(
                  label: 'Nước uống',
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
                CauNoiPill(
                  label: 'Thuê vợt',
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Pricing Info Card
            CauNoiCard(
              child: Column(
                children: [
                  _infoLine('Giờ mở cửa', '$openTime–$closeTime mỗi ngày'),
                  const SizedBox(height: 10),
                  _infoLine('Khung giờ vàng (05–07h, 20–22h)', '40.000 đ/giờ'),
                  const SizedBox(height: 10),
                  _infoLine(
                    'Khung giờ tiêu chuẩn',
                    '${formatter.format(pricePerHour)} đ/giờ',
                  ),
                  const SizedBox(height: 10),
                  _infoLine('Đặt cọc giữ sân', '30% tiền sân (khi tìm đồng đội)'),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Available Time Slots Widget (giữ nguyên logic kiểm tra giờ trống Firestore)
            AvailableTimeSlotsWidget(
              subCourt: widget.subCourt,
              selectedDate: DateTime.now(),
            ),
            const SizedBox(height: 18),

            // Map Location
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 190,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: mapCenter,
                    initialZoom: 15.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName: 'com.badminton.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: mapCenter,
                          width: 150,
                          height: 40,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryDark,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    color: AppColors.accentLime, size: 15),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    widget.subCourt.subCourtName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Reviews Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Người chơi nói gì?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: _selectedStarFilter,
                      hint: const Text('Tất cả', style: TextStyle(fontSize: 13)),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textPrimary),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Tất cả')),
                        DropdownMenuItem(value: 5, child: Text('5 Sao')),
                        DropdownMenuItem(value: 4, child: Text('4 Sao')),
                        DropdownMenuItem(value: 3, child: Text('3 Sao')),
                        DropdownMenuItem(value: 2, child: Text('2 Sao')),
                        DropdownMenuItem(value: 1, child: Text('1 Sao')),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedStarFilter = val),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            reviewsAsync.when(
              data: (reviews) {
                final filteredReviews = _selectedStarFilter == null
                    ? reviews
                    : reviews
                        .where((r) => r.ratingScore == _selectedStarFilter)
                        .toList();

                if (filteredReviews.isEmpty) {
                  return const CauNoiCard(
                    child: Center(
                      child: Text(
                        'Chưa có đánh giá nào phù hợp.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return Column(
                  children: filteredReviews
                      .map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ReviewTile(review: r),
                          ))
                      .toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Text('Lỗi tải đánh giá: $e'),
            ),

            const SizedBox(height: 22),

            const Text(
              'Trận đang tuyển tại sân này',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            postsAsync.when(
              data: (allPosts) {
                final currentUserId =
                    FirebaseAuth.instance.currentUser?.uid ?? '';
                final filteredPosts = allPosts
                    .where((p) =>
                        p.subCourtId == widget.subCourt.subCourtId &&
                        p.status != 'full')
                    .take(4)
                    .toList();

                if (filteredPosts.isEmpty) {
                  return const CauNoiCard(
                    child: Center(
                      child: Text(
                        'Chưa có trận ghép nào tại sân này.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return Column(
                  children: filteredPosts.map((match) {
                    final isMyPost = match.hostId == currentUserId ||
                        match.memberIds.contains(currentUserId);
                    return MatchCard(
                      match: match,
                      isMyPost: isMyPost,
                      onJoinPressed: !isMyPost
                          ? () => MatchJoinHandler.handleJoinMatch(
                                context,
                                ref,
                                match,
                              )
                          : null,
                      onDetailPressed: isMyPost
                          ? () => _showMatchDetail(context, match)
                          : null,
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text('Lỗi: $err'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Giá khung giờ tiêu chuẩn',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${formatter.format(pricePerHour)} đ/giờ',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingScreen(
                        courtName: widget.courtName,
                        subCourt: widget.subCourt,
                      ),
                    ),
                  );
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Chọn ngày & đặt sân'),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
