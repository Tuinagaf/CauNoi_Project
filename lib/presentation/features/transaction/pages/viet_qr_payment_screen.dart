import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../../activity/pages/activity_screen.dart';
import '../widgets/payment_info_card.dart';
import '../widgets/qr_code_display.dart';
import '../widgets/transfer_content_box.dart';

const _kBankId = 'MB';
const _kAccountNo = '0566699305';
const _kAccountName = 'Nguyen Thanh Thien Ngan';

String removeVietnameseDiacritics(String text) {
  const src =
      'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ'
      'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ';
  const dst =
      'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd'
      'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD';
  String result = text;
  for (int i = 0; i < src.length; i++) {
    result = result.replaceAll(src[i], dst[i]);
  }
  return result.toUpperCase();
}

String buildTransferContent({
  required String fullName,
  required String paymentType,
  required String subCourtName,
  required String startTime,
  required String formattedDate,
}) {
  final name = removeVietnameseDiacritics(fullName);
  final action = paymentType == 'deposit' ? 'COC' : 'TT';
  final court = removeVietnameseDiacritics(subCourtName)
      .replaceAll('SAN ', '')
      .trim();
  final dateParts = formattedDate.split('/');
  final shortDate = dateParts.length == 3
      ? '${dateParts[0]}${dateParts[1]}${dateParts[2].substring(2)}'
      : formattedDate.replaceAll('/', '');
  return '$name $action DAT SAN $court LUC ${startTime.replaceAll(':', 'h')} $shortDate';
}

/// Màn hình Thanh toán VietQR & Màn hình 08 · Đặt sân thành công (Cầu Nối - Bước 3/3)
class VietQRPaymentScreen extends ConsumerStatefulWidget {
  final String paymentType;
  final double totalAmount;
  final double payAmount;
  final String courtName;
  final String subCourtName;
  final String formattedDate;
  final String startTime;
  final String endTime;
  final String fullName;
  final Future<void> Function() onPaymentConfirmed;
  final int popCount;

  const VietQRPaymentScreen({
    super.key,
    required this.paymentType,
    required this.totalAmount,
    required this.payAmount,
    required this.courtName,
    required this.subCourtName,
    required this.formattedDate,
    required this.startTime,
    required this.endTime,
    required this.fullName,
    required this.onPaymentConfirmed,
    this.popCount = 2,
  });

  @override
  ConsumerState<VietQRPaymentScreen> createState() =>
      _VietQRPaymentScreenState();
}

class _VietQRPaymentScreenState extends ConsumerState<VietQRPaymentScreen> {
  bool _isLoading = false;
  bool _isConfirmed = false;

  late final String _transferContent;

  @override
  void initState() {
    super.initState();
    _transferContent = buildTransferContent(
      fullName: widget.fullName,
      paymentType: widget.paymentType,
      subCourtName: widget.subCourtName,
      startTime: widget.startTime,
      formattedDate: widget.formattedDate,
    );
  }

  Future<void> _handleConfirm() async {
    setState(() => _isLoading = true);
    try {
      await widget.onPaymentConfirmed();
      if (mounted) setState(() => _isConfirmed = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isConfirmed
              ? 'Đặt sân thành công'
              : (widget.paymentType == 'deposit'
                  ? 'Đặt cọc 30% · VietQR'
                  : 'Thanh toán toàn bộ · VietQR'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isConfirmed ? _buildSuccessState() : _buildPaymentContent(),
    );
  }

  /// Màn hình 08 · Đặt sân thành công / Chờ xác nhận thanh toán
  Widget _buildSuccessState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: AppColors.accentLime,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 46,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 18),
          const CauNoiPill(
            label: 'ĐÃ GHI NHẬN YÊU CẦU',
            backgroundColor: AppColors.primarySoft,
            textColor: AppColors.primary,
          ),
          const SizedBox(height: 12),
          const Text(
            'Đã giữ lịch sân cho bạn!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Admin sẽ đối chiếu chuyển khoản và xác nhận lịch sân trong giây lát.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),

          CauNoiCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thông tin vé đặt sân',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),
                _successInfoRow(
                    'Sân', '${widget.courtName} · ${widget.subCourtName}'),
                _successInfoRow('Ngày chơi', widget.formattedDate),
                _successInfoRow(
                    'Khung giờ', '${widget.startTime} – ${widget.endTime}'),
                _successInfoRow('Nội dung CK', _transferContent),
              ],
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const ActivityScreen()),
                (route) => false,
              );
            },
            child: const Text('Xem lịch đặt của tôi'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              for (int i = 0; i < widget.popCount; i++) {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              }
            },
            child: const Text('Về trang chủ'),
          ),
        ],
      ),
    );
  }

  Widget _successInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Bước 3/3 · Quét mã VietQR để hoàn tất',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          PaymentInfoCard(
            paymentType: widget.paymentType,
            courtName: widget.courtName,
            subCourtName: widget.subCourtName,
            formattedDate: widget.formattedDate,
            startTime: widget.startTime,
            endTime: widget.endTime,
            totalAmount: widget.totalAmount,
            payAmount: widget.payAmount,
          ),
          const SizedBox(height: 14),
          TransferContentBox(content: _transferContent),
          const SizedBox(height: 14),
          QrCodeDisplay(
            bankId: _kBankId,
            accountNo: _kAccountNo,
            accountName: _kAccountName,
            amount: widget.payAmount.toInt(),
            transferContent: _transferContent,
          ),
          const SizedBox(height: 14),
          CauNoiCard(
            color: AppColors.warningSoft,
            borderColor: AppColors.warning.withValues(alpha: 0.25),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hướng dẫn chuyển khoản nhanh',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warning,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '1. Mở app ngân hàng → Quét mã VietQR ở trên\n'
                  '2. Kiểm tra đúng số tiền & nội dung chuyển khoản\n'
                  '3. Bấm "Tôi đã chuyển khoản" bên dưới để giữ sân',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _handleConfirm,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Tôi đã chuyển khoản ✓'),
          ),
        ],
      ),
    );
  }
}
