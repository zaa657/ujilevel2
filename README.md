# SportBook UMKM - Sistem Pemesanan Lapangan Olahraga

Aplikasi pemesanan dan manajemen jadwal lapangan olahraga untuk UMKM penyewaan sarana olahraga berbasis **Flutter (Mobile & Web)** dan **Node.js + Express.js + TypeScript + PostgreSQL (REST API)**.

## Struktur Direktori

- **`backend/`**: Server REST API menggunakan Node.js, Express.js, TypeScript, PostgreSQL (`pg` untuk Aiven Cloud & Lokal), autentikasi JWT, hashing password `bcryptjs`, upload gambar (`multer` + **Cloudinary**), serta file skema database [backend/database.sql](backend/database.sql).
- **`mobile/`**: Aplikasi klien multi-platform menggunakan Flutter untuk role **Penyewa** dan **Admin UMKM**.

## Fitur Utama

1. **Autentikasi & Otorisasi Multi-Role**:
   - Registrasi akun baru (`penyewa`), login multi-role (**Admin** & **Penyewa**) menggunakan JSON Web Token (JWT) dan hashing password `bcryptjs`.
   - Pembatasan hak akses ketat: **Admin** hanya dapat mengelola master data lapangan, kategori, dan memverifikasi pesanan masuk (tidak dapat memesan lapangan), sedangkan **Penyewa** dapat mencari, melihat detail, dan memesan lapangan.
2. **Manajemen Kategori & Lapangan (Khusus Admin)**:
   - CRUD data kategori cabang olahraga (`kategori`).
   - CRUD data lapangan olahraga (`lapangan`) beserta unggah foto lapangan ke Cloudinary.
3. **Katalog & Pemesanan Lapangan (Khusus Penyewa)**:
   - Pencarian lapangan berdasarkan nama dan filter per kategori cabang olahraga.
   - Pemesanan jadwal lapangan dengan validasi anti-bentrok (*double-booking prevention*), kalkulasi harga otomatis, unggah foto bukti pembayaran ke Cloudinary, serta fitur ganti bukti bayar dan pembatalan pesanan.
4. **Manajemen Pesanan Masuk (Khusus Admin)**:
   - Pemeriksaan foto bukti transfer penyewa, pembaruan status pesanan (`pending`, `confirmed`, `cancelled`, `completed`), dan penghapusan pesanan dengan konfirmasi.

## Akun Pengujian Default

| Role | Email | Password |
| :--- | :--- | :--- |
| **Admin UMKM** | `admin@sportbook.id` | `password123` |
| **Penyewa** | `reyza@sportbook.id` | `password123` |
