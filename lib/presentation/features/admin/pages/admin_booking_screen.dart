import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/sub_court_model.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../court/providers/court_provider.dart';
import '../../transaction/pages/viet_qr_payment_screen.dart';
import './admin_main_screen.dart';

/// Đặt sân tại quầy (Admin / Quản lý sân) — đồng bộ giao diện Cầu Nối
class AdminBookingScreen extends ConsumerStatefulWidget {
  const AdminBookingScreen({super.key});

  @override
  ConsumerState<AdminBookingScreen> createState() => _AdminBookingScreenState();
}

class _AdminBookingScreenState extends ConsumerState<AdminBookingScreen> {
  late DateTime _selectedDate;
  SubCourtModel? _selectedSubCourt;
  final List<int> _selectedHours = [];
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _paymentMethod = 'Tiền mặt';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<DateTime> _getNext7Days() {
    final now = DateTime.now();
    return List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day).add(Duration(days: i)),
    );
  }

  Future<List<int>> _getAvailableHours(String subCourtId, DateTime date) async {
    final db = FirebaseFirestore.instance;
    const int endHour = 22;

    final bookingsSnapshot = await db
        .collection('bookings')
        .where('sub_court_id', isEqualTo: subCourtId)
        .where('booking_date', isEqualTo: Timestamp.fromDate(date))
        .get();

    final bookedHours = <int>{};
    for (final doc in bookingsSnapshot.docs) {
      final status = doc['status'] as String?;
      if (status == 'cancelled') continue;

      final startStr = doc['start_time'] as String?;
      final endStr = doc['end_time'] as String?;
      if (startStr != null && endStr != null) {
        final s = int.parse(startStr.split(':')[0]);
        final e = int.parse(endStr.split(':')[0]);
        for (int h = s; h < e; h++) {
          bookedHours.add(h);
        }
      }
    }

    final available = <int>[];
    for (int h = 5; h <= endHour; h++) {
      if (!bookedHours.contains(h)) {
        available.add(h);
      }
    }
    return available;
  }

  double _calculatePrice(List<int> hours) {
    if (hours.isEmpty) return 0;
    double total = 0;
    for (final h in hours) {
      final isGolden = (h >= 5 && h < 7) || (h >= 20 && h < 22);
      total += isGolden ? 40000 : 150000;
    }
    return total;
  }

  Future<void> _handleConfirm() async {
    if (_selectedSubCourt == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Vui lòng chọn sân')));
      return;
    }
    if (_selectedHours.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Vui lòng chọn giờ')));
      return;
    }
    if (_nameController.text.isEmpty || _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng nhập thông tin khách')));
      return;
    }

    _selectedHours.sort();
    for (int i = 0; i < _selectedHours.length - 1; i++) {
      if (_selectedHours[i + 1] != _selectedHours[i] + 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng chọn các khung giờ liên tiếp')),
        );
        return;
      }
    }

    final startTime = '${_selectedHours.first.toString().padLeft(2, '0')}:00';
    final endTime = '${(_selectedHours.last + 1).toString().padLeft(2, '0')}:00';
    final totalPrice = _calculatePrice(_selectedHours);

    if (_paymentMethod == 'Tiền mặt') {
      setState(() => _isSaving = true);
      await _saveBooking();
      if (mounted) {
        ref.read(adminMenuIndexProvider.notifier).state = 3;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đặt sân tiền mặt thành công!')),
        );
        setState(() => _isSaving = false);
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VietQRPaymentScreen(
            paymentType: 'full_payment',
            totalAmount: totalPrice,
            payAmount: totalPrice,
            courtName: 'Sân Cầu Lông Phạm Như Xương',
            subCourtName: _selectedSubCourt!.subCourtName,
            formattedDate: DateFormat('dd/MM/yyyy').format(_selectedDate),
            startTime: startTime,
            endTime: endTime,
            fullName: _nameController.text.trim(),
            onPaymentConfirmed: () async {
              await _saveBooking();
              if (mounted) {
                ref.read(adminMenuIndexProvider.notifier).state = 0;
              }
            },
            popCount: 1,
          ),
        ),
      );
    }
  }

  Future<void> _saveBooking() async {
    final db = FirebaseFirestore.instance;

    final snapshot = await db.collection('bookings').get();
    int maxNum = 0;
    for (final doc in snapshot.docs) {
      if (doc.id.startsWith('BK_')) {
        final num = int.tryParse(doc.id.replaceFirst('BK_', '')) ?? 0;
        if (num > maxNum) maxNum = num;
      }
    }
    final bookingId = 'BK_${(maxNum + 1).toString().padLeft(3, '0')}';

    _selectedHours.sort();
    final startTime = '${_selectedHours.first.toString().padLeft(2, '0')}:00';
    final endTime = '${(_selectedHours.last + 1).toString().padLeft(2, '0')}:00';
    final totalPrice = _calculatePrice(_selectedHours);

    await db.collection('bookings').doc(bookingId).set({
      'player_id': 'ADMIN_BOOKING',
      'sub_court_id': _selectedSubCourt!.subCourtId,
      'booking_date': Timestamp.fromDate(_selectedDate),
      'start_time': startTime,
      'end_time': endTime,
      'status': 'confirmed',
      'total_price': totalPrice.toInt(),
      'payment_method': _paymentMethod == 'Tiền mặt'
          ? 'Tiền mặt'
          : 'Chuyển khoản ngân hàng (Admin)',
      'check_in_status': false,
      'created_at': Timestamp.now(),
      'customer_name': _nameController.text.trim(),
      'customer_phone': _phoneController.text.trim(),
    });

    final txSnapshot = await db.collection('transactions').get();
    int maxTx = 0;
    for (final doc in txSnapshot.docs) {
      if (doc.id.startsWith('TX_')) {
        final num = int.tryParse(doc.id.replaceFirst('TX_', '')) ?? 0;
        if (num > maxTx) maxTx = num;
      }
    }
    final txId = 'TX_${(maxTx + 1).toString().padLeft(3, '0')}';

    await db.collection('transactions').doc(txId).set({
      'user_id': 'ADMIN_BOOKING',
      'booking_id': bookingId,
      'amount': totalPrice.toInt(),
      'type': 'payment',
      'payment_type': 'full_payment',
      'status': 'confirmed',
      'payment_method':
          _paymentMethod == 'Tiền mặt' ? 'cash' : 'bank_transfer',
      'transfer_content': 'ADMIN_${_nameController.text.trim()}_$bookingId',
      'created_at': Timestamp.now(),
    });

    final mpSnapshot = await db.collection('match_posts').get();
    int maxMP = 0;
    for (final doc in mpSnapshot.docs) {
      if (doc.id.startsWith('MP_')) {
        final num = int.tryParse(doc.id.replaceFirst('MP_', '')) ?? 0;
        if (num > maxMP) maxMP = num;
      }
    }
    final matchPostId = 'MP_${(maxMP + 1).toString().padLeft(3, '0')}';

    await db.collection('match_posts').doc(matchPostId).set({
      'host_id': 'ADMIN_BOOKING',
      'booking_id': bookingId,
      'title': 'Sân đã đặt (Admin)',
      'description': 'Khách: ${_nameController.text.trim()}',
      'slots_needed': 0,
      'status': 'full',
      'skill_level': 'Tất cả',
      'created_at': Timestamp.now(),
    });

    if (mounted) {
      setState(() {
        _selectedHours.clear();
        _nameController.clear();
        _phoneController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final subCourtsAsync = ref.watch(homeSubCourtsProvider);
    final next7Days = _getNext7Days();
    final totalPrice = _calculatePrice(_selectedHours);
    final formatter = NumberFormat('#,###', 'vi_VN');
    final weekdays = const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Đặt sân nhanh tại quầy',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tạo lịch giữ sân trực tiếp cho khách vãng lai hoặc đặt qua điện thoại.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),

          // 1. Chọn ngày (strip 7 ngày giống player)
          const Text(
            '1. Chọn ngày',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: next7Days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final d = next7Days[idx];
                final isSelected = d.year == _selectedDate.year &&
                    d.month == _selectedDate.month &&
                    d.day == _selectedDate.day;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedDate = d;
                    _selectedHours.clear();
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 54,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekdays[d.weekday - 1],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white70
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${d.day}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? AppColors.accentLime
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // 2. Chọn sân
          const Text(
            '2. Chọn sân',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          subCourtsAsync.when(
            data: (list) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: list.map((sc) {
                final selected = _selectedSubCourt?.subCourtId == sc.subCourtId;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedSubCourt = sc;
                    _selectedHours.clear();
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Text(
                      sc.subCourtName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Lỗi tải sân: $e'),
          ),
          const SizedBox(height: 20),

          // 3. Chọn giờ trống
          if (_selectedSubCourt != null) ...[
            const Text(
              '3. Chọn khung giờ trống',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            CauNoiCard(
              child: FutureBuilder<List<int>>(
                future: _getAvailableHours(
                  _selectedSubCourt!.subCourtId,
                  _selectedDate,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final available = snapshot.data ?? [];
                  if (available.isEmpty) {
                    return const Center(
                      child: Text(
                        'Hết giờ trống cho sân này',
                        style: TextStyle(color: AppColors.error),
                      ),
                    );
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(18, (index) {
                      final hour = index + 5;
                      final isAvailable = available.contains(hour);
                      final isSelected = _selectedHours.contains(hour);

                      return GestureDetector(
                        onTap: isAvailable
                            ? () => setState(() {
                                  if (isSelected) {
                                    _selectedHours.remove(hour);
                                  } else {
                                    _selectedHours.add(hour);
                                  }
                                })
                            : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : (isAvailable
                                    ? AppColors.background
                                    : AppColors.surfaceMuted),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            '${hour.toString().padLeft(2, '0')}:00',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppColors.accentLime
                                  : (isAvailable
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary
                                          .withValues(alpha: 0.45)),
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          // 4. Thông tin khách hàng
          const Text(
            '4. Thông tin khách hàng',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: 'Tên khách hàng',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              hintText: 'Số điện thoại',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 20),

          // 5. Hình thức thanh toán
          const Text(
            '5. Hình thức thanh toán',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _payOption('Tiền mặt', Icons.payments_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _payOption('Chuyển khoản', Icons.qr_code_2_rounded),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // 6. Summary Card (Dark Green Cầu Nối)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tổng thanh toán (${_selectedHours.length} giờ)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${formatter.format(totalPrice.toInt())} đ',
                      style: const TextStyle(
                        color: AppColors.accentLime,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _handleConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentLime,
                      foregroundColor: AppColors.primaryDark,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryDark,
                            ),
                          )
                        : const Text(
                            'Xác nhận đặt sân',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _payOption(String label, IconData icon) {
    final selected = _paymentMethod == label;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = label),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
