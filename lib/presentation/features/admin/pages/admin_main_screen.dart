import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../auth/pages/login_screen.dart';
import '../../auth/providers/user_provider.dart';
import './admin_booking_management_screen.dart';
import './admin_booking_screen.dart';
import './admin_dashboard_screen.dart';
import './admin_transaction_approval_screen.dart';
import './admin_user_management_screen.dart';

final adminMenuIndexProvider = StateProvider<int>((ref) => 0);

/// Giao diện Quản trị viên & Quản lý sân đồng bộ hệ thống Cầu Nối
class AdminMainScreen extends ConsumerWidget {
  const AdminMainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(adminMenuIndexProvider);
    final userAsync = ref.watch(userDataProvider);

    final List<Widget> pages = const [
      AdminDashboardScreen(),
      AdminUserManagementScreen(),
      AdminBookingScreen(),
      AdminBookingManagementScreen(),
      AdminTransactionApprovalScreen(),
    ];

    final adminName = userAsync.maybeWhen(
      data: (d) => (d?['full_name'] ?? 'Quản trị viên').toString(),
      orElse: () => 'Quản trị viên',
    );
    final adminAvatar = userAsync.maybeWhen(
      data: (d) => d?['avatar_base64']?.toString(),
      orElse: () => null,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Row(
          children: [
            Flexible(
              child: Text(
                _getTitle(currentIndex),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const CauNoiPill(
              label: 'ADMIN',
              backgroundColor: AppColors.accentLime,
              textColor: AppColors.primaryDark,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CauNoiAvatar(
              name: adminName,
              avatarBase64: adminAvatar,
              radius: 17,
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(context, ref, adminName, adminAvatar),
      body: pages[currentIndex],
      bottomNavigationBar: _buildAdminBottomNav(ref, currentIndex),
    );
  }

  String _getTitle(int index) {
    switch (index) {
      case 0:
        return 'Bảng điều khiển';
      case 1:
        return 'Người dùng';
      case 2:
        return 'Đặt sân tại quầy';
      case 3:
        return 'Quản lý lịch đặt';
      case 4:
        return 'Duyệt giao dịch';
      default:
        return 'Quản trị';
    }
  }

  Widget _buildAdminBottomNav(WidgetRef ref, int currentIndex) {
    final items = const [
      (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Tổng quan'),
      (Icons.people_outline_rounded, Icons.people_rounded, 'Người dùng'),
      (Icons.add_box_outlined, Icons.add_box_rounded, 'Đặt sân'),
      (Icons.event_note_outlined, Icons.event_note_rounded, 'Lịch đặt'),
      (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, 'Giao dịch'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (index) {
              final (icon, activeIcon, label) = items[index];
              final isActive = index == currentIndex;
              final color = isActive ? AppColors.primary : AppColors.textSecondary;
              return Expanded(
                child: InkWell(
                  onTap: () => ref.read(adminMenuIndexProvider.notifier).state = index,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isActive ? activeIcon : icon, color: color, size: 22),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: color,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: isActive ? 18 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    WidgetRef ref,
    String adminName,
    String? adminAvatar,
  ) {
    final currentIndex = ref.watch(adminMenuIndexProvider);

    return Drawer(
      backgroundColor: AppColors.primaryDark,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accentLime,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.sports_tennis_rounded,
                      color: AppColors.primaryDark,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'cầu nối',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'QUẢN LÝ SÂN & HỆ THỐNG',
                        style: TextStyle(
                          color: AppColors.accentLime,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 12),
            _buildMenuItem(context, ref, Icons.dashboard_outlined, 'Bảng điều khiển', 0, currentIndex),
            _buildMenuItem(context, ref, Icons.people_outline_rounded, 'Người dùng', 1, currentIndex),
            _buildMenuItem(context, ref, Icons.sports_tennis_outlined, 'Đặt sân tại quầy', 2, currentIndex),
            _buildMenuItem(context, ref, Icons.receipt_long_outlined, 'Quản lý lịch đặt', 3, currentIndex),
            _buildMenuItem(context, ref, Icons.account_balance_wallet_outlined, 'Duyệt giao dịch', 4, currentIndex),
            const Spacer(),
            Container(
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CauNoiAvatar(
                    name: adminName,
                    avatarBase64: adminAvatar,
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          adminName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const Text(
                          'Quản trị viên',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đăng xuất',
                    icon: const Icon(Icons.logout_rounded, color: AppColors.accentLime),
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      ref.invalidate(userDataProvider);
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    WidgetRef ref,
    IconData icon,
    String title,
    int index,
    int currentIndex,
  ) {
    final isSelected = index == currentIndex;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        onTap: () {
          ref.read(adminMenuIndexProvider.notifier).state = index;
          Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accentLime : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? AppColors.primaryDark : Colors.white70,
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? AppColors.primaryDark : Colors.white,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
