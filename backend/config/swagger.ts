export const openApiSpec = {
  openapi: '3.0.3',
  info: {
    title: 'SportBook UMKM REST API',
    version: '1.0.0',
    description:
      'Dokumentasi REST API Aplikasi Digital Pemesanan & Manajemen Lapangan Olahraga (SportBook UMKM) berbasis Node.js, Express.js, PostgreSQL (Aiven Cloud), Cloudinary, dan Midtrans Sandbox.',
  },
  servers: [
    {
      url: 'https://backend-beta-eight-29.vercel.app',
      description: 'Production Server (Vercel Cloud)',
    },
    {
      url: 'http://localhost:5000',
      description: 'Local Development Server',
    },
  ],
  tags: [
    { name: 'Auth', description: 'Registrasi, Login JWT, dan Profil Pengguna' },
    { name: 'Kategori', description: 'CRUD Master Kategori Cabang Olahraga' },
    { name: 'Lapangan', description: 'CRUD Data Lapangan & Upload Foto Cloudinary' },
    { name: 'Bookings', description: 'Pemesanan Lapangan, Anti-Bentrok, Upload Bukti, & Midtrans' },
  ],
  components: {
    securitySchemes: {
      bearerAuth: {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT',
        description: 'Masukkan token JWT dari hasil endpoint POST /api/auth/login',
      },
    },
    schemas: {
      ErrorResponse: {
        type: 'object',
        properties: {
          success: { type: 'boolean', example: false },
          message: { type: 'string', example: 'Pesan kesalahan validasi atau akses' },
        },
      },
      User: {
        type: 'object',
        properties: {
          id: { type: 'integer', example: 6 },
          name: { type: 'string', example: 'Reyza Penyewa' },
          email: { type: 'string', format: 'email', example: 'reyza@sportbook.id' },
          role: { type: 'string', enum: ['admin', 'penyewa'], example: 'penyewa' },
        },
      },
      Kategori: {
        type: 'object',
        properties: {
          id_kategori: { type: 'integer', example: 3 },
          jenis_olahraga: { type: 'string', example: 'Futsal' },
          keterangan: { type: 'string', nullable: true, example: 'Lapangan futsal sintetis indoor' },
          created_at: { type: 'string', format: 'date-time' },
        },
      },
      Lapangan: {
        type: 'object',
        properties: {
          id: { type: 'integer', example: 4 },
          id_kategori: { type: 'integer', nullable: true, example: 4 },
          nama_lapangan: { type: 'string', example: 'Court Badminton Pro B' },
          jenis_olahraga: { type: 'string', example: 'Badminton' },
          harga_per_jam: { type: 'number', example: 65000 },
          deskripsi: { type: 'string', example: 'Karpet vinyl standar BWF, lampu bebas silau.' },
          foto_lapangan: {
            type: 'string',
            nullable: true,
            example: 'https://res.cloudinary.com/tbvuu5gv/image/upload/sportbook/foto_lapangan/sample.jpg',
          },
          keterangan_kategori: { type: 'string', nullable: true },
        },
      },
      Booking: {
        type: 'object',
        properties: {
          id: { type: 'integer', example: 8 },
          user_id: { type: 'integer', example: 6 },
          nama_penyewa: { type: 'string', example: 'Reyza Penyewa' },
          email_penyewa: { type: 'string', example: 'reyza@sportbook.id' },
          lapangan_id: { type: 'integer', example: 4 },
          nama_lapangan: { type: 'string', example: 'Court Badminton Pro B' },
          jenis_olahraga: { type: 'string', example: 'Badminton' },
          harga_per_jam: { type: 'number', example: 65000 },
          tanggal_sewa: { type: 'string', format: 'date', example: '2026-12-10' },
          jam_mulai: { type: 'string', example: '10:00' },
          durasi_jam: { type: 'integer', example: 2 },
          total_harga: { type: 'number', example: 130000 },
          biaya_admin: { type: 'number', example: 6500 },
          pendapatan_bersih: { type: 'number', example: 123500 },
          bukti_bayar: { type: 'string', nullable: true },
          status_booking: {
            type: 'string',
            enum: ['pending', 'confirmed', 'cancelled', 'completed'],
            example: 'confirmed',
          },
          is_deleted: { type: 'boolean', example: false },
        },
      },
    },
  },
  paths: {
    '/api/auth/register': {
      post: {
        tags: ['Auth'],
        summary: 'Registrasi akun Penyewa baru',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['name', 'email', 'password'],
                properties: {
                  name: { type: 'string', example: 'Budi Santoso' },
                  email: { type: 'string', format: 'email', example: 'budi@sportbook.id' },
                  password: { type: 'string', minLength: 6, example: 'password123' },
                },
              },
            },
          },
        },
        responses: {
          '201': { description: 'Registrasi akun berhasil (role otomatis penyewa)' },
          '400': { description: 'Validasi input gagal', content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } } } },
          '409': { description: 'Email sudah terdaftar' },
        },
      },
    },
    '/api/auth/login': {
      post: {
        tags: ['Auth'],
        summary: 'Login pengguna (Admin & Penyewa) dan terbitkan token JWT',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['email', 'password'],
                properties: {
                  email: { type: 'string', format: 'email', example: 'reyza@sportbook.id' },
                  password: { type: 'string', example: 'password123' },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Login berhasil, mengembalikan JWT token dan objek user' },
          '400': { description: 'Email dan password wajib diisi' },
          '401': { description: 'Email atau password salah' },
        },
      },
    },
    '/api/auth/me': {
      get: {
        tags: ['Auth'],
        summary: 'Ambil profil pengguna yang sedang login',
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Berhasil mengambil profil pengguna' },
          '401': { description: 'Token tidak valid atau tidak disertakan' },
          '404': { description: 'User tidak ditemukan' },
        },
      },
    },
    '/api/kategori': {
      get: {
        tags: ['Kategori'],
        summary: 'Ambil daftar semua kategori cabang olahraga',
        responses: {
          '200': { description: 'Berhasil mengambil daftar kategori olahraga' },
        },
      },
      post: {
        tags: ['Kategori'],
        summary: 'Tambah kategori olahraga baru (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['jenis_olahraga'],
                properties: {
                  jenis_olahraga: { type: 'string', example: 'Voli' },
                  keterangan: { type: 'string', example: 'Lapangan bola voli indoor standar turnamen' },
                },
              },
            },
          },
        },
        responses: {
          '201': { description: 'Kategori olahraga berhasil ditambahkan' },
          '400': { description: 'Jenis olahraga wajib diisi' },
          '401': { description: 'Token diperlukan' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
        },
      },
    },
    '/api/kategori/{id}': {
      put: {
        tags: ['Kategori'],
        summary: 'Ubah kategori olahraga (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['jenis_olahraga'],
                properties: {
                  jenis_olahraga: { type: 'string', example: 'Padel' },
                  keterangan: { type: 'string', example: 'Lapangan padel kaca panoramic' },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Kategori olahraga berhasil diperbarui' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
          '404': { description: 'Kategori olahraga tidak ditemukan' },
        },
      },
      delete: {
        tags: ['Kategori'],
        summary: 'Hapus kategori olahraga (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Kategori olahraga berhasil dihapus' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
          '404': { description: 'Kategori olahraga tidak ditemukan' },
          '409': { description: 'Kategori masih digunakan oleh data lapangan' },
        },
      },
    },
    '/api/lapangan': {
      get: {
        tags: ['Lapangan'],
        summary: 'Ambil daftar semua lapangan olahraga',
        responses: {
          '200': { description: 'Berhasil mengambil daftar lapangan olahraga' },
        },
      },
      post: {
        tags: ['Lapangan'],
        summary: 'Tambah lapangan baru + upload foto ke Cloudinary (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            'multipart/form-data': {
              schema: {
                type: 'object',
                required: ['nama_lapangan', 'jenis_olahraga', 'harga_per_jam'],
                properties: {
                  nama_lapangan: { type: 'string', example: 'Arena Padel Panoramic A' },
                  jenis_olahraga: { type: 'string', example: 'Padel' },
                  harga_per_jam: { type: 'number', example: 250000 },
                  deskripsi: { type: 'string', example: 'Rumput sintetis biru standar FIP' },
                  id_kategori: { type: 'integer', example: 13 },
                  foto_lapangan: { type: 'string', format: 'binary', description: 'File JPG/JPEG/PNG maks 2 MB' },
                },
              },
            },
          },
        },
        responses: {
          '201': { description: 'Data lapangan berhasil ditambahkan' },
          '400': { description: 'Validasi field atau ukuran/format gambar gagal' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
        },
      },
    },
    '/api/lapangan/{id}': {
      get: {
        tags: ['Lapangan'],
        summary: 'Ambil detail satu lapangan berdasarkan ID',
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Berhasil mengambil detail lapangan' },
          '404': { description: 'Data lapangan tidak ditemukan' },
        },
      },
      put: {
        tags: ['Lapangan'],
        summary: 'Edit data lapangan / ganti foto lapangan (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        requestBody: {
          content: {
            'multipart/form-data': {
              schema: {
                type: 'object',
                properties: {
                  nama_lapangan: { type: 'string' },
                  jenis_olahraga: { type: 'string' },
                  harga_per_jam: { type: 'number' },
                  deskripsi: { type: 'string' },
                  id_kategori: { type: 'integer' },
                  foto_lapangan: { type: 'string', format: 'binary' },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Data lapangan berhasil diperbarui' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
          '404': { description: 'Data lapangan tidak ditemukan' },
        },
      },
      delete: {
        tags: ['Lapangan'],
        summary: 'Hapus data lapangan (Khusus Admin)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Data lapangan berhasil dihapus' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
          '404': { description: 'Data lapangan tidak ditemukan' },
          '409': { description: 'Lapangan masih memiliki riwayat pemesanan' },
        },
      },
    },
    '/api/bookings': {
      get: {
        tags: ['Bookings'],
        summary: 'Ambil daftar pemesanan (Admin: semua pesanan & pendapatan, Penyewa: miliknya)',
        security: [{ bearerAuth: [] }],
        responses: {
          '200': { description: 'Berhasil mengambil data pemesanan beserta biaya_admin (5%) & pendapatan_bersih (95%)' },
          '401': { description: 'Token diperlukan' },
        },
      },
      post: {
        tags: ['Bookings'],
        summary: 'Buat pesanan lapangan baru + cek bentrok + upload bukti bayar (Khusus Penyewa)',
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            'multipart/form-data': {
              schema: {
                type: 'object',
                required: ['lapangan_id', 'tanggal_sewa', 'jam_mulai', 'durasi_jam'],
                properties: {
                  lapangan_id: { type: 'integer', example: 4 },
                  tanggal_sewa: { type: 'string', format: 'date', example: '2026-12-15' },
                  jam_mulai: { type: 'string', example: '19:00' },
                  durasi_jam: { type: 'integer', minimum: 1, example: 2 },
                  bukti_bayar: { type: 'string', format: 'binary', description: 'Opsional (JPG/JPEG/PNG maks 2 MB)' },
                },
              },
            },
          },
        },
        responses: {
          '201': { description: 'Pesanan jadwal lapangan berhasil dibuat (status pending)' },
          '400': { description: 'Input tidak lengkap atau durasi tidak valid' },
          '403': { description: 'Admin dilarang membuat pesanan lapangan' },
          '404': { description: 'Lapangan tidak ditemukan' },
          '409': { description: 'Jadwal lapangan bertabrakan (double booking)' },
        },
      },
    },
    '/api/bookings/{id}': {
      get: {
        tags: ['Bookings'],
        summary: 'Ambil detail satu pesanan berdasarkan ID',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Berhasil mengambil detail pemesanan' },
          '403': { description: 'Bukan pemilik pesanan' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
        },
      },
      put: {
        tags: ['Bookings'],
        summary: 'Ubah jadwal atau upload ulang foto bukti pembayaran',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        requestBody: {
          content: {
            'multipart/form-data': {
              schema: {
                type: 'object',
                properties: {
                  tanggal_sewa: { type: 'string', format: 'date' },
                  jam_mulai: { type: 'string' },
                  durasi_jam: { type: 'integer' },
                  bukti_bayar: { type: 'string', format: 'binary' },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Data pemesanan berhasil diperbarui' },
          '403': { description: 'Tidak memiliki akses' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
          '409': { description: 'Jadwal baru bertabrakan dengan pesanan lain' },
        },
      },
      delete: {
        tags: ['Bookings'],
        summary: 'Batalkan pesanan (Penyewa) atau arsipkan dari daftar aktif (Admin)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Pesanan berhasil dihapus/diarsipkan (pendapatan Admin & riwayat Penyewa tetap terjaga)' },
          '403': { description: 'Tidak memiliki akses' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
        },
      },
    },
    '/api/bookings/{id}/status': {
      patch: {
        tags: ['Bookings'],
        summary: 'Verifikasi status pesanan oleh Admin UMKM',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['status_booking'],
                properties: {
                  status_booking: {
                    type: 'string',
                    enum: ['pending', 'confirmed', 'cancelled', 'completed'],
                    example: 'confirmed',
                  },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Status pemesanan berhasil diperbarui' },
          '400': { description: 'Status tidak valid' },
          '403': { description: 'Akses ditolak (bukan Admin)' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
        },
      },
    },
    '/api/bookings/{id}/midtrans': {
      post: {
        tags: ['Bookings'],
        summary: 'Buat link pembayaran online Midtrans Snap Sandbox (Khusus Penyewa)',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        responses: {
          '200': { description: 'Berhasil membuat token & redirect_url Midtrans Snap' },
          '403': { description: 'Tidak memiliki akses' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
          '502': { description: 'Gagal membuat transaksi Midtrans' },
        },
      },
    },
    '/api/bookings/{id}/midtrans/verify': {
      post: {
        tags: ['Bookings'],
        summary: 'Cek dan sinkronisasi otomatis status lunas Midtrans ke Confirmed',
        security: [{ bearerAuth: [] }],
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'integer' } }],
        requestBody: {
          required: false,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: {
                  order_id: { type: 'string', example: 'SB-8-1796106516987' },
                },
              },
            },
          },
        },
        responses: {
          '200': { description: 'Status pembayaran Midtrans berhasil diperiksa dan disinkronkan' },
          '400': { description: 'Belum ada transaksi Midtrans untuk pesanan ini' },
          '404': { description: 'Data pemesanan tidak ditemukan' },
        },
      },
    },
  },
};

export function renderSwaggerHtml(): string {
  return `<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>SportBook UMKM - Swagger API Docs</title>
  <link rel="stylesheet" href="https://unpkg.com/swagger-ui-dist@5/swagger-ui.css" />
</head>
<body style="margin:0;padding:0;">
  <div id="swagger-ui"></div>
  <script src="https://unpkg.com/swagger-ui-dist@5/swagger-ui-bundle.js"></script>
  <script>
    window.onload = function () {
      SwaggerUIBundle({
        url: '/openapi.json',
        dom_id: '#swagger-ui',
        deepLinking: true,
        persistAuthorization: true
      });
    };
  </script>
</body>
</html>`;
}
