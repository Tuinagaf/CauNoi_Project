import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Logo "cầu nối" theo chuẩn thiết kế mới
class CauNoiLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;

  const CauNoiLogo({
    super.key,
    this.iconSize = 36,
    this.fontSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.accentLime,
            borderRadius: BorderRadius.circular(iconSize * 0.3),
          ),
          child: Icon(
            Icons.sports_tennis_rounded,
            color: AppColors.primaryDark,
            size: iconSize * 0.58,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'cầu nối',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryDark,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }
}

/// Thẻ chuẩn nền trắng viền mảnh bo tròn 16px
class CauNoiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;

  const CauNoiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.borderRadius = 18,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final container = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );

    if (onTap == null) return container;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: container,
      ),
    );
  }
}

/// Nhãn Pill nhỏ (Đang tuyển, Trung bình, 2/4 người, Đã xác nhận...)
class CauNoiPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const CauNoiPill({
    super.key,
    required this.label,
    this.backgroundColor = AppColors.primarySoft,
    this.textColor = AppColors.primary,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ AI / Gợi ý thông minh màu xanh đậm đặc trưng của Cầu Nối
class CauNoiAiBannerCard extends StatelessWidget {
  final String badgeText;
  final String title;
  final String subtitle;
  final String? description;
  final String actionLabel;
  final VoidCallback onTap;

  const CauNoiAiBannerCard({
    super.key,
    this.badgeText = 'GỢI Ý DÀNH CHO BẠN',
    required this.title,
    required this.subtitle,
    this.description,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.accentLime,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    badgeText,
                    style: const TextStyle(
                      color: AppColors.accentLime,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (description != null && description!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  description!,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    actionLabel,
                    style: const TextStyle(
                      color: AppColors.accentLime,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(
                    Icons.north_east_rounded,
                    color: AppColors.accentLime,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thanh Segmented Control nền xám nhạt, tab đang chọn nền trắng bo tròn
class CauNoiSegmentedTabs extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const CauNoiSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = index == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Avatar tròn hiển thị ảnh base64 hoặc 2 chữ cái đầu (MA, HN, TH...)
class CauNoiAvatar extends StatelessWidget {
  final String name;
  final String? avatarBase64;
  final double radius;

  const CauNoiAvatar({
    super.key,
    required this.name,
    this.avatarBase64,
    this.radius = 20,
  });

  String _initials(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'CN';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? img;
    if (avatarBase64 != null && avatarBase64!.isNotEmpty) {
      try {
        img = MemoryImage(base64Decode(avatarBase64!));
      } catch (_) {}
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      backgroundImage: img,
      child: img == null
          ? Text(
              _initials(name),
              style: TextStyle(
                fontSize: radius * 0.68,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            )
          : null,
    );
  }
}

/// Nút nổi gọn gàng để mở Trợ lý AI Gemini đồng bộ với thiết kế Cầu Nối
class CauNoiAiFab extends StatelessWidget {
  final VoidCallback onPressed;

  const CauNoiAiFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onPressed,
      backgroundColor: AppColors.primaryDark,
      foregroundColor: AppColors.accentLime,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
      label: const Text(
        'Trợ lý AI',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: Colors.white,
        ),
      ),
    );
  }
}
