import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/admin_provider.dart';
import '../widgets/summary_card.dart';
import '../widgets/revenue_chart_dialog.dart';

final adminReportRangeProvider = StateProvider<String>((ref) => 'today');
final adminExportLoadingProvider = StateProvider<bool>((ref) => false);

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(adminReportRangeProvider);
    final reportAsync = ref.watch(adminReportProvider(range));
    final isExporting = ref.watch(adminExportLoadingProvider);

    final now = DateTime.now();
    final dateFormatter = DateFormat('EEEE, dd/MM/yyyy', 'vi_VN');
    final currencyFormatter = NumberFormat('#,###', 'vi_VN');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Báo cáo & Thống kê',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A6136),
                    ),
                  ),
                  Text(
                    dateFormatter.format(now),
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
              // Export Button
              ElevatedButton.icon(
                onPressed: isExporting
                    ? null
                    : () async {
                        ref.read(adminExportLoadingProvider.notifier).state = true;
                        try {
                          final path = await exportAdminReportToWord(range);
                          if (context.mounted) {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: const Row(
                                  children: [
                                    Icon(Icons.check_circle, color: Color(0xFF4A6136)),
                                    SizedBox(width: 10),
                                    Text('Xuất File Thành Công'),
                                  ],
                                ),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Báo cáo thống kê Word (.docx) đã được xuất thành công!'),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Đường dẫn lưu file:',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    SelectableText(
                                      path,
                                      style: const TextStyle(color: Colors.black87, fontSize: 13, fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Đóng', style: TextStyle(color: Color(0xFF4A6136), fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Lỗi xuất file Word: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        } finally {
                          ref.read(adminExportLoadingProvider.notifier).state = false;
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A6136),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: isExporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.description, size: 20),
                label: Text(isExporting ? 'Đang xuất...' : 'Xuất File Word'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Period Filter Selector Buttons
          Row(
            children: [
              _buildFilterButton(ref, 'today', 'Hôm nay', range),
              const SizedBox(width: 10),
              _buildFilterButton(ref, '7days', '7 ngày qua', range),
              const SizedBox(width: 10),
              _buildFilterButton(ref, '30days', '30 ngày qua', range),
            ],
          ),
          const SizedBox(height: 25),

          reportAsync.when(
            data: (report) {
              final summary = report['summary'] ?? {};
              final revenueByDate = report['revenue_by_date'] as List<dynamic>? ?? [];
              final bookings = report['bookings'] as List<dynamic>? ?? [];
              final transactions = report['transactions'] as List<dynamic>? ?? [];
              final isMock = report['is_mock'] == true;

              // Extract values
              final totalRevenue = (summary['total_revenue'] ?? 0).toDouble();
              final bookingCount = summary['booking_count'] ?? 0;
              final userCount = summary['user_count'] ?? 0;
              final newUserCount = summary['new_user_count'] ?? 0;
              final courtCount = summary['court_count'] ?? 0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Warning if running on mock fallback
                  if (isMock)
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.amber[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.amber[800]),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Đang sử dụng Dữ liệu Giả lập (Mock) vì backend chưa được kết nối Firebase/Firestore. Để kết nối dữ liệu thực, vui lòng làm theo hướng dẫn cấu hình ở file implementation_plan.md.',
                              style: TextStyle(color: Colors.black87, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Grid stats cards
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 1.25,
                    children: [
                      SummaryCard(
                        title: 'Doanh thu',
                        value: '${currencyFormatter.format(totalRevenue)}đ',
                        icon: Icons.account_balance_wallet,
                        color: const Color(0xFF4A6136),
                        isHighlighted: true,
                      ),
                      SummaryCard(
                        title: 'Số lượt đặt sân',
                        value: '$bookingCount lượt',
                        icon: Icons.calendar_today,
                        color: const Color(0xFF4A6136),
                      ),
                      SummaryCard(
                        title: 'Người dùng (Mới: +$newUserCount)',
                        value: '$userCount',
                        icon: Icons.people,
                        color: const Color(0xFF4A6136),
                      ),
                      SummaryCard(
                        title: 'Sân cầu lông',
                        value: '$courtCount sân',
                        icon: Icons.sports_tennis,
                        color: const Color(0xFF4A6136),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  // Chart Card
                  _buildChartCard(revenueByDate, currencyFormatter),
                  const SizedBox(height: 16),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 300,
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF4A6136)),
              ),
            ),
            error: (e, _) => Container(
              constraints: const BoxConstraints(minHeight: 200),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 40),
                  const SizedBox(height: 10),
                  Text(
                    'Lỗi tải báo cáo: $e',
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(adminReportProvider(range)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4A6136)),
                    child: const Text('Thử lại', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(WidgetRef ref, String value, String label, String activeRange) {
    final isActive = value == activeRange;
    return ChoiceChip(
      label: Text(label),
      selected: isActive,
      onSelected: (selected) {
        if (selected) {
          ref.read(adminReportRangeProvider.notifier).state = value;
        }
      },
      selectedColor: const Color(0xFF4A6136),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isActive ? Colors.white : const Color(0xFF4A6136),
        fontWeight: FontWeight.bold,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF4A6136)),
      ),
    );
  }

  Widget _buildChartCard(List<dynamic> revenueByDate, NumberFormat currencyFormatter) {
    // Calculate max revenue
    final double maxRevenue = revenueByDate.fold<double>(0, (max, item) {
      final amt = (item['amount'] ?? 0).toDouble();
      return amt > max ? amt : max;
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Biểu đồ doanh thu hàng ngày',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A6136),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Đơn vị: đ (nghìn đồng)',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
              if (maxRevenue > 0)
                Text(
                  'Max: ${currencyFormatter.format(maxRevenue)}đ',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange),
                ),
            ],
          ),
          const SizedBox(height: 25),
          revenueByDate.isEmpty
              ? const SizedBox(
                  height: 150,
                  child: Center(child: Text('Không có dữ liệu biểu đồ')),
                )
              : SizedBox(
                  height: 180,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true, // Scroll to end of time series
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(revenueByDate.length, (index) {
                          final item = revenueByDate[index];
                          final dateStr = item['date'] as String;
                          final amount = (item['amount'] ?? 0).toDouble();

                          // Format date label (e.g., "2026-08-11" -> "11/08")
                          String label = dateStr;
                          try {
                            final parsed = DateTime.parse(dateStr);
                            label = DateFormat('dd/MM').format(parsed);
                          } catch (_) {}

                          final double maxChartVal = maxRevenue == 0 ? 100000 : maxRevenue * 1.15;
                          final double barHeight = maxRevenue == 0 ? 0 : (amount / maxChartVal) * 120; // max 120px

                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  amount > 0 ? '${(amount / 1000).toStringAsFixed(0)}k' : '',
                                  style: const TextStyle(fontSize: 9, color: Colors.black54, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: revenueByDate.length > 7 ? 12 : 24,
                                  height: barHeight == 0 ? 3 : barHeight,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF7AA35B), Color(0xFF4A6136)],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  label,
                                  style: const TextStyle(fontSize: 9, color: Colors.black54),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
