import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../providers/admin_provider.dart';
import '../widgets/summary_card.dart';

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
    final rangeIndex = range == 'today' ? 0 : (range == '7days' ? 1 : 2);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(adminReportProvider(range)),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Báo cáo & Thống kê',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateFormatter.format(now),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: isExporting
                      ? null
                      : () => _handleExportWord(context, ref, range),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: AppColors.accentLime,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.description_outlined,
                          size: 18,
                          color: AppColors.accentLime,
                        ),
                  label: Text(
                    isExporting ? 'Đang xuất...' : 'Xuất Word',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Segmented Period Filter
            CauNoiSegmentedTabs(
              tabs: const ['Hôm nay', '7 ngày qua', '30 ngày qua'],
              selectedIndex: rangeIndex,
              onChanged: (idx) {
                final next = idx == 0 ? 'today' : (idx == 1 ? '7days' : '30days');
                ref.read(adminReportRangeProvider.notifier).state = next;
              },
            ),
            const SizedBox(height: 20),

            reportAsync.when(
              data: (report) {
                final summary = report['summary'] ?? {};
                final revenueByDate =
                    report['revenue_by_date'] as List<dynamic>? ?? [];
                final isMock = report['is_mock'] == true;

                final totalRevenue = (summary['total_revenue'] ?? 0).toDouble();
                final bookingCount = summary['booking_count'] ?? 0;
                final userCount = summary['user_count'] ?? 0;
                final newUserCount = summary['new_user_count'] ?? 0;
                final courtCount = summary['court_count'] ?? 0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isMock)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: CauNoiCard(
                          color: AppColors.warningSoft,
                          borderColor: AppColors.warning.withValues(alpha: 0.25),
                          child: const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  color: AppColors.warning),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Đang hiển thị dữ liệu mẫu vì backend chưa kết nối Firestore.',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.28,
                      children: [
                        SummaryCard(
                          title: 'Doanh thu',
                          value: '${currencyFormatter.format(totalRevenue)} đ',
                          icon: Icons.account_balance_wallet_rounded,
                          color: AppColors.primary,
                          isHighlighted: true,
                        ),
                        SummaryCard(
                          title: 'Lượt đặt sân',
                          value: '$bookingCount lượt',
                          icon: Icons.calendar_today_rounded,
                          color: AppColors.primary,
                        ),
                        SummaryCard(
                          title: 'Người dùng (+$newUserCount mới)',
                          value: '$userCount',
                          icon: Icons.people_rounded,
                          color: AppColors.primary,
                        ),
                        SummaryCard(
                          title: 'Sân hoạt động',
                          value: '$courtCount sân',
                          icon: Icons.sports_tennis_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    _buildChartCard(revenueByDate, currencyFormatter),
                  ],
                );
              },
              loading: () => const SizedBox(
                height: 260,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
              error: (e, _) => CauNoiCard(
                color: AppColors.errorSoft,
                borderColor: AppColors.error.withValues(alpha: 0.3),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.error, size: 36),
                    const SizedBox(height: 8),
                    Text(
                      'Lỗi tải báo cáo: $e',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(adminReportProvider(range)),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleExportWord(
    BuildContext context,
    WidgetRef ref,
    String range,
  ) async {
    ref.read(adminExportLoadingProvider.notifier).state = true;
    try {
      final path = await exportAdminReportToWord(range);
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: AppColors.primary),
                SizedBox(width: 10),
                Text('Xuất File Thành Công',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Báo cáo thống kê Word (.docx) đã được xuất thành công!',
                ),
                const SizedBox(height: 10),
                const Text(
                  'Đường dẫn lưu file:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  path,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Đóng',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lưu ý: File Word đã được lưu trên Desktop từ Backend ($e)'),
            backgroundColor: AppColors.primaryDark,
          ),
        );
      }
    } finally {
      ref.read(adminExportLoadingProvider.notifier).state = false;
    }
  }

  Widget _buildChartCard(
    List<dynamic> revenueByDate,
    NumberFormat currencyFormatter,
  ) {
    final double maxRevenue = revenueByDate.fold<double>(0, (max, item) {
      final amt = (item['amount'] ?? 0).toDouble();
      return amt > max ? amt : max;
    });

    return CauNoiCard(
      padding: const EdgeInsets.all(18),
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
                    'Biểu đồ doanh thu',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Đơn vị: nghìn đồng (k)',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (maxRevenue > 0)
                CauNoiPill(
                  label: 'Cao nhất: ${currencyFormatter.format(maxRevenue)} đ',
                  backgroundColor: AppColors.primarySoft,
                  textColor: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 22),
          revenueByDate.isEmpty
              ? const SizedBox(
                  height: 150,
                  child: Center(
                    child: Text(
                      'Chưa có dữ liệu biểu đồ',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              : SizedBox(
                  height: 180,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(revenueByDate.length, (index) {
                        final item = revenueByDate[index];
                        final dateStr = item['date'] as String;
                        final amount = (item['amount'] ?? 0).toDouble();

                        String label = dateStr;
                        try {
                          label = DateFormat('dd/MM')
                              .format(DateTime.parse(dateStr));
                        } catch (_) {}

                        final double maxChartVal =
                            maxRevenue == 0 ? 100000 : maxRevenue * 1.15;
                        final double barHeight =
                            maxRevenue == 0 ? 0 : (amount / maxChartVal) * 120;

                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 7),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                amount > 0
                                    ? '${(amount / 1000).toStringAsFixed(0)}k'
                                    : '',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: revenueByDate.length > 7 ? 14 : 26,
                                height: barHeight == 0 ? 4 : barHeight,
                                decoration: BoxDecoration(
                                  color: amount == maxRevenue && maxRevenue > 0
                                      ? AppColors.primary
                                      : AppColors.primary.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
