import 'package:flutter/material.dart';
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../services/booking_service.dart';
import 'admin_common_widgets.dart';

class AdminRevenueDashboardView extends StatefulWidget {
  final UserModel user;

  const AdminRevenueDashboardView({
    super.key,
    required this.user,
  });

  @override
  State<AdminRevenueDashboardView> createState() =>
      AdminRevenueDashboardViewState();
}

class AdminRevenueDashboardViewState extends State<AdminRevenueDashboardView> {
  List<BookingModel> _allBookings = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _showAdminFeeChart = false;

  static const _monthNames = [
    'JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN',
    'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES',
  ];

  @override
  void initState() {
    super.initState();
    loadRevenueData();
  }

  Future<void> loadRevenueData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await BookingService.fetchBookings();
      if (!mounted) return;
      setState(() {
        _allBookings = list;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Gagal memuat data pendapatan. Pastikan server backend aktif.';
        _isLoading = false;
      });
    }
  }

  List<BookingModel> get _paidBookings =>
      _allBookings.where((b) => b.isRevenueCounted).toList();

  double get _totalKotor =>
      _paidBookings.fold<double>(0, (sum, b) => sum + b.totalHarga);

  double get _totalBiayaAdmin =>
      _paidBookings.fold<double>(0, (sum, b) => sum + b.biayaAdmin);

  double get _totalPendapatanBersih =>
      _paidBookings.fold<double>(0, (sum, b) => sum + b.pendapatanBersih);

  List<({String label, double value, int month, int year})>
      _buildSixMonthSeries() {
    final now = DateTime.now();
    final buckets = <({int year, int month, String label, double value})>[];

    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final label = _monthNames[d.month - 1];
      double sum = 0;
      for (final b in _paidBookings) {
        final parsed = DateTime.tryParse(b.tanggalSewa);
        if (parsed != null &&
            parsed.year == d.year &&
            parsed.month == d.month) {
          sum += _showAdminFeeChart ? b.biayaAdmin : b.pendapatanBersih;
        }
      }
      buckets.add((year: d.year, month: d.month, label: label, value: sum));
    }

    return buckets
        .map((e) =>
            (label: e.label, value: e.value, month: e.month, year: e.year))
        .toList();
  }

  String _formatShortCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}Jt';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}Rb';
    }
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final paid = _paidBookings;
    final archivedCount = paid.where((b) => b.isDeleted).length;
    final series = _buildSixMonthSeries();
    final maxVal = series.fold<double>(
      0,
      (prev, el) => el.value > prev ? el.value : prev,
    );

    int peakIndex = series.length - 1;
    for (int i = 0; i < series.length; i++) {
      if (series[i].value > 0 && series[i].value >= maxVal) {
        peakIndex = i;
      }
    }

    return Container(
      color: const Color(0xFFF3F6F4),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.courtInk,
          onRefresh: loadRevenueData,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.courtInk,
                        ),
                        children: [
                          const TextSpan(text: 'Welcome Back, '),
                          TextSpan(
                            text: widget.user.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.courtInk,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${series.first.label} - ${series.last.label} ${series.last.year}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.courtInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.pureWhite,
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: loadRevenueData,
                      tooltip: 'Muat ulang pendapatan',
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 19,
                        color: AppColors.courtInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.courtInk),
                  ),
                )
              else if (_errorMessage != null)
                AdminErrorState(
                  message: _errorMessage!,
                  onRetry: loadRevenueData,
                )
              else ...[
                _buildGreenWalletCard(paid.length, archivedCount),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildBalanceMetricCard(
                        title: 'Potongan Admin (5%)',
                        subtitle: 'Biaya layanan platform',
                        amount: ApiConfig.formatRupiah(_totalBiayaAdmin),
                        badgeText: '5% / Transaksi',
                        isHighlight: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildBalanceMetricCard(
                        title: 'Total Pembayaran',
                        subtitle: '100% uang masuk kotor',
                        amount: ApiConfig.formatRupiah(_totalKotor),
                        badgeText: '${paid.length} Lunas',
                        isHighlight: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildCapsuleChartCard(series, maxVal, peakIndex),
                const SizedBox(height: 16),
                _buildPermanentRevenueHistoryCard(paid),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreenWalletCard(int paidCount, int archivedCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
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
                    'Pendapatan Bersih UMKM',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.courtInk,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '95% setelah dipotong biaya admin 5%',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.fieldMist,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppColors.courtInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF147A4E),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SPORTBOOK WALLET',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: AppColors.pureWhite,
                      ),
                    ),
                    Icon(
                      Icons.contactless_rounded,
                      color: AppColors.pureWhite.withValues(alpha: 0.85),
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Saldo Pendapatan Bersih (95%)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.pureWhite.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ApiConfig.formatRupiah(_totalPendapatanBersih),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.pureWhite,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '•••• ${paidCount.toString().padLeft(4, '0')}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.pureWhite.withValues(alpha: 0.85),
                      ),
                    ),
                    Text(
                      archivedCount > 0
                          ? '$paidCount LUNAS ($archivedCount ARSIP)'
                          : '$paidCount TRANSAKSI LUNAS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pureWhite.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceMetricCard({
    required String title,
    required String subtitle,
    required String amount,
    required String badgeText,
    required bool isHighlight,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.courtInk,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: isHighlight ? const Color(0xFF147A4E) : AppColors.courtInk,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isHighlight
                  ? const Color(0xFFDCFCE7)
                  : AppColors.fieldMist,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isHighlight
                    ? const Color(0xFF147A4E)
                    : AppColors.courtInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapsuleChartCard(
    List<({String label, double value, int month, int year})> series,
    double maxVal,
    int peakIndex,
  ) {
    final scaleTop = maxVal > 0 ? maxVal : 100000.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.fieldMist,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      size: 18,
                      color: AppColors.courtInk,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Grafik Pendapatan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.courtInk,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.fieldMist,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTogglePill(
                      label: 'Bersih 95%',
                      selected: !_showAdminFeeChart,
                      onTap: () => setState(() => _showAdminFeeChart = false),
                    ),
                    _buildTogglePill(
                      label: 'Admin 5%',
                      selected: _showAdminFeeChart,
                      onTap: () => setState(() => _showAdminFeeChart = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 195,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatShortCurrency(scaleTop),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      _formatShortCurrency(scaleTop * 0.5),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Text(
                      '0',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < series.length; i++)
                        _buildCapsuleBar(
                          label: series[i].label,
                          value: series[i].value,
                          ratio: maxVal > 0
                              ? (series[i].value / maxVal).clamp(0.18, 1.0)
                              : 0.18,
                          isPeak: i == peakIndex && series[i].value > 0,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTogglePill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF147A4E) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.pureWhite : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildCapsuleBar({
    required String label,
    required double value,
    required double ratio,
    required bool isPeak,
  }) {
    final barHeight = 115.0 * ratio;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (isPeak) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF147A4E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _formatShortCurrency(value),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.pureWhite,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF147A4E),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 4),
        ] else
          const SizedBox(height: 32),
        Container(
          width: 36,
          height: barHeight,
          decoration: BoxDecoration(
            color: isPeak
                ? const Color(0xFF147A4E)
                : (value > 0
                    ? const Color(0xFF8BB89F)
                    : const Color(0xFFDCE6E0)),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isPeak ? FontWeight.w800 : FontWeight.w600,
            color: isPeak ? AppColors.courtInk : AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildPermanentRevenueHistoryCard(List<BookingModel> paid) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Pendapatan Tercatat',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.courtInk,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pendapatan tetap tersimpan meskipun data booking dihapus dari daftar aktif',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (paid.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'Belum ada transaksi berstatus Confirmed / Completed.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            for (final b in paid)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.fieldMist,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.trending_up_rounded,
                        color: Color(0xFF147A4E),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#SB-${b.id.toString().padLeft(3, '0')} • ${b.namaLapangan}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.courtInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${b.tanggalSewa} • Admin 5%: ${ApiConfig.formatRupiah(b.biayaAdmin)}${b.isDeleted ? " • Diarsipkan" : ""}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${ApiConfig.formatRupiah(b.pendapatanBersih)}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF147A4E),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
