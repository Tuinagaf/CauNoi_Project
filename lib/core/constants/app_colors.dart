import 'package:flutter/material.dart';

class AppColors {
  // Palette chính theo bộ giao diện mới "Cầu Nối"
  static const Color primary = Color(0xFF15573E); // Xanh rừng đậm (Chủ đạo, CTA)
  static const Color primaryDark = Color(0xFF113B2B); // Xanh đậm (AI Banner, Header tối)
  static const Color primarySoft = Color(0xFFE8F3EC); // Mint nhạt (Badge, Highlight card)
  static const Color secondary = Color(0xFF2E7D5B); // Xanh phụ trợ
  static const Color accent = Color(0xFFD4F56B); // Xanh chanh nổi bật (Pill / Logo bg)
  static const Color accentLime = Color(0xFFD4F56B);

  // Nền & bề mặt
  static const Color background = Color(0xFFF7F8F5); // Trắng ngà sạch
  static const Color homeBackground = Color(0xFFF7F8F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEDF0EC); // Nền segmented tab / chip xám nhạt
  static const Color border = Color(0xFFE5EAE6); // Viền mảnh tinh tế

  // Trạng thái
  static const Color error = Color(0xFFD9534F);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color warning = Color(0xFF9A6700);
  static const Color warningSoft = Color(0xFFFFF4DE);

  // Màu bổ trợ cho Text và UI Elements
  static const Color white = Colors.white;
  static const Color textPrimary = Color(0xFF16251E); // Chữ đen ánh xanh đậm
  static const Color textSecondary = Color(0xFF6B7872); // Chữ phụ xám xanh
  static const Color inputBorder = Color(0xFFDFE5E1);

  // Mapping theo nghiệp vụ sân cầu lông
  static const Color courtAvailable = primary;
  static const Color courtBooked = Color(0xFFE2EAE4);
  static const Color courtSelected = primary;
  static const Color courtReserved = Color(0xFFE2EAE4);

  // Trạng thái kèo đấu (Match Status)
  static const Color matchOpen = primary;
  static const Color matchFull = textSecondary;
}
