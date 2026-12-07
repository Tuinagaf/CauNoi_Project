import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/match_post_view_model.dart';
import '../../../common_widgets/cau_noi_nav.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../../common_widgets/main_footer.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../providers/community_provider.dart';
import '../widgets/match_card.dart';
import '../widgets/match_detail_dialog.dart';
import '../widgets/post_match_bottom_sheet.dart';
import 'match_join_handler.dart';

/// Màn hình 11 · Cộng đồng tìm trận (Cầu Nối)
class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _skillLevels = [
    'Tất cả',
    'Mới bắt đầu',
    'Chơi ổn',
    'Chơi tốt',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(communityTabProvider);
    final skillFilter = ref.watch(skillFilterProvider);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    final postsAsync = currentTab == 1
        ? ref.watch(myPostsProvider)
        : ref.watch(filteredPostsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tìm đồng đội, thêm niềm vui',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Những trận cầu quanh bạn đang mở tuyển thành viên',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Primary CTA: Đăng bài tìm người
                    ElevatedButton.icon(
                      onPressed: () => _openPostSheet(context),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Đăng bài tìm người'),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Tìm trận',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        hintText: 'Sân, khu vực hoặc tên chủ trận',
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
                    const SizedBox(height: 14),

                    // Segmented Tabs: Đang tuyển / Nhóm của tôi
                    CauNoiSegmentedTabs(
                      tabs: const ['Đang tuyển', 'Nhóm của tôi'],
                      selectedIndex: currentTab,
                      onChanged: (index) =>
                          ref.read(communityTabProvider.notifier).state = index,
                    ),
                    const SizedBox(height: 12),

                    // Skill filter pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _skillLevels.map((level) {
                          final selected = skillFilter == level;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => ref
                                  .read(skillFilterProvider.notifier)
                                  .state = level,
                              child: CauNoiPill(
                                label: level,
                                backgroundColor: selected
                                    ? AppColors.primary
                                    : AppColors.primarySoft,
                                textColor: selected
                                    ? Colors.white
                                    : AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // AI Match Recommendation Card
                    CauNoiAiBannerCard(
                      title: 'Gợi ý trận hợp gu cùng AI.',
                      subtitle: 'Tìm nhanh kèo cầu lông theo trình độ & giờ rảnh của bạn',
                      actionLabel: 'Hỏi Trợ lý AI ngay',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AiChatScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          currentTab == 1
                              ? 'Nhóm & trận của tôi'
                              : 'Trận đang tìm người',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          '7 ngày tới',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            postsAsync.when(
              data: (posts) {
                final query = _searchController.text.trim().toLowerCase();
                final filtered = query.isEmpty
                    ? posts
                    : posts.where((m) {
                        return m.title.toLowerCase().contains(query) ||
                            m.courtName.toLowerCase().contains(query) ||
                            m.subCourtName.toLowerCase().contains(query) ||
                            m.hostName.toLowerCase().contains(query);
                      }).toList();

                if (filtered.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      child: CauNoiCard(
                        child: Center(
                          child: Text(
                            currentTab == 1
                                ? 'Bạn chưa có trận nào trong 7 ngày tới.'
                                : 'Không có trận nào phù hợp trong 7 ngày tới.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 100),
                  sliver: SliverList.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final match = filtered[index];
                      final isMyMatch = match.hostId == currentUserId ||
                          match.memberIds.contains(currentUserId) ||
                          currentTab == 1;

                      return MatchCard(
                        match: match,
                        isMyPost: isMyMatch,
                        onJoinPressed: !isMyMatch
                            ? () => MatchJoinHandler.handleJoinMatch(
                                  context,
                                  ref,
                                  match,
                                )
                            : null,
                        onDetailPressed: isMyMatch
                            ? () => _showMatchDetail(context, match)
                            : null,
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (err, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(child: Text('Lỗi: $err')),
                ),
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
        currentIndex: 3,
        onTap: (index) => CauNoiNav.navigateToTab(context, 3, index),
      ),
    );
  }

  void _showMatchDetail(BuildContext context, MatchPostViewModel match) {
    showDialog(
      context: context,
      builder: (context) => MatchDetailDialog(match: match),
    );
  }

  void _openPostSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PostMatchBottomSheet(),
    );
  }
}
