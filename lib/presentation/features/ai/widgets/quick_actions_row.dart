import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Hàng nút gợi ý nhanh đồng bộ với bộ pill Cầu Nối
class QuickActionsRow extends StatelessWidget {
  final Function(String) onActionTap;

  const QuickActionsRow({super.key, required this.onActionTap});

  @override
  Widget build(BuildContext context) {
    final actions = [
      (icon: Icons.stadium_outlined, label: 'Sân trống tối nay'),
      (icon: Icons.today_outlined, label: 'Hôm nay tôi có gì?'),
      (icon: Icons.sports_tennis_outlined, label: 'Khi nào tôi chơi tiếp?'),
      (icon: Icons.calendar_month_outlined, label: 'Lịch 7 ngày tới'),
      (icon: Icons.history_rounded, label: 'Đặt lại lịch tuần trước'),
    ];

    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: actions.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final action = actions[index];
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => onActionTap(action.label),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        action.icon,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        action.label,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
