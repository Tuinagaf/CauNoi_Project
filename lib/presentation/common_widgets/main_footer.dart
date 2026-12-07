import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Thanh điều hướng đáy 5 tab chuẩn giao diện Cầu Nối:
/// 0: Trang chủ · 1: Tìm sân · 2: Lịch đặt · 3: Cộng đồng · 4: Cá nhân
class MainFooter extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const MainFooter({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _buildNavItem(Icons.home_outlined, Icons.home_rounded, 'Trang chủ', 0),
              _buildNavItem(Icons.search_rounded, Icons.search_rounded, 'Tìm sân', 1),
              _buildNavItem(Icons.calendar_today_outlined, Icons.calendar_today_rounded, 'Lịch đặt', 2),
              _buildNavItem(Icons.groups_outlined, Icons.groups_rounded, 'Cộng đồng', 3),
              _buildNavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Cá nhân', 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    IconData activeIcon,
    String label,
    int index,
  ) {
    final bool isActive = currentIndex == index;
    final color = isActive ? AppColors.primary : AppColors.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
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
  }
}
