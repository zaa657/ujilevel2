import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api_config.dart';
import '../core/app_theme.dart';
import '../core/url_opener.dart';
import '../models/booking_model.dart';
import '../services/booking_service.dart';
import 'court_widgets.dart';

class BookingStatusBadge extends StatelessWidget {
  final String status;
  const BookingStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final lower = status.trim().toLowerCase();
    final (Color bg, Color fg, IconData icon, String label) = switch (lower) {
      'confirmed' || 'disetujui' => (const Color(0xFFDCFCE7), const Color(0xFF166534), Icons.check_circle_outline_rounded, 'confirmed'),
      'cancelled' || 'ditolak' => (AppColors.errorSurface, AppColors.errorInk, Icons.cancel_outlined, 'cancelled'),
      'completed' || 'selesai' => (const Color(0xFFE0F2FE), const Color(0xFF075985), Icons.task_alt_rounded, 'completed'),
      _ => (const Color(0xFFFEF3C7), const Color(0xFF92400E), Icons.schedule_rounded, 'pending'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg)),
        ],
      ),
    );
  }
}

class MyBookingCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onViewDetail;

  const MyBookingCard({
    super.key,
    required this.booking,
    required this.onViewDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onViewDetail,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: CourtPhotoDisplay(
                        imageUrl: booking.fullFotoLapanganUrl,
                        jenisOlahraga: booking.jenisOlahraga,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#SB-${booking.id.toString().padLeft(3, '0')} • ${booking.jenisOlahraga}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.turfGreenDark),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          booking.namaLapangan,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.courtInk),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BookingStatusBadge(status: booking.normalizedStatus),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.fieldMist, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tanggal: ${booking.tanggalSewa}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.courtInk)),
                          const SizedBox(height: 2),
                          Text('Jam ${booking.jamMulai} WIB (${booking.durasiJam} Jam)', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      ApiConfig.formatRupiah(booking.totalHarga),
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AppColors.turfGreenDark),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          booking.hasBuktiBayar ? Icons.receipt_long_rounded : Icons.warning_amber_rounded,
                          size: 17,
                          color: booking.hasBuktiBayar ? AppColors.turfGreenDark : AppColors.errorInk,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            booking.hasBuktiBayar ? 'Bukti bayar: ${booking.buktiBayarFileName}' : 'Belum ada bukti bayar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: booking.hasBuktiBayar ? AppColors.courtInk : AppColors.errorInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onViewDetail,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.courtInk,
                      minimumSize: const Size(80, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text(
                      'Detail Bukti Bayar',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, decoration: TextDecoration.underline, color: AppColors.courtInk),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> showMidtransPaymentDialog(
  BuildContext context, {
  required int bookingId,
  required String namaLapangan,
  required double totalHarga,
  String? existingSnapUrl,
  String? existingOrderId,
}) async {
  String? snapUrl = existingSnapUrl;
  String? orderId = existingOrderId;
  String? statusMessage;
  bool isVerifying = false;
  bool sheetOpen = true;
  Timer? pollTimer;

  if (snapUrl == null) {
    final res = await BookingService.createMidtransPayment(bookingId);
    if (!context.mounted) return false;
    if (!res.success || res.redirectUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message), backgroundColor: AppColors.errorInk),
      );
      return false;
    }
    snapUrl = res.redirectUrl;
    orderId = res.orderId;
    openExternalUrl(snapUrl!);
  }
  final resolvedUrl = snapUrl;

  final paid = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetCtx) {
      pollTimer ??= Timer.periodic(const Duration(seconds: 3), (t) async {
        if (!sheetOpen || isVerifying || !sheetCtx.mounted) return;
        final res = await BookingService.verifyMidtransPayment(bookingId, orderId: orderId);
        if (res.paid && sheetOpen && sheetCtx.mounted) {
          sheetOpen = false;
          t.cancel();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(res.message), backgroundColor: AppColors.turfGreenDark),
            );
          }
          Navigator.of(sheetCtx).pop(true);
        }
      });

      return StatefulBuilder(
      builder: (ctx, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Pembayaran Midtrans Sandbox',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.courtInk),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(false),
                    icon: const Icon(Icons.close_rounded, color: AppColors.courtInk),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.fieldMist,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaLapangan,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.courtInk),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Order ID: ${orderId ?? "-"}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total Tagihan: ${ApiConfig.formatRupiah(totalHarga)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.turfGreenDark),
                    ),
                  ],
                ),
              ),
              if (statusMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusMessage!,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final opened = openExternalUrl(resolvedUrl);
                          if (!opened) {
                            Clipboard.setData(ClipboardData(text: resolvedUrl));
                            setSheetState(() {
                              statusMessage = 'Link pembayaran Midtrans disalin ke clipboard. Buka di browser Anda.';
                            });
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 17),
                        label: const Text('Buka Halaman Midtrans', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.courtInk,
                          side: const BorderSide(color: AppColors.courtInk),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: resolvedUrl));
                        setSheetState(() {
                          statusMessage = 'Link pembayaran Midtrans berhasil disalin!';
                        });
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Salin Link', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.courtInk,
                        side: const BorderSide(color: AppColors.borderSubtle),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: isVerifying
                      ? null
                      : () async {
                          setSheetState(() {
                            isVerifying = true;
                            statusMessage = null;
                          });
                          final verifyRes = await BookingService.verifyMidtransPayment(
                            bookingId,
                            orderId: orderId,
                          );
                          if (!ctx.mounted) return;
                          setSheetState(() => isVerifying = false);
                          if (verifyRes.paid) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(verifyRes.message), backgroundColor: AppColors.turfGreenDark),
                            );
                            Navigator.of(sheetCtx).pop(true);
                          } else {
                            setSheetState(() => statusMessage = verifyRes.message);
                          }
                        },
                  icon: isVerifying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.courtInk),
                        )
                      : const Icon(Icons.verified_rounded, size: 19),
                  label: Text(
                    isVerifying ? 'Memeriksa Status Midtrans...' : 'Saya Sudah Bayar (Verifikasi Otomatis)',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.turfGreen,
                    foregroundColor: AppColors.courtInk,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    },
  );

  sheetOpen = false;
  pollTimer?.cancel();
  return paid == true;
}
