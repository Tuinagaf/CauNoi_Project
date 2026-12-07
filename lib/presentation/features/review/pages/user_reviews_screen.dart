import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../providers/review_provider.dart';
import '../widgets/review_tile.dart';

class UserReviewsScreen extends ConsumerStatefulWidget {
  final String userId;

  const UserReviewsScreen({super.key, required this.userId});

  @override
  ConsumerState<UserReviewsScreen> createState() => _UserReviewsScreenState();
}

class _UserReviewsScreenState extends ConsumerState<UserReviewsScreen> {
  int? _selectedStarFilter;

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(userProfileReviewsProvider(widget.userId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Đánh giá & phản hồi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _starChip(null, 'Tất cả'),
                  const SizedBox(width: 8),
                  _starChip(5, '5 ★'),
                  const SizedBox(width: 8),
                  _starChip(4, '4 ★'),
                  const SizedBox(width: 8),
                  _starChip(3, '3 ★'),
                  const SizedBox(width: 8),
                  _starChip(2, '2 ★'),
                  const SizedBox(width: 8),
                  _starChip(1, '1 ★'),
                ],
              ),
            ),
          ),
          Expanded(
            child: reviewsAsync.when(
              data: (reviews) {
                final filteredReviews = _selectedStarFilter == null
                    ? reviews
                    : reviews
                        .where((r) => r.ratingScore == _selectedStarFilter)
                        .toList();

                if (filteredReviews.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: CauNoiCard(
                        child: const Text(
                          'Chưa có đánh giá nào phù hợp.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: filteredReviews.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ReviewTile(review: filteredReviews[index]),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text('Lỗi: $e',
                    style: const TextStyle(color: AppColors.error)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _starChip(int? star, String label) {
    final selected = _selectedStarFilter == star;
    return GestureDetector(
      onTap: () => setState(() => _selectedStarFilter = star),
      child: CauNoiPill(
        label: label,
        backgroundColor: selected ? AppColors.primary : AppColors.primarySoft,
        textColor: selected ? Colors.white : AppColors.primary,
      ),
    );
  }
}
