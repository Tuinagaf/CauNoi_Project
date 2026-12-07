import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_nav.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../../common_widgets/main_footer.dart';
import '../../ai/pages/ai_chat_screen.dart';
import '../../auth/providers/auth_state_provider.dart';
import '../widgets/activity_card.dart';

/// Helper to fetch details for a list of bookings
Future<List<Map<String, dynamic>>> _fetchDetails(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
  final activities = <Map<String, dynamic>>[];
  final db = FirebaseFirestore.instance;

  for (var doc in docs) {
    final data = doc.data();
    final subCourtId = data['sub_court_id'] as String;

    final subCourtDoc = await db.collection('sub_courts').doc(subCourtId).get();
    if (subCourtDoc.exists) {
      final subCourtData = subCourtDoc.data()!;
      final courtId = subCourtData['court_id'] as String;
      final courtDoc = await db.collection('courts').doc(courtId).get();
      if (courtDoc.exists) {
        final courtData = courtDoc.data()!;
        data['sub_court_name'] =
            subCourtData['sub_court_name'] ?? 'Sân chưa đặt tên';
        data['court_name'] = courtData['name'];
      }
    }

    final hostId = data['player_id'] as String;
    final hostDoc = await db
        .collection('users')
        .where('firebase_uid', isEqualTo: hostId)
        .limit(1)
        .get();
    if (hostDoc.docs.isNotEmpty) {
      data['host_phone'] = hostDoc.docs.first.data()['phone'] ?? '';
    }

    data['id'] = doc.id;
    activities.add(data);
  }
  return activities;
}

final directBookingsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('bookings')
      .where('player_id', isEqualTo: user.uid)
      .snapshots()
      .asyncMap((snap) => _fetchDetails(snap.docs));
});

final joinedBookingsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return Stream.value([]);

  final db = FirebaseFirestore.instance;

  return db
      .collection('match_members')
      .where('user_id', isEqualTo: user.uid)
      .snapshots()
      .asyncMap((snap) async {
    final activities = <Map<String, dynamic>>[];
    for (var memberDoc in snap.docs) {
      final matchPostId = memberDoc['match_post_id'] as String;
      final postDoc = await db.collection('match_posts').doc(matchPostId).get();

      if (postDoc.exists) {
        final bookingId = postDoc['booking_id'] as String;
        final bookingDoc =
            await db.collection('bookings').doc(bookingId).get();

        if (bookingDoc.exists) {
          final data = bookingDoc.data()!;
          final subCourtId = data['sub_court_id'] as String;

          final subCourtDoc =
              await db.collection('sub_courts').doc(subCourtId).get();
          if (subCourtDoc.exists) {
            final subCourtData = subCourtDoc.data()!;
            final courtId = subCourtData['court_id'] as String;
            final courtDoc = await db.collection('courts').doc(courtId).get();
            if (courtDoc.exists) {
              final courtData = courtDoc.data()!;
              data['sub_court_name'] =
                  subCourtData['sub_court_name'] ?? 'Sân chưa đặt tên';
              data['court_name'] = courtData['name'];
            }
          }
          final hostId = data['player_id'] as String;
          final hostDocSnap = await db
              .collection('users')
              .where('firebase_uid', isEqualTo: hostId)
              .limit(1)
              .get();
          if (hostDocSnap.docs.isNotEmpty) {
            data['host_phone'] = hostDocSnap.docs.first.data()['phone'] ?? '';
          }

          data['id'] = bookingDoc.id;
          activities.add(data);
        }
      }
    }
    return activities;
  });
});

final userActivitiesProvider =
    Provider<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final direct = ref.watch(directBookingsProvider);
  final joined = ref.watch(joinedBookingsProvider);

  if (direct is AsyncError) return direct;
  if (joined is AsyncError) return joined;
  if (direct is AsyncLoading || joined is AsyncLoading) {
    return const AsyncLoading();
  }

  final all = [...direct.value!, ...joined.value!];
  all.sort((a, b) => (b['booking_date'] as Timestamp)
      .compareTo(a['booking_date'] as Timestamp));

  final seenIds = <String>{};
  final unique = all.where((a) => seenIds.add(a['id'] as String)).toList();

  return AsyncValue.data(unique);
});

/// Màn hình 09 · Lịch đặt của tôi (Cầu Nối)
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int _selectedTab = 0; // 0: Sắp tới, 1: Đã chơi, 2: Đã hủy

  @override
  Widget build(BuildContext context) {
    final activitiesAsync = ref.watch(userActivitiesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                'Lịch của tôi',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Sắp xếp giờ chơi, không lỡ cuộc hẹn.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: activitiesAsync.when(
                data: (activities) {
                  final now = DateTime.now();

                  final upcoming = activities.where((a) {
                    final date = (a['booking_date'] as Timestamp).toDate();
                    final status = a['status'] as String;
                    final endTime = a['end_time'] as String? ?? '00:00';
                    final isUpcomingStatus = status == 'confirmed' ||
                        status == 'ongoing' ||
                        status == 'pending_confirmation' ||
                        status == 'cancellation_pending';
                    try {
                      final endParts = endTime.split(':');
                      final endDateTime = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        int.parse(endParts[0]),
                        int.parse(endParts[1]),
                      );
                      return isUpcomingStatus && endDateTime.isAfter(now);
                    } catch (_) {
                      return isUpcomingStatus &&
                          date.isAfter(now.subtract(const Duration(days: 1)));
                    }
                  }).toList();

                  final finished = activities.where((a) {
                    final date = (a['booking_date'] as Timestamp).toDate();
                    final status = a['status'] as String;
                    final endTime = a['end_time'] as String? ?? '00:00';
                    try {
                      final endParts = endTime.split(':');
                      final endDateTime = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        int.parse(endParts[0]),
                        int.parse(endParts[1]),
                      );
                      return status == 'confirmed' && endDateTime.isBefore(now);
                    } catch (_) {
                      return status == 'confirmed' &&
                          date.isBefore(now.subtract(const Duration(days: 1)));
                    }
                  }).toList();

                  final cancelled = activities
                      .where((a) => a['status'] == 'cancelled')
                      .toList();

                  final currentList = _selectedTab == 0
                      ? upcoming
                      : (_selectedTab == 1 ? finished : cancelled);
                  final category = _selectedTab == 0
                      ? 'upcoming'
                      : (_selectedTab == 1 ? 'finished' : 'cancelled');

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: CauNoiSegmentedTabs(
                          tabs: [
                            'Sắp tới · ${upcoming.length}',
                            'Đã chơi · ${finished.length}',
                            'Đã hủy · ${cancelled.length}',
                          ],
                          selectedIndex: _selectedTab,
                          onChanged: (i) => setState(() => _selectedTab = i),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: _buildActivityList(currentList, category),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Lỗi: $err')),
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
        currentIndex: 2,
        onTap: (index) => CauNoiNav.navigateToTab(context, 2, index),
      ),
    );
  }

  Widget _buildActivityList(List<Map<String, dynamic>> list, String category) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CauNoiCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 38,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Chưa có lịch đặt nào ở mục này.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Hãy tìm sân gần bạn và đặt khung giờ yêu thích nhé!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 100),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return ActivityCard(
          data: list[index],
          category: category,
        );
      },
    );
  }
}
