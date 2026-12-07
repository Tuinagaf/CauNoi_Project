import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_booking_card.dart';

class AdminBookingManagementScreen extends ConsumerStatefulWidget {
  const AdminBookingManagementScreen({super.key});

  @override
  ConsumerState<AdminBookingManagementScreen> createState() =>
      _AdminBookingManagementScreenState();
}

class _AdminBookingManagementScreenState
    extends ConsumerState<AdminBookingManagementScreen> {
  int _selectedTab = 0; // 0: Sắp tới, 1: Yêu cầu hủy
  DateTime _selectedDate = DateTime.now();
  bool _is7DaysFilter = false;
  String? _selectedSubCourtId;

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(adminBookingsProvider);
    final subCourtsAsync = ref.watch(subCourtsListProvider);
    final now = DateTime.now();
    final next7Days = List.generate(
      8,
      (i) => DateTime(now.year, now.month, now.day).add(Duration(days: i)),
    );
    final dateFormatter = DateFormat('dd/MM/yyyy');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date & 7-day filter row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<DateTime>(
                          value: DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                            _selectedDate.day,
                          ),
                          isExpanded: true,
                          items: next7Days
                              .map((date) => DropdownMenuItem(
                                    value: date,
                                    child: Text(
                                      date.day == now.day
                                          ? 'Hôm nay (${dateFormatter.format(date)})'
                                          : dateFormatter.format(date),
                                      style: const TextStyle(fontSize: 13.5),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedDate = val);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _is7DaysFilter = !_is7DaysFilter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: _is7DaysFilter
                            ? AppColors.primary
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '7 ngày tới',
                        style: TextStyle(
                          color: _is7DaysFilter
                              ? AppColors.accentLime
                              : AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Sub-court dropdown
              subCourtsAsync.when(
                data: (subCourts) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedSubCourtId,
                      hint: const Text('Tất cả sân'),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Tất cả sân'),
                        ),
                        ...subCourts.map((sc) => DropdownMenuItem(
                              value: sc['id'],
                              child: Text(
                                sc['sub_court_name'] ?? 'Sân ${sc['id']}',
                              ),
                            )),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedSubCourtId = val),
                    ),
                  ),
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Lỗi tải sân'),
              ),
              const SizedBox(height: 14),

              // Segmented Tabs
              CauNoiSegmentedTabs(
                tabs: const ['Lịch sắp tới', 'Yêu cầu hủy'],
                selectedIndex: _selectedTab,
                onChanged: (i) => setState(() => _selectedTab = i),
              ),
            ],
          ),
        ),

        Expanded(
          child: _buildBookingList(
            bookingsAsync,
            _selectedTab == 0 ? 'upcoming' : 'cancellation_pending',
          ),
        ),
      ],
    );
  }

  Widget _buildBookingList(
    AsyncValue<List<Map<String, dynamic>>> bookingsAsync,
    String type,
  ) {
    return bookingsAsync.when(
      data: (bookings) {
        final filtered = _filterBookings(bookings, type);
        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: CauNoiCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      size: 42,
                      color: AppColors.textSecondary.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      type == 'upcoming'
                          ? 'Không có lịch đặt sắp tới'
                          : 'Không có yêu cầu hủy nào',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: filtered.length,
          itemBuilder: (context, index) =>
              AdminBookingCard(bookingData: filtered[index]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Lỗi: $e')),
    );
  }

  List<Map<String, dynamic>> _filterBookings(
    List<Map<String, dynamic>> bookings,
    String type,
  ) {
    final now = DateTime.now();
    return bookings.where((b) {
      DateTime bDate;
      if (b['booking_date'] is Timestamp) {
        bDate = (b['booking_date'] as Timestamp).toDate();
      } else if (b['booking_date'] is String) {
        bDate =
            DateTime.tryParse(b['booking_date'] as String) ?? DateTime.now();
      } else {
        bDate = (b['booking_date'] as DateTime?) ?? DateTime.now();
      }

      final isSameDay = bDate.year == _selectedDate.year &&
          bDate.month == _selectedDate.month &&
          bDate.day == _selectedDate.day;

      bool isFuture = true;
      if (isSameDay &&
          bDate.year == now.year &&
          bDate.month == now.month &&
          bDate.day == now.day) {
        final startTimeStr = b['start_time']?.toString() ?? '00:00';
        final startParts = startTimeStr.split(':');
        if (startParts.length == 2) {
          final startHour = int.tryParse(startParts[0]) ?? 0;
          final startMin = int.tryParse(startParts[1]) ?? 0;
          final startDateTime =
              DateTime(now.year, now.month, now.day, startHour, startMin);
          if (now.isAfter(startDateTime)) {
            isFuture = false;
          }
        }
      }

      bool dateMatch = isSameDay && isFuture;
      if (_is7DaysFilter) {
        final sevenDaysLater = now.add(const Duration(days: 7));
        dateMatch = bDate.isAfter(now.subtract(const Duration(seconds: 1))) &&
            bDate.isBefore(sevenDaysLater.add(const Duration(days: 1)));
      }

      bool courtMatch = true;
      if (_selectedSubCourtId != null) {
        courtMatch = b['sub_court_id'] == _selectedSubCourtId;
      }

      if (type == 'cancellation_pending') {
        return b['status'] == 'cancellation_pending' && courtMatch;
      } else {
        final isUpcoming = b['status'] == 'confirmed' ||
            b['status'] == 'ongoing' ||
            b['status'] == 'completed';
        return isUpcoming && dateMatch && courtMatch;
      }
    }).toList();
  }
}
