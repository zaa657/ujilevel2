import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../models/booking_model.dart';
import 'auth_service.dart';

class BookingResult {
  final bool success;
  final String message;
  final BookingModel? booking;

  const BookingResult({
    required this.success,
    required this.message,
    this.booking,
  });
}

class MidtransResult {
  final bool success;
  final bool paid;
  final String message;
  final String? token;
  final String? redirectUrl;
  final String? orderId;
  final BookingModel? booking;

  const MidtransResult({
    required this.success,
    required this.message,
    this.paid = false,
    this.token,
    this.redirectUrl,
    this.orderId,
    this.booking,
  });
}

class BookingService {
  static http.Client client = http.Client();

  static Map<String, String> _authJsonHeaders() {
    final token = AuthService.getSavedSession()?.token ?? '';
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<List<BookingModel>> fetchBookings() async {
    final response = await client.get(
      Uri.parse('${ApiConfig.baseUrl}/api/bookings'),
      headers: _authJsonHeaders(),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200 && body['success'] == true) {
      final list = (body['data'] as List<dynamic>? ?? []);
      return list
          .map((item) => BookingModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception(body['message']?.toString() ?? 'Gagal memuat riwayat booking');
  }

  static Future<BookingResult> createBooking({
    required int lapanganId,
    required String tanggalSewa,
    required String jamMulai,
    required int durasiJam,
    Uint8List? buktiBayarBytes,
    String? buktiBayarFileName,
  }) async {
    try {
      final token = AuthService.getSavedSession()?.token ?? '';
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/api/bookings'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['lapangan_id'] = lapanganId.toString();
      request.fields['tanggal_sewa'] = tanggalSewa;
      request.fields['jam_mulai'] = jamMulai;
      request.fields['durasi_jam'] = durasiJam.toString();

      if (buktiBayarBytes != null && buktiBayarBytes.isNotEmpty) {
        request.files.add(
          ApiConfig.buildImageMultipart(
            'bukti_bayar',
            buktiBayarBytes,
            buktiBayarFileName,
            fallbackName: 'bukti_bayar.png',
          ),
        );
      }

      final response = await http.Response.fromStream(await client.send(request));
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>?;
        return BookingResult(
          success: true,
          message: body['message']?.toString() ?? 'Booking berhasil dibuat',
          booking: data != null ? BookingModel.fromJson(data) : null,
        );
      }

      return BookingResult(
        success: false,
        message: body['message']?.toString() ?? 'Gagal membuat pesanan lapangan',
      );
    } catch (_) {
      return const BookingResult(
        success: false,
        message: 'Tidak dapat terhubung ke server backend. Pastikan server aktif.',
      );
    }
  }

  static Future<BookingResult> updateBuktiBayar({
    required int bookingId,
    required Uint8List buktiBayarBytes,
    required String buktiBayarFileName,
  }) async {
    try {
      final token = AuthService.getSavedSession()?.token ?? '';
      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        ApiConfig.buildImageMultipart(
          'bukti_bayar',
          buktiBayarBytes,
          buktiBayarFileName,
          fallbackName: 'bukti_bayar.png',
        ),
      );

      final response = await http.Response.fromStream(await client.send(request));
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>?;
        return BookingResult(
          success: true,
          message: body['message']?.toString() ?? 'Bukti bayar berhasil diperbarui',
          booking: data != null ? BookingModel.fromJson(data) : null,
        );
      }

      return BookingResult(
        success: false,
        message: body['message']?.toString() ?? 'Gagal memperbarui bukti bayar',
      );
    } catch (_) {
      return const BookingResult(
        success: false,
        message: 'Tidak dapat terhubung ke server backend.',
      );
    }
  }

  static Future<BookingResult> deleteBooking(int bookingId) async {
    try {
      final response = await client.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId'),
        headers: _authJsonHeaders(),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        return BookingResult(
          success: true,
          message: body['message']?.toString() ?? 'Pesanan berhasil dibatalkan',
        );
      }

      return BookingResult(
        success: false,
        message: body['message']?.toString() ?? 'Gagal membatalkan pesanan',
      );
    } catch (_) {
      return const BookingResult(
        success: false,
        message: 'Tidak dapat terhubung ke server backend.',
      );
    }
  }

  static Future<BookingResult> updateBookingStatus({
    required int bookingId,
    required String statusBooking,
  }) async {
    try {
      final response = await client.patch(
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId/status'),
        headers: _authJsonHeaders(),
        body: jsonEncode({'status_booking': statusBooking}),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>?;
        return BookingResult(
          success: true,
          message: body['message']?.toString() ??
              'Status pesanan berhasil diubah menjadi $statusBooking',
          booking: data != null ? BookingModel.fromJson(data) : null,
        );
      }

      return BookingResult(
        success: false,
        message: body['message']?.toString() ?? 'Gagal mengubah status pesanan',
      );
    } catch (_) {
      return const BookingResult(
        success: false,
        message: 'Tidak dapat terhubung ke server backend.',
      );
    }
  }

  static Future<MidtransResult> createMidtransPayment(int bookingId) async {
    try {
      final response = await client.post(
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId/midtrans'),
        headers: _authJsonHeaders(),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>? ?? {};
        final bookingJson = data['booking'] as Map<String, dynamic>?;
        return MidtransResult(
          success: true,
          message: body['message']?.toString() ?? 'Link pembayaran Midtrans berhasil dibuat',
          token: data['token']?.toString(),
          redirectUrl: data['redirect_url']?.toString(),
          orderId: data['order_id']?.toString(),
          booking: bookingJson != null ? BookingModel.fromJson(bookingJson) : null,
        );
      }

      return MidtransResult(
        success: false,
        message: body['message']?.toString() ?? 'Gagal membuat transaksi Midtrans',
      );
    } catch (_) {
      return const MidtransResult(
        success: false,
        message: 'Tidak dapat terhubung ke server backend.',
      );
    }
  }

  static Future<MidtransResult> verifyMidtransPayment(
    int bookingId, {
    String? orderId,
  }) async {
    try {
      final response = await client.post(
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId/midtrans/verify'),
        headers: _authJsonHeaders(),
        body: jsonEncode({if (orderId != null) 'order_id': orderId}),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>?;
      final paid = body['paid'] == true;
      return MidtransResult(
        success: body['success'] == true,
        paid: paid,
        message: body['message']?.toString() ?? 'Status pembayaran Midtrans diperiksa',
        booking: data != null ? BookingModel.fromJson(data) : null,
      );
    } catch (_) {
      return const MidtransResult(
        success: false,
        message: 'Tidak dapat memeriksa status pembayaran Midtrans.',
      );
    }
  }
}
