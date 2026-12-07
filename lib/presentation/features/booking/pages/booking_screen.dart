import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/sub_court_model.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../pages/booking_detail_screen.dart';
import '../widgets/booked_hours_summary.dart';
import '../widgets/booking_time_picker.dart';

/// Màn hình 06 · Chọn ngày và khung giờ (Cầu Nối - Bước 1/3)
class BookingScreen extends ConsumerStatefulWidget {
  final String courtName;
  final SubCourtModel subCourt;
  final DateTime? initialDate;
  final int? initialStartHour;

  const BookingScreen({
    super.key,
    required this.courtName,
    required this.subCourt,
    this.initialDate,
    this.initialStartHour,
  });

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
    if (widget.initialStartHour != null) {
      _startTime = TimeOfDay(hour: widget.initialStartHour!, minute: 0);
      _endTime = TimeOfDay(
        hour: (widget.initialStartHour! + 2).clamp(0, 22),
        minute: 0,
      );
    }
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  double _estimatePrice() {
    if (_startTime == null || _endTime == null) return 0;
    final startDT = DateTime(2026, 1, 1, _startTime!.hour, _startTime!.minute);
    final endDT = DateTime(2026, 1, 1, _endTime!.hour, _endTime!.minute);
    if (!endDT.isAfter(startDT)) return 0;

    double total = 0;
    var temp = startDT;
    while (temp.isBefore(endDT)) {
      final h = temp.hour;
      final isGolden = (h >= 5 && h < 7) || (h >= 20 && h < 22);
      final perMin = (isGolden ? 40000 : 150000) / 60;
      final rem = endDT.difference(temp).inMinutes;
      final step = rem < 15 ? rem : 15;
      total += step * perMin;
      temp = temp.add(Duration(minutes: step));
    }
    return total;
  }

  void _proceedToDetails() {
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn đầy đủ khung giờ bắt đầu và kết thúc')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingDetailScreen(
          courtName: widget.courtName,
          subCourt: widget.subCourt,
          bookingDate: _selectedDate,
          startTime: _startTime!,
          endTime: _endTime!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dates = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day + i),
    );
    final weekdays = const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final formatter = NumberFormat('#,###', 'vi_VN');
    final estPrice = _estimatePrice();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chọn giờ lên sân'),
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
            Text(
              '${widget.courtName} · ${widget.subCourt.subCourtName} · Bước 1/3',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Month label
            Center(
              child: Text(
                'Tháng ${_selectedDate.month}, ${_selectedDate.year}',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 7-day horizontal date strip (giống mockup 06)
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: dates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final d = dates[index];
                  final isSelected = d.year == _selectedDate.year &&
                      d.month == _selectedDate.month &&
                      d.day == _selectedDate.day;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDate = d;
                        _startTime = null;
                        _endTime = null;
                      });
                    },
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
                              fontSize: 12,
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
            const SizedBox(height: 18),

            Text(
              'Ngày ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chọn khung giờ trống phù hợp. Giờ vàng (05–07h, 20–22h) có ưu đãi 40.000 đ/giờ.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),

            // Booked hours summary from Firestore
            BookedHoursSummary(subCourtId: widget.subCourt.subCourtId),
            const SizedBox(height: 16),

            // Time Picker inside clean CauNoiCard
            CauNoiCard(
              child: BookingTimePicker(
                startTime: _startTime,
                endTime: _endTime,
                selectedDate: _selectedDate,
                onStartTimeSelected: (time) => setState(() => _startTime = time),
                onEndTimeSelected: (time) => setState(() => _endTime = time),
              ),
            ),
            const SizedBox(height: 18),

            // Selection Summary Card (Soft Mint như mockup 06)
            if (_startTime != null && _endTime != null) ...[
              CauNoiCard(
                color: AppColors.primarySoft,
                borderColor: AppColors.primary.withValues(alpha: 0.2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lựa chọn của bạn',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.subCourt.subCourtName} · ${_formatTime(_startTime!)}–${_formatTime(_endTime!)}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ngày chơi · ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Text(
                          'Tạm tính · ',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${formatter.format(estPrice.toInt())} đ',
                          style: const TextStyle(
                            fontSize: 16,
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
            ],

            const Text(
              'Lịch trống có thể thay đổi. Giờ chơi chỉ được xác nhận sau khi hoàn tất thanh toán.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            ElevatedButton(
              onPressed: _proceedToDetails,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    estPrice > 0
                        ? 'Tiếp tục · ${formatter.format(estPrice.toInt())} đ'
                        : 'Tiếp tục',
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
            if (_startTime != null || _endTime != null) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => setState(() {
                    _startTime = null;
                    _endTime = null;
                  }),
                  child: const Text(
                    'Xóa lựa chọn',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
