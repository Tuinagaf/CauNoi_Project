import 'package:flutter/material.dart';
import '../features/activity/pages/activity_screen.dart';
import '../features/community/pages/community_screen.dart';
import '../features/court/pages/court_search_screen.dart';
import '../features/court/pages/home_screen.dart';
import '../features/profile/pages/profile_screen.dart';

/// Điều hướng đồng bộ cho 5 tab dưới đáy:
/// 0: Trang chủ · 1: Tìm sân · 2: Lịch đặt · 3: Cộng đồng · 4: Cá nhân
class CauNoiNav {
  static void navigateToTab(
    BuildContext context,
    int currentIndex,
    int targetIndex,
  ) {
    if (currentIndex == targetIndex) return;

    Widget destination;
    switch (targetIndex) {
      case 0:
        destination = const HomeScreen();
        break;
      case 1:
        destination = const CourtSearchScreen();
        break;
      case 2:
        destination = const ActivityScreen();
        break;
      case 3:
        destination = const CommunityScreen();
        break;
      case 4:
        destination = const ProfileScreen();
        break;
      default:
        return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => destination,
        transitionDuration: const Duration(milliseconds: 160),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
      (route) => false,
    );
  }
}
