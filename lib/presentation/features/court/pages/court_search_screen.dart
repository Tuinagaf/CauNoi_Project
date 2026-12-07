import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_nav.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../../common_widgets/main_footer.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../providers/court_provider.dart';
import 'court_detail_screen.dart';

/// Màn hình 04 · Tìm sân và kết quả (Danh sách + Bản đồ)
class CourtSearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;

  const CourtSearchScreen({super.key, this.initialQuery = ''});

  @override
  ConsumerState<CourtSearchScreen> createState() => _CourtSearchScreenState();
}

class _CourtSearchScreenState extends ConsumerState<CourtSearchScreen> {
  late final TextEditingController _searchController;
  int _viewMode = 0; // 0: Danh sách, 1: Bản đồ
  bool _onlyActive = true;

  final List<String> _courtImages = const [
    'assets/images/chitiet.png',
    'assets/images/san1.jpg',
    'assets/images/san2.jpg',
    'assets/images/san3.jpg',
    'assets/images/san4.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courtAsync = ref.watch(singleCourtProvider);
    final subCourtsAsync = ref.watch(homeSubCourtsProvider);
    final formatter = NumberFormat('#,###', 'vi_VN');

    final court = courtAsync.value;
    final courtName = court?.name ?? 'Sân cầu lông Cầu Nối';
    final courtAddress = court?.address.isNotEmpty == true
        ? court!.address
        : 'TP. Hồ Chí Minh';
    final pricePerHour =
        (court?.pricePerHour ?? 0) > 0 ? court!.pricePerHour.toInt() : 120000;
    final mapCenter = (court != null && court.latitude != 0 && court.longitude != 0)
        ? LatLng(court.latitude, court.longitude)
        : const LatLng(10.73, 106.7);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (Navigator.canPop(context))
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: AppColors.primary),
                          onPressed: () => Navigator.pop(context),
                        ),
                      if (Navigator.canPop(context)) const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Tìm sân gần bạn',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    courtAddress,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppColors.textSecondary, size: 20),
                      hintText: 'Tên sân, khu vực hoặc địa chỉ',
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _onlyActive = !_onlyActive),
                          child: CauNoiPill(
                            label: _onlyActive ? 'Đang mở cửa ✓' : 'Tất cả sân',
                            backgroundColor: _onlyActive
                                ? AppColors.primarySoft
                                : AppColors.surfaceMuted,
                            textColor: _onlyActive
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const CauNoiPill(
                          label: 'Trong 5 km',
                          backgroundColor: AppColors.primarySoft,
                          textColor: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        CauNoiPill(
                          label: 'Từ ${formatter.format(pricePerHour)} đ/giờ',
                          backgroundColor: AppColors.primarySoft,
                          textColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  CauNoiSegmentedTabs(
                    tabs: const ['Danh sách', 'Bản đồ'],
                    selectedIndex: _viewMode,
                    onChanged: (i) => setState(() => _viewMode = i),
                  ),
                ],
              ),
            ),

            Expanded(
              child: subCourtsAsync.when(
                data: (subCourts) {
                  final query = _searchController.text.trim().toLowerCase();
                  final filtered = subCourts.where((sc) {
                    if (_onlyActive && !sc.isActive) return false;
                    if (query.isEmpty) return true;
                    return sc.subCourtName.toLowerCase().contains(query) ||
                        courtName.toLowerCase().contains(query) ||
                        courtAddress.toLowerCase().contains(query);
                  }).toList();

                  if (_viewMode == 1) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: mapCenter,
                            initialZoom: 15,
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
                                  width: 170,
                                  height: 44,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryDark,
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.location_on_rounded,
                                            color: AppColors.accentLime, size: 16),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            '$courtName · ${pricePerHour ~/ 1000}k',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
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
                    );
                  }

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'Không tìm thấy sân phù hợp.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${filtered.length} sân phù hợp',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Text(
                              'Gần nhất',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        );
                      }
                      final subCourt = filtered[index - 1];
                      final img = _courtImages[(index - 1) % _courtImages.length];

                      return CauNoiCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CourtDetailScreen(
                                courtName: courtName,
                                subCourt: subCourt,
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
                                        '$courtName · ${subCourt.subCourtName}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        courtAddress,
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
                                  subCourt.isActive
                                      ? 'Sẵn sàng đặt lịch'
                                      : 'Đang bảo trì',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: subCourt.isActive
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
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Lỗi tải danh sách sân: $e')),
              ),
            ),
          ],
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
        currentIndex: 1,
        onTap: (index) => CauNoiNav.navigateToTab(context, 1, index),
      ),
    );
  }
}
