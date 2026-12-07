import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import './user_detail_bottom_sheet.dart';

class UserListItem extends ConsumerWidget {
  final Map<String, dynamic> userData;

  const UserListItem({super.key, required this.userData});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormatter = NumberFormat('#,###', 'vi_VN');
    final isLocked = userData['is_locked'] ?? false;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isSelf = userData['firebase_uid'] == currentUserId;
    final fullName = (userData['full_name'] ?? 'N/A').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CauNoiCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CauNoiAvatar(
                    name: fullName,
                    avatarBase64: userData['avatar_base64']?.toString(),
                    radius: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          (userData['email'] ?? 'N/A').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            CauNoiPill(
                              label: (userData['role'] ?? 'PLAYER')
                                  .toString()
                                  .toUpperCase(),
                              backgroundColor: AppColors.primarySoft,
                              textColor: AppColors.primary,
                            ),
                            CauNoiPill(
                              label: (userData['skill_level'] ?? 'Mới bắt đầu')
                                  .toString(),
                              backgroundColor: AppColors.surfaceMuted,
                              textColor: AppColors.textSecondary,
                            ),
                            if (isLocked)
                              const CauNoiPill(
                                label: 'ĐÃ KHOÁ',
                                backgroundColor: AppColors.errorSoft,
                                textColor: AppColors.error,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildActionButton(
                        isLocked ? 'Mở khoá' : 'Khoá',
                        isLocked ? AppColors.primary : AppColors.error,
                        isLocked ? Icons.lock_open_rounded : Icons.lock_outline,
                        isSelf ? null : () => _toggleLock(context, isLocked),
                      ),
                      const SizedBox(height: 8),
                      _buildActionButton(
                        'Phân quyền',
                        AppColors.primary,
                        Icons.admin_panel_settings_outlined,
                        () => _promoteUser(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => _showUserDetails(context),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBottomStat(
                      Icons.phone_outlined,
                      (userData['phone'] ?? 'N/A').toString(),
                    ),
                    _buildBottomStat(
                      Icons.account_balance_wallet_outlined,
                      '${currencyFormatter.format(userData['wallet_balance'] ?? 0)} đ',
                    ),
                    _buildBottomStat(
                      Icons.star_rounded,
                      '${userData['reliability_score'] ?? 100}%',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    Color color,
    IconData icon,
    VoidCallback? onTap,
  ) {
    final isDisabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDisabled ? 0.05 : 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: color.withValues(alpha: isDisabled ? 0.35 : 1.0),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color.withValues(alpha: isDisabled ? 0.35 : 1.0),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomStat(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  void _toggleLock(BuildContext context, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userData['id'])
          .update({'is_locked': !currentStatus});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus ? 'Đã mở khoá tài khoản' : 'Đã khoá tài khoản',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    }
  }

  void _promoteUser(BuildContext context) async {
    final currentRole = userData['role'] ?? 'player';
    final newRole = currentRole == 'admin' ? 'player' : 'admin';

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userData['id'])
          .update({'role': newRole});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã đổi vai trò sang $newRole')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    }
  }

  void _showUserDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UserDetailBottomSheet(userData: userData),
    );
  }
}
