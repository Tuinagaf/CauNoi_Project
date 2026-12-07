import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/sub_court_model.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../auth/providers/user_provider.dart';
import '../../community/providers/community_provider.dart';
import '../../transaction/pages/viet_qr_payment_screen.dart';
import '../../transaction/providers/transaction_provider.dart';
import '../widgets/booking_user_info_box.dart';
import '../widgets/find_teammates_dialog.dart';

/// Màn hình 07 · Xác nhận & chọn hình thức thanh toán (Cầu Nối - Bước 2/3)
class BookingDetailScreen extends ConsumerStatefulWidget {
  final String courtName;
  final SubCourtModel subCourt;
  final DateTime bookingDate;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  const BookingDetailScreen({
    super.key,
    required this.courtName,
    required this.subCourt,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
  });

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  final bool _isLoading = false;
  int _selectedMode = 0; // 0: Đặt cọc 30% + tìm đồng đội, 1: Thanh toán đủ đánh riêng

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  double _calculatePrice() {
    final startDT = DateTime(2026, 1, 1, widget.startTime.hour, widget.startTime.minute);
    final endDT = DateTime(2026, 1, 1, widget.endTime.hour, widget.endTime.minute);

    double totalPrice = 0;
    DateTime temp = startDT;
    const stepMinutes = 15;

    while (temp.isBefore(endDT)) {
      final hour = temp.hour;
      final isGolden = (hour >= 5 && hour < 7) || (hour >= 20 && hour < 22);
      final pricePerMinute = (isGolden ? 40000 : 150000) / 60;

      final remainingMinutes = endDT.difference(temp).inMinutes;
      final currentStep =
          remainingMinutes < stepMinutes ? remainingMinutes : stepMinutes;

      totalPrice += currentStep * pricePerMinute;
      temp = temp.add(Duration(minutes: currentStep));
    }

    return totalPrice;
  }

  Future<String> _generateMatchPostId() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('match_posts').get();
    int maxNum = 0;
    for (final doc in snapshot.docs) {
      if (doc.id.startsWith('MP_')) {
        final num = int.tryParse(doc.id.replaceFirst('MP_', '')) ?? 0;
        if (num > maxNum) maxNum = num;
      }
    }
    return 'MP_${(maxNum + 1).toString().padLeft(3, '0')}';
  }

  Future<String> _generateBookingId() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('bookings').get();
    int maxNum = 0;
    for (final doc in snapshot.docs) {
      if (doc.id.startsWith('BK_')) {
        final num = int.tryParse(doc.id.replaceFirst('BK_', '')) ?? 0;
        if (num > maxNum) maxNum = num;
      }
    }
    return 'BK_${(maxNum + 1).toString().padLeft(3, '0')}';
  }

  String _getUserFullName() {
    final userData = ref.read(userDataProvider).value;
    return userData?['full_name'] ?? 'Người dùng';
  }

  void _bookAlone() {
    final fullName = _getUserFullName();
    final totalPrice = _calculatePrice();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VietQRPaymentScreen(
          paymentType: 'full_payment',
          totalAmount: totalPrice,
          payAmount: totalPrice,
          courtName: widget.courtName,
          subCourtName: widget.subCourt.subCourtName,
          formattedDate: DateFormat('dd/MM/yyyy').format(widget.bookingDate),
          startTime: _formatTime(widget.startTime),
          endTime: _formatTime(widget.endTime),
          fullName: fullName,
          onPaymentConfirmed: _saveBookingAlone,
        ),
      ),
    );
  }

  Future<void> _saveBookingAlone() async {
    final currentUser = FirebaseAuth.instance.currentUser!;
    final db = FirebaseFirestore.instance;
    final txRepo = ref.read(transactionRepositoryProvider);

    final bookingId = await _generateBookingId();
    final totalPrice = _calculatePrice();

    await db.collection('bookings').doc(bookingId).set({
      'player_id': currentUser.uid,
      'sub_court_id': widget.subCourt.subCourtId,
      'booking_date': Timestamp.fromDate(widget.bookingDate),
      'start_time': _formatTime(widget.startTime),
      'end_time': _formatTime(widget.endTime),
      'status': 'pending_confirmation',
      'total_price': totalPrice.toInt(),
      'payment_method': 'Chuyển khoản ngân hàng',
      'check_in_status': false,
      'created_at': Timestamp.now(),
    });

    final matchPostId = await _generateMatchPostId();
    await db.collection('match_posts').doc(matchPostId).set({
      'host_id': currentUser.uid,
      'booking_id': bookingId,
      'title': 'Đánh riêng',
      'description': 'Lịch đặt sân riêng',
      'slots_needed': 0,
      'status': 'full',
      'skill_level': 'Tất cả',
      'created_at': Timestamp.now(),
    });

    final transferContent = buildTransferContent(
      fullName: _getUserFullName(),
      paymentType: 'full_payment',
      subCourtName: widget.subCourt.subCourtName,
      startTime: _formatTime(widget.startTime),
      formattedDate: DateFormat('dd/MM/yyyy').format(widget.bookingDate),
    );
    await txRepo.createTransaction(
      userId: currentUser.uid,
      bookingId: bookingId,
      amount: totalPrice,
      type: 'payment',
      paymentType: 'full_payment',
      transferContent: transferContent,
    );

    if (mounted) {
      ref.invalidate(communityPostsProvider);
      ref.invalidate(myPostsProvider);
    }
  }

  void _findTeammates() {
    showDialog(
      context: context,
      builder: (context) => FindTeammatesDialog(
        onConfirm: (slots, skill) {
          _navigateToDepositPayment(slots, skill);
        },
      ),
    );
  }

  void _navigateToDepositPayment(int slots, String skill) {
    final fullName = _getUserFullName();
    final totalPrice = _calculatePrice();
    final depositAmount = totalPrice * 0.3;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VietQRPaymentScreen(
          paymentType: 'deposit',
          totalAmount: totalPrice,
          payAmount: depositAmount,
          courtName: widget.courtName,
          subCourtName: widget.subCourt.subCourtName,
          formattedDate: DateFormat('dd/MM/yyyy').format(widget.bookingDate),
          startTime: _formatTime(widget.startTime),
          endTime: _formatTime(widget.endTime),
          fullName: fullName,
          onPaymentConfirmed: () => _saveMatchPost(slots, skill),
        ),
      ),
    );
  }

  Future<void> _saveMatchPost(int slots, String skill) async {
    final currentUser = FirebaseAuth.instance.currentUser!;
    final db = FirebaseFirestore.instance;
    final txRepo = ref.read(transactionRepositoryProvider);
    final totalPrice = _calculatePrice();
    final depositAmount = totalPrice * 0.3;

    final bookingId = await _generateBookingId();
    await db.collection('bookings').doc(bookingId).set({
      'player_id': currentUser.uid,
      'sub_court_id': widget.subCourt.subCourtId,
      'booking_date': Timestamp.fromDate(widget.bookingDate),
      'start_time': _formatTime(widget.startTime),
      'end_time': _formatTime(widget.endTime),
      'status': 'pending_confirmation',
      'total_price': totalPrice.toInt(),
      'deposit_paid': true,
      'deposit_amount': depositAmount.toInt(),
      'payment_method': 'Chuyển khoản ngân hàng',
      'check_in_status': false,
      'created_at': Timestamp.now(),
    });

    final matchPostId = await _generateMatchPostId();
    await db.collection('match_posts').doc(matchPostId).set({
      'host_id': currentUser.uid,
      'booking_id': bookingId,
      'title': 'Tìm $slots người chơi',
      'description': 'Trình độ: $skill',
      'slots_needed': slots,
      'status': 'pending_payment',
      'skill_level': skill,
      'created_at': Timestamp.now(),
    });

    final transferContent = buildTransferContent(
      fullName: _getUserFullName(),
      paymentType: 'deposit',
      subCourtName: widget.subCourt.subCourtName,
      startTime: _formatTime(widget.startTime),
      formattedDate: DateFormat('dd/MM/yyyy').format(widget.bookingDate),
    );
    await txRepo.createTransaction(
      userId: currentUser.uid,
      bookingId: bookingId,
      amount: depositAmount,
      type: 'deposit',
      paymentType: 'deposit',
      transferContent: transferContent,
    );

    if (mounted) {
      ref.invalidate(communityPostsProvider);
      ref.invalidate(myPostsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPrice = _calculatePrice();
    final depositPrice = totalPrice * 0.3;
    final formatter = NumberFormat('#,###', 'vi_VN');
    final payNow = _selectedMode == 0 ? depositPrice : totalPrice;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Xác nhận & thanh toán'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bước 2/3 · Kiểm tra trước khi đặt',
              style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),

            // Summary Card
            CauNoiCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CauNoiPill(
                    label: 'Chờ thanh toán',
                    backgroundColor: AppColors.warningSoft,
                    textColor: AppColors.warning,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.courtName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subCourt.subCourtName,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  _infoRow(
                    'Ngày chơi',
                    DateFormat('dd/MM/yyyy').format(widget.bookingDate),
                  ),
                  const SizedBox(height: 8),
                  _infoRow(
                    'Khung giờ · Sân',
                    '${_formatTime(widget.startTime)}–${_formatTime(widget.endTime)} · ${widget.subCourt.subCourtName}',
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tổng tiền sân',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${formatter.format(totalPrice.toInt())} đ',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            const BookingUserInfoBox(),
            const SizedBox(height: 20),

            const Text(
              'Hình thức đặt sân & thanh toán',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            _modeCard(
              index: 0,
              title: 'Tìm đồng đội · Đặt cọc 30% (${formatter.format(depositPrice.toInt())} đ)',
              subtitle: 'Đăng bài lên Cộng đồng để ghép người và chia tiền sân.',
            ),
            const SizedBox(height: 10),
            _modeCard(
              index: 1,
              title: 'Đánh riêng · Thanh toán đủ (${formatter.format(totalPrice.toInt())} đ)',
              subtitle: 'Bao trọn sân cho nhóm riêng, thanh toán 100% qua VietQR.',
            ),
            const SizedBox(height: 20),

            CauNoiCard(
              child: Column(
                children: [
                  _infoRow('Tiền sân', '${formatter.format(totalPrice.toInt())} đ'),
                  const SizedBox(height: 8),
                  _infoRow('Phí dịch vụ', '0 đ'),
                  if (_selectedMode == 0) ...[
                    const SizedBox(height: 8),
                    _infoRow(
                      'Thanh toán sau tại sân',
                      '${formatter.format((totalPrice - depositPrice).toInt())} đ',
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Cần thanh toán hôm nay',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${formatter.format(payNow.toInt())} đ',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Đổi lịch linh hoạt, chơi có trách nhiệm',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sau khi chuyển khoản VietQR, quản trị viên sẽ xác nhận lịch sân của bạn nhanh chóng.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      if (_selectedMode == 0) {
                        _findTeammates();
                      } else {
                        _bookAlone();
                      }
                    },
              child: Text(
                _selectedMode == 0
                    ? 'Tiếp tục đặt cọc · ${formatter.format(depositPrice.toInt())} đ'
                    : 'Thanh toán ngay · ${formatter.format(totalPrice.toInt())} đ',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeCard({
    required int index,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedMode == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedMode = index),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
