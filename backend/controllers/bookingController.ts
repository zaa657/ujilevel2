import { Response } from 'express';
import fs from 'fs';
import path from 'path';
import { pool } from '../config/db';
import { getUploadDir } from '../config/paths';
import { AuthRequest } from '../middleware/authMiddleware';

const BOOKING_SELECT_SQL = `
  SELECT b.id, b.user_id, u.name AS nama_penyewa, u.email AS email_penyewa,
         b.lapangan_id, l.nama_lapangan, l.jenis_olahraga, l.harga_per_jam, l.foto_lapangan,
         TO_CHAR(b.tanggal_sewa, 'YYYY-MM-DD') AS tanggal_sewa, b.jam_mulai, b.durasi_jam,
         b.total_harga, ROUND(b.total_harga * 0.05, 2) AS biaya_admin,
         ROUND(b.total_harga * 0.95, 2) AS pendapatan_bersih,
         b.bukti_bayar, b.status_booking, COALESCE(b.is_deleted, FALSE) AS is_deleted,
         b.created_at, b.updated_at
  FROM bookings b
  JOIN users u ON b.user_id = u.id
  JOIN lapangan l ON b.lapangan_id = l.id
`;

const VALID_STATUSES = ['pending', 'confirmed', 'cancelled', 'completed', 'Pending', 'Disetujui', 'Ditolak', 'Selesai'];

function getMidtransConfig() {
  const isProd = process.env.MIDTRANS_IS_PRODUCTION === 'true';
  const serverKey = process.env.MIDTRANS_SERVER_KEY || 'SB-Mid-server-McYwzf2qZC4EmcCaRx.GSxZA';
  const snapBase = isProd ? 'https://app.midtrans.com/snap/v1/transactions' : 'https://app.sandbox.midtrans.com/snap/v1/transactions';
  return {
    snapUrl: snapBase,
    apiUrl: isProd ? 'https://api.midtrans.com/v2' : 'https://api.sandbox.midtrans.com/v2',
    authHeader: 'Basic ' + Buffer.from(serverKey + ':').toString('base64'),
  };
}

async function checkAndConfirmMidtransBooking(booking: any): Promise<{
  paid: boolean;
  txStatus: string;
  paymentType: string;
  booking: any;
}> {
  const rawBukti = String(booking?.bukti_bayar || '');
  if (!rawBukti.includes('midtrans.com')) {
    return { paid: false, txStatus: 'none', paymentType: 'MANUAL', booking };
  }
  if (String(booking.status_booking).toLowerCase() === 'confirmed' && rawBukti.includes('paid=true')) {
    return { paid: true, txStatus: 'settlement', paymentType: 'MIDTRANS', booking };
  }

  const baseSnapUrl = rawBukti.split('#')[0];
  const snapToken = baseSnapUrl.split('/').filter(Boolean).pop() || '';
  const orderId = rawBukti.includes('order_id=') ? rawBukti.split('order_id=')[1].split('&')[0] : '';
  const { snapUrl, apiUrl, authHeader } = getMidtransConfig();

  let isPaid = false;
  let txStatus = 'pending';
  let paymentType = 'MIDTRANS';

  if (orderId) {
    try {
      const apiRes = await fetch(`${apiUrl}/${encodeURIComponent(orderId)}/status`, {
        method: 'GET',
        headers: { Accept: 'application/json', Authorization: authHeader },
      });
      const statusData: any = await apiRes.json();
      const coreStatus = String(statusData?.transaction_status || '').toLowerCase();
      if (coreStatus) txStatus = coreStatus;
      if (statusData?.payment_type) paymentType = String(statusData.payment_type).toUpperCase();
      if (coreStatus === 'settlement' || coreStatus === 'capture') {
        isPaid = true;
      }
    } catch {}
  }

  if (!isPaid && snapToken) {
    try {
      const snapRes = await fetch(`${snapUrl}/${encodeURIComponent(snapToken)}`, {
        method: 'GET',
        headers: { Accept: 'application/json' },
      });
      const snapCheck: any = await snapRes.json();
      const errMsg = Array.isArray(snapCheck?.error_messages)
        ? snapCheck.error_messages.join(' ').toLowerCase()
        : '';
      if (
        snapRes.status === 409 &&
        (errMsg.includes('succeed') || errMsg.includes('paid') || errMsg.includes('settlement'))
      ) {
        isPaid = true;
        txStatus = 'settlement';
      }
    } catch {}
  }

  if (isPaid) {
    const paidBukti = `${baseSnapUrl}#order_id=${orderId || `SB-${booking.id}`}&paid=true&method=${paymentType}`;
    await pool.query(
      `UPDATE bookings
       SET status_booking = 'confirmed', bukti_bayar = $1, updated_at = CURRENT_TIMESTAMP
       WHERE id = $2`,
      [paidBukti, booking.id]
    );
    const updated = await fetchBookingWithDetails(booking.id);
    return { paid: true, txStatus: 'settlement', paymentType, booking: updated || booking };
  }

  return { paid: false, txStatus, paymentType, booking };
}

function resolveUploadedUrl(file?: Express.Multer.File): string | null {
  if (!file) return null;
  return file.filename.startsWith('http') ? file.filename : `/uploads/${file.filename}`;
}

function removeUploadedFile(filePath?: string | null): void {
  if (!filePath || filePath.startsWith('http')) return;
  const fullPath = path.join(getUploadDir(), path.basename(filePath));
  if (fs.existsSync(fullPath)) {
    try { fs.unlinkSync(fullPath); } catch {}
  }
}

function fail(res: Response, code: number, message: string, file?: Express.Multer.File): void {
  if (file) removeUploadedFile(file.filename);
  res.status(code).json({ success: false, message });
}

function parseTimeToMinutes(timeStr: string): number {
  if (!timeStr) return 0;
  const [h, m] = String(timeStr).trim().split(':');
  return (parseInt(h, 10) || 0) * 60 + (parseInt(m, 10) || 0);
}

async function fetchBookingWithDetails(id: number | string) {
  const res = await pool.query(`${BOOKING_SELECT_SQL} WHERE b.id = $1`, [id]);
  return res.rows[0] || null;
}

async function hasScheduleOverlap(
  lapanganId: number | string,
  tanggalSewa: string,
  jamMulai: string,
  durasiJam: number,
  excludeBookingId?: number | string
): Promise<boolean> {
  const newStart = parseTimeToMinutes(jamMulai);
  const newEnd = newStart + durasiJam * 60;
  const params: any[] = [lapanganId, tanggalSewa];
  let query = `
    SELECT jam_mulai, durasi_jam FROM bookings
    WHERE lapangan_id = $1 AND tanggal_sewa = $2
      AND COALESCE(is_deleted, FALSE) = FALSE
      AND LOWER(status_booking) NOT IN ('ditolak', 'cancelled')
  `;
  if (excludeBookingId !== undefined) {
    query += ' AND id != $3';
    params.push(excludeBookingId);
  }
  const existing = await pool.query(query, params);
  return existing.rows.some((b) => {
    const existStart = parseTimeToMinutes(b.jam_mulai);
    const existEnd = existStart + Number(b.durasi_jam) * 60;
    return newStart < existEnd && existStart < newEnd;
  });
}

export async function getAllBookings(req: AuthRequest, res: Response): Promise<void> {
  try {
    const isAdmin = req.user?.role === 'admin';
    const query = isAdmin
      ? `${BOOKING_SELECT_SQL} ORDER BY b.id DESC`
      : `${BOOKING_SELECT_SQL} WHERE b.user_id = $1 ORDER BY b.id DESC`;
    const result = await pool.query(query, isAdmin ? [] : [req.user?.id]);

    const rows = await Promise.all(
      result.rows.map(async (row) => {
        if (
          String(row.status_booking).toLowerCase() === 'pending' &&
          String(row.bukti_bayar || '').includes('midtrans.com')
        ) {
          const synced = await checkAndConfirmMidtransBooking(row);
          return synced.booking;
        }
        return row;
      })
    );

    res.status(200).json({
      success: true,
      message: 'Berhasil mengambil data pemesanan lapangan',
      data: rows,
    });
  } catch (error) {
    console.error('Get bookings error:', error);
    fail(res, 500, 'Gagal mengambil data pemesanan lapangan');
  }
}

export async function getBookingById(req: AuthRequest, res: Response): Promise<void> {
  try {
    let booking = await fetchBookingWithDetails(req.params.id);
    if (!booking) return fail(res, 404, 'Data pemesanan tidak ditemukan');
    if (req.user?.role !== 'admin' && booking.user_id !== req.user?.id) {
      return fail(res, 403, 'Anda tidak memiliki akses untuk melihat pesanan ini');
    }
    if (
      String(booking.status_booking).toLowerCase() === 'pending' &&
      String(booking.bukti_bayar || '').includes('midtrans.com')
    ) {
      const synced = await checkAndConfirmMidtransBooking(booking);
      booking = synced.booking;
    }
    res.status(200).json({
      success: true,
      message: 'Berhasil mengambil detail pemesanan',
      data: booking,
    });
  } catch (error) {
    console.error('Get booking by id error:', error);
    fail(res, 500, 'Gagal mengambil detail pemesanan');
  }
}

export async function createBooking(req: AuthRequest, res: Response): Promise<void> {
  try {
    const lapanganId = req.body.lapangan_id || req.body.field_id || req.body.id_lapangan;
    const { tanggal_sewa, jam_mulai, durasi_jam } = req.body;

    if (!lapanganId || !tanggal_sewa || !jam_mulai || !durasi_jam) {
      return fail(res, 400, 'Lapangan, tanggal sewa, jam mulai, dan durasi wajib diisi', req.file);
    }

    const parsedDurasi = Number(durasi_jam);
    if (isNaN(parsedDurasi) || parsedDurasi <= 0) {
      return fail(res, 400, 'Durasi sewa minimal 1 jam', req.file);
    }

    const lapanganResult = await pool.query('SELECT * FROM lapangan WHERE id = $1', [lapanganId]);
    if (lapanganResult.rows.length === 0) {
      return fail(res, 404, 'Lapangan yang dipilih tidak ditemukan', req.file);
    }

    if (await hasScheduleOverlap(lapanganId, tanggal_sewa, jam_mulai, parsedDurasi)) {
      return fail(res, 409, 'Jadwal lapangan bertabrakan dengan pesanan yang sudah ada pada rentang jam tersebut', req.file);
    }

    const totalHarga = parsedDurasi * Number(lapanganResult.rows[0].harga_per_jam);
    const insertResult = await pool.query(
      `INSERT INTO bookings (user_id, lapangan_id, tanggal_sewa, jam_mulai, durasi_jam, total_harga, bukti_bayar, status_booking)
       VALUES ($1, $2, $3, $4, $5, $6, $7, 'pending') RETURNING id`,
      [req.user?.id, lapanganId, tanggal_sewa, String(jam_mulai).trim(), parsedDurasi, totalHarga, resolveUploadedUrl(req.file)]
    );

    res.status(201).json({
      success: true,
      message: 'Pesanan jadwal lapangan berhasil dibuat dan menunggu verifikasi Admin',
      data: await fetchBookingWithDetails(insertResult.rows[0].id),
    });
  } catch (error) {
    console.error('Create booking error:', error);
    fail(res, 500, 'Gagal membuat pesanan lapangan', req.file);
  }
}

export async function updateBooking(req: AuthRequest, res: Response): Promise<void> {
  try {
    const { id } = req.params;
    const { tanggal_sewa, jam_mulai, durasi_jam, status_booking } = req.body;

    const existing = await pool.query(
      'SELECT b.*, l.harga_per_jam FROM bookings b JOIN lapangan l ON b.lapangan_id = l.id WHERE b.id = $1',
      [id]
    );
    if (existing.rows.length === 0) return fail(res, 404, 'Data pemesanan tidak ditemukan', req.file);

    const cur = existing.rows[0];
    if (req.user?.role !== 'admin' && cur.user_id !== req.user?.id) {
      return fail(res, 403, 'Anda tidak memiliki akses untuk mengubah pesanan ini', req.file);
    }

    const updatedTanggal = tanggal_sewa || cur.tanggal_sewa;
    const updatedJam = jam_mulai ? String(jam_mulai).trim() : cur.jam_mulai;
    const updatedDurasi = durasi_jam !== undefined && durasi_jam !== '' ? Number(durasi_jam) : cur.durasi_jam;

    if (isNaN(updatedDurasi) || updatedDurasi <= 0) {
      return fail(res, 400, 'Durasi jam harus berupa angka valid lebih dari 0', req.file);
    }

    if (await hasScheduleOverlap(cur.lapangan_id, updatedTanggal, updatedJam, updatedDurasi, id)) {
      return fail(res, 409, 'Jadwal pemesanan bertabrakan dengan pesanan lain pada rentang jam tersebut', req.file);
    }

    let updatedStatus = cur.status_booking;
    if (req.user?.role === 'admin' && status_booking) {
      if (!VALID_STATUSES.includes(status_booking)) {
        return fail(res, 400, 'Status booking harus bernilai: pending, confirmed, cancelled, atau completed', req.file);
      }
      updatedStatus = status_booking;
    }

    let updatedBukti = cur.bukti_bayar;
    if (req.file) {
      if (cur.bukti_bayar) removeUploadedFile(cur.bukti_bayar);
      updatedBukti = resolveUploadedUrl(req.file);
    }

    await pool.query(
      `UPDATE bookings
       SET tanggal_sewa = $1, jam_mulai = $2, durasi_jam = $3, total_harga = $4,
           bukti_bayar = $5, status_booking = $6, updated_at = CURRENT_TIMESTAMP
       WHERE id = $7`,
      [updatedTanggal, updatedJam, updatedDurasi, updatedDurasi * Number(cur.harga_per_jam), updatedBukti, updatedStatus, id]
    );

    res.status(200).json({
      success: true,
      message: 'Data pemesanan berhasil diperbarui',
      data: await fetchBookingWithDetails(id),
    });
  } catch (error) {
    console.error('Update booking error:', error);
    fail(res, 500, 'Gagal memperbarui data pemesanan', req.file);
  }
}

export async function updateBookingStatus(req: AuthRequest, res: Response): Promise<void> {
  try {
    const { id } = req.params;
    const status_booking = req.body.status_booking || req.body.status;

    if (!status_booking || !VALID_STATUSES.includes(status_booking)) {
      return fail(res, 400, 'Status booking harus bernilai: pending, confirmed, cancelled, atau completed');
    }

    const result = await pool.query(
      'UPDATE bookings SET status_booking = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2 RETURNING id',
      [status_booking, id]
    );
    if (result.rows.length === 0) return fail(res, 404, 'Data pemesanan tidak ditemukan');

    res.status(200).json({
      success: true,
      message: `Status pemesanan berhasil diubah menjadi ${status_booking}`,
      data: await fetchBookingWithDetails(id),
    });
  } catch (error) {
    console.error('Update booking status error:', error);
    fail(res, 500, 'Gagal memverifikasi status pemesanan');
  }
}

export async function deleteBooking(req: AuthRequest, res: Response): Promise<void> {
  try {
    const { id } = req.params;
    const existing = await pool.query('SELECT * FROM bookings WHERE id = $1', [id]);
    if (existing.rows.length === 0) return fail(res, 404, 'Data pemesanan tidak ditemukan');

    const bookingToDelete = existing.rows[0];
    if (req.user?.role !== 'admin' && bookingToDelete.user_id !== req.user?.id) {
      return fail(res, 403, 'Anda tidak memiliki akses untuk menghapus pesanan ini');
    }

    const isAdmin = req.user?.role === 'admin';
    const statusLower = String(bookingToDelete.status_booking || '').trim().toLowerCase();
    const isPaidBooking = ['confirmed', 'completed', 'disetujui', 'selesai'].includes(statusLower);

    if (isAdmin || isPaidBooking) {
      await pool.query(
        'UPDATE bookings SET is_deleted = TRUE, updated_at = CURRENT_TIMESTAMP WHERE id = $1',
        [id]
      );
      res.status(200).json({
        success: true,
        message: isAdmin
          ? 'Pesanan dihapus dari daftar Admin (riwayat penyewa & pendapatan tetap tersimpan)'
          : 'Data pesanan dihapus dari daftar aktif (pendapatan tetap tercatat di Dashboard)',
        data: { ...bookingToDelete, is_deleted: true },
      });
      return;
    }

    await pool.query('DELETE FROM bookings WHERE id = $1', [id]);
    if (bookingToDelete.bukti_bayar) removeUploadedFile(bookingToDelete.bukti_bayar);

    res.status(200).json({
      success: true,
      message: 'Data pemesanan berhasil dihapus',
      data: bookingToDelete,
    });
  } catch (error) {
    console.error('Delete booking error:', error);
    fail(res, 500, 'Gagal menghapus data pemesanan');
  }
}

export async function createMidtransTransaction(req: AuthRequest, res: Response): Promise<void> {
  try {
    const { id } = req.params;
    const booking = await fetchBookingWithDetails(id);
    if (!booking) return fail(res, 404, 'Data pemesanan tidak ditemukan');

    if (req.user?.role !== 'admin' && booking.user_id !== req.user?.id) {
      return fail(res, 403, 'Anda tidak memiliki akses untuk membayar pesanan ini');
    }

    const orderId = `SB-${booking.id}-${Date.now()}`;
    const grossAmount = Math.max(1, Math.round(Number(booking.total_harga)));
    const pricePerHour = Math.max(1, Math.round(Number(booking.harga_per_jam)));
    const quantity = Math.max(1, Number(booking.durasi_jam));
    const { snapUrl, authHeader } = getMidtransConfig();

    const response = await fetch(snapUrl, {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
        Authorization: authHeader,
      },
      body: JSON.stringify({
        transaction_details: {
          order_id: orderId,
          gross_amount: pricePerHour * quantity,
        },
        item_details: [
          {
            id: `LAP-${booking.lapangan_id}`,
            price: pricePerHour,
            quantity,
            name: `${String(booking.nama_lapangan).slice(0, 38)} (${booking.tanggal_sewa})`,
          },
        ],
        customer_details: {
          first_name: booking.nama_penyewa || req.user?.name || 'Penyewa',
          email: booking.email_penyewa || req.user?.email || 'penyewa@sportbook.id',
        },
      }),
    });

    const snapData: any = await response.json();
    if (!response.ok || !snapData.redirect_url) {
      console.error('Midtrans Snap error:', snapData);
      return fail(res, 502, snapData?.error_messages?.[0] || 'Gagal membuat transaksi Midtrans Sandbox');
    }

    const midtransRef = `${snapData.redirect_url}#order_id=${orderId}`;
    const hasUploadedPhoto = booking.bukti_bayar && !String(booking.bukti_bayar).includes('midtrans.com');
    if (!hasUploadedPhoto) {
      await pool.query(
        'UPDATE bookings SET bukti_bayar = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2',
        [midtransRef, id]
      );
    }

    res.status(200).json({
      success: true,
      message: 'Link pembayaran Midtrans berhasil dibuat',
      data: {
        token: snapData.token,
        redirect_url: snapData.redirect_url,
        order_id: orderId,
        gross_amount: grossAmount,
        booking: await fetchBookingWithDetails(id),
      },
    });
  } catch (error) {
    console.error('Create Midtrans transaction error:', error);
    fail(res, 500, 'Gagal menghubungkan ke layanan pembayaran Midtrans');
  }
}

export async function verifyMidtransTransaction(req: AuthRequest, res: Response): Promise<void> {
  try {
    const { id } = req.params;
    const booking = await fetchBookingWithDetails(id);
    if (!booking) return fail(res, 404, 'Data pemesanan tidak ditemukan');

    if (req.user?.role !== 'admin' && booking.user_id !== req.user?.id) {
      return fail(res, 403, 'Anda tidak memiliki akses ke pesanan ini');
    }

    if (!String(booking.bukti_bayar || '').includes('midtrans.com')) {
      return fail(res, 400, 'Belum ada transaksi Midtrans untuk pesanan ini');
    }

    const synced = await checkAndConfirmMidtransBooking(booking);

    if (synced.paid) {
      res.status(200).json({
        success: true,
        paid: true,
        transaction_status: synced.txStatus,
        message: `Pembayaran Midtrans (${synced.paymentType}) lunas! Status pesanan otomatis Confirmed.`,
        data: synced.booking,
      });
      return;
    }

    if (['cancel', 'deny', 'expire'].includes(synced.txStatus)) {
      res.status(200).json({
        success: false,
        paid: false,
        transaction_status: synced.txStatus,
        message: `Transaksi Midtrans berstatus ${synced.txStatus}. Silakan buat link pembayaran baru.`,
        data: synced.booking,
      });
      return;
    }

    res.status(200).json({
      success: true,
      paid: false,
      transaction_status: synced.txStatus,
      message: 'Pembayaran di Midtrans masih menunggu penyelesaian (Pending). Silakan selesaikan pembayaran pada halaman Midtrans.',
      data: synced.booking,
    });
  } catch (error) {
    console.error('Verify Midtrans transaction error:', error);
    fail(res, 500, 'Gagal memeriksa status transaksi Midtrans');
  }
}
