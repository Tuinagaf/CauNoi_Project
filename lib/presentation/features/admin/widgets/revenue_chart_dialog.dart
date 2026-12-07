import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class RevenueChartDialog extends StatefulWidget {
  final List<dynamic> transactions;

  const RevenueChartDialog({
    super.key,
    required this.transactions,
  });

  @override
  State<RevenueChartDialog> createState() => _RevenueChartDialogState();
}

class _RevenueChartDialogState extends State<RevenueChartDialog> {
  String _selectedPeriod = 'days_7'; // 'days_7', 'days_30', hoặc 'month_YYYY_MM'
  int? _hoveredIndex; // Index của cột đang được chọn để hiện tooltip
  final currencyFormatter = NumberFormat('#,###', 'vi_VN');

  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Lấy danh sách các lựa chọn thời gian
    final periodOptions = _getPeriodOptions();

    // Đảm bảo option hiện tại có trong danh sách (phòng trường hợp lỗi đồng bộ)
    if (!periodOptions.any((opt) => opt['value'] == _selectedPeriod)) {
      _selectedPeriod = periodOptions.first['value']!;
    }

    // 2. Tính toán dữ liệu theo chu kỳ đã chọn
    final dailyData = _calculateRevenueData();
    final totalRevenue = dailyData.fold<double>(0, (sum, item) => sum + item.revenue);
    final maxRevenue = dailyData.fold<double>(0, (max, item) => item.revenue > max ? item.revenue : max);
    final avgRevenue = dailyData.isEmpty ? 0.0 : totalRevenue / dailyData.length;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 24),
      backgroundColor: Colors.white,
      child: Container(
        padding: const EdgeInsets.all(20),
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Báo cáo doanh thu',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4A6136),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Xem chi tiết doanh thu theo mốc thời gian',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 15),

            // Dropdown chọn khoảng thời gian
            const Text(
              'Chọn thời gian báo cáo:',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPeriod,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF4A6136)),
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPeriod = val;
                        _hoveredIndex = null; // Reset tooltip khi đổi thời gian
                      });
                    }
                  },
                  items: periodOptions.map((opt) {
                    return DropdownMenuItem<String>(
                      value: opt['value'],
                      child: Text(
                        opt['label']!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A6136),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Các thẻ tổng quan chỉ số
            Row(
              children: [
                Expanded(
                  child: _buildStatTile(
                    'Tổng doanh thu',
                    '${currencyFormatter.format(totalRevenue)}đ',
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatTile(
                    'Trung bình/ngày',
                    '${currencyFormatter.format(avgRevenue.round())}đ',
                    const Color(0xFF4A6136),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),

            // Biểu đồ cột
            Container(
              height: 220,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: dailyData.isEmpty
                  ? const Center(child: Text('Không có dữ liệu giao dịch.'))
                  : _buildBarChart(dailyData, maxRevenue),
            ),
            const SizedBox(height: 10),

            // Hướng dẫn nhỏ
            const Center(
              child: Text(
                '* Chạm vào từng cột để xem chi tiết doanh thu ngày',
                style: TextStyle(fontSize: 11, color: Colors.black38, fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<DailyRevenueItem> data, double maxRevenue) {
    final double maxChartVal = maxRevenue == 0 ? 100000 : maxRevenue * 1.15;
    final isScrollable = _selectedPeriod != 'days_7';

    Widget chartRow = Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(data.length, (index) {
        final item = data[index];
        final double barHeight = maxRevenue == 0 
            ? 0 
            : (item.revenue / maxChartVal) * 150; // Max height là 150px
        
        final isHovered = _hoveredIndex == index;

        return Container(
          width: isScrollable ? 18.0 : null, // Chiều rộng mỗi cột khi cho phép cuộn
          margin: isScrollable ? const EdgeInsets.symmetric(horizontal: 1.5) : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                _hoveredIndex = isHovered ? null : index;
              });
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Tooltip hiện số tiền khi được tap
                SizedBox(
                  height: 25,
                  child: isHovered
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C3E20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${currencyFormatter.format(item.revenue)}đ',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 4),
                // Cột đồ thị
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: barHeight.clamp(4.0, 150.0),
                  width: isScrollable ? 10.0 : 22.0,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isHovered
                          ? [Colors.orange, Colors.orangeAccent]
                          : [const Color(0xFF4A6136), const Color(0xFF7AA35B)],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                    boxShadow: isHovered
                        ? [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.4),
                              blurRadius: 4,
                              offset: const Offset(0, -2),
                            )
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                // Nhãn ngày bên dưới
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: isScrollable ? 7.5 : 9.5,
                      fontWeight: isHovered ? FontWeight.bold : FontWeight.normal,
                      color: isHovered ? Colors.orange[800] : Colors.black54,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );

    if (isScrollable) {
      // Chiều rộng cuộn tương ứng số ngày
      final double scrollWidth = data.length * 21.0;

      return Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          child: Container(
            width: scrollWidth.clamp(320.0, 700.0),
            padding: const EdgeInsets.only(bottom: 12),
            child: chartRow,
          ),
        ),
      );
    }

    return chartRow;
  }

  // Lấy danh sách các options động cho Dropdown
  List<Map<String, String>> _getPeriodOptions() {
    final List<Map<String, String>> options = [
      {'value': 'days_7', 'label': '7 ngày gần nhất'},
      {'value': 'days_30', 'label': '30 ngày gần nhất'},
    ];

    final now = DateTime.now();
    // Mặc định lùi 12 tháng nếu không có giao dịch nào
    DateTime earliestTx = DateTime(now.year, now.month).subtract(const Duration(days: 365));

    // Tìm giao dịch cũ nhất để làm mốc bắt đầu
    if (widget.transactions.isNotEmpty) {
      DateTime tempEarliest = now;
      for (var tx in widget.transactions) {
        final raw = tx['created_at'];
        DateTime? date;
        if (raw is Timestamp) {
          date = raw.toDate();
        } else if (raw is String) {
          date = DateTime.tryParse(raw);
        }
        if (date != null && date.isBefore(tempEarliest)) {
          tempEarliest = date;
        }
      }
      earliestTx = DateTime(tempEarliest.year, tempEarliest.month);
    }

    // Đảm bảo không vượt quá năm hiện tại
    DateTime currentMonth = DateTime(now.year, now.month);
    while (currentMonth.isAfter(earliestTx) || currentMonth.isAtSameMomentAs(earliestTx)) {
      final value = 'month_${currentMonth.year}_${currentMonth.month}';
      final label = 'Tháng ${currentMonth.month.toString().padLeft(2, '0')}/${currentMonth.year}';
      options.add({'value': value, 'label': label});

      // Lùi về 1 tháng
      currentMonth = DateTime(currentMonth.year, currentMonth.month - 1);
    }

    return options;
  }

  // Tính toán doanh thu tương ứng với Period đã chọn
  List<DailyRevenueItem> _calculateRevenueData() {
    if (_selectedPeriod == 'days_7') {
      return _calculateRecentDays(7);
    } else if (_selectedPeriod == 'days_30') {
      return _calculateRecentDays(30);
    } else if (_selectedPeriod.startsWith('month_')) {
      final parts = _selectedPeriod.split('_');
      final year = int.parse(parts[1]);
      final month = int.parse(parts[2]);
      return _calculateMonth(year, month);
    }
    return [];
  }

  // Logic tính toán cho X ngày gần đây (7 hoặc 30 ngày)
  List<DailyRevenueItem> _calculateRecentDays(int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final List<DailyRevenueItem> items = List.generate(days, (i) {
      final date = today.subtract(Duration(days: days - 1 - i));
      // Hiển thị đầy đủ ngày/tháng để cực kì trực quan (vd: "04/06")
      final label = DateFormat('dd/MM').format(date);
      return DailyRevenueItem(
        date: date,
        label: label,
        revenue: 0.0,
      );
    });

    for (var tx in widget.transactions) {
      final rawCreatedAt = tx['created_at'];
      DateTime txDate;

      if (rawCreatedAt is Timestamp) {
        txDate = rawCreatedAt.toDate();
      } else if (rawCreatedAt is String) {
        txDate = DateTime.tryParse(rawCreatedAt) ?? now;
      } else {
        continue;
      }

      final txDay = DateTime(txDate.year, txDate.month, txDate.day);
      final amount = (tx['amount'] ?? 0).toDouble();

      for (var item in items) {
        if (item.date.isAtSameMomentAs(txDay)) {
          item.revenue += amount;
          break;
        }
      }
    }

    return items;
  }

  // Logic tính toán theo tháng cụ thể (ví dụ: Tháng 06/2026)
  List<DailyRevenueItem> _calculateMonth(int year, int month) {
    // Lấy số ngày tối đa trong tháng đó
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final List<DailyRevenueItem> items = List.generate(daysInMonth, (i) {
      final date = DateTime(year, month, i + 1);
      // Hiển thị trực quan: "Ngày 01", "Ngày 02",... hoặc "01", "02"
      final label = (i + 1).toString().padLeft(2, '0');
      return DailyRevenueItem(
        date: date,
        label: label,
        revenue: 0.0,
      );
    });

    for (var tx in widget.transactions) {
      final rawCreatedAt = tx['created_at'];
      DateTime txDate;

      if (rawCreatedAt is Timestamp) {
        txDate = rawCreatedAt.toDate();
      } else if (rawCreatedAt is String) {
        txDate = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
      } else {
        continue;
      }

      if (txDate.year == year && txDate.month == month) {
        final txDay = txDate.day;
        items[txDay - 1].revenue += (tx['amount'] ?? 0).toDouble();
      }
    }

    return items;
  }
}

class DailyRevenueItem {
  final DateTime date;
  final String label;
  double revenue;

  DailyRevenueItem({
    required this.date,
    required this.label,
    required this.revenue,
  });
}
