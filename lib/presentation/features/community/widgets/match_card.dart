import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/match_post_view_model.dart';
import '../../../../presentation/features/auth/providers/user_profile_provider.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../profile/pages/public_profile_screen.dart';

class MatchCard extends ConsumerWidget {
  final MatchPostViewModel match;
  final bool isMyPost;
  final VoidCallback? onJoinPressed;
  final VoidCallback? onDetailPressed;

  const MatchCard({
    super.key,
    required this.match,
    this.isMyPost = false,
    this.onJoinPressed,
    this.onDetailPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hostDataAsync = ref.watch(userProfileProvider(match.hostId));
    final hostAvatar = hostDataAsync.maybeWhen(
      data: (data) => data?['avatar_base64'] as String?,
      orElse: () => match.hostAvatarBase64,
    );

    final now = DateTime.now();
    final isToday = match.bookingDate.day == now.day &&
        match.bookingDate.month == now.month &&
        match.bookingDate.year == now.year;
    final dateStr = isToday
        ? 'Hôm nay'
        : DateFormat('dd/MM/yyyy').format(match.bookingDate);
    final isFull = match.status == 'full' || match.slotsNeeded <= 0;
    final rating = (match.hostReliabilityScore / 100 * 5).clamp(0.0, 5.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: CauNoiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status + Skill pills
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                CauNoiPill(
                  label: isFull ? 'Đã đủ đội' : 'Đang tuyển',
                  backgroundColor:
                      isFull ? AppColors.surfaceMuted : AppColors.primarySoft,
                  textColor:
                      isFull ? AppColors.textSecondary : AppColors.primary,
                ),
                CauNoiPill(
                  label: match.skillLevel,
                  backgroundColor: AppColors.surfaceMuted,
                  textColor: AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Title
            Text(
              match.title,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),

            // Schedule & Venue
            Text(
              '$dateStr · ${match.startTime}–${match.endTime}\n${match.courtName} · ${match.subCourtName}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),

            // Host row (tap to view Public Profile 18!)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PublicProfileScreen(
                      userId: match.hostId,
                      fallbackName: match.hostName,
                    ),
                  ),
                );
              },
              child: Row(
                children: [
                  CauNoiAvatar(
                    name: match.hostName,
                    avatarBase64: hostAvatar,
                    radius: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          match.hostName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Độ uy tín ${match.hostReliabilityScore.toInt()}% · ${rating.toStringAsFixed(1)} ★',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Slots badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CauNoiPill(
                  label: isFull
                      ? 'Đủ thành viên (${match.memberIds.length + 1})'
                      : 'Cần thêm ${match.slotsNeeded} người',
                  backgroundColor:
                      isFull ? AppColors.surfaceMuted : AppColors.accentLime,
                  textColor:
                      isFull ? AppColors.textSecondary : AppColors.primaryDark,
                ),
                Text(
                  '${match.memberIds.length + 1} đang tham gia',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // CTA Button
            if (isMyPost && onDetailPressed != null)
              OutlinedButton(
                onPressed: onDetailPressed,
                child: const Text('Xem phòng nhóm & chi tiết'),
              )
            else if (!isMyPost && !isFull && onJoinPressed != null)
              OutlinedButton(
                onPressed: onJoinPressed,
                child: const Text('Xem trận & tham gia'),
              ),
          ],
        ),
      ),
    );
  }
}
