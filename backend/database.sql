-- ============================================================================
-- SKEMA DATABASE POSTGRESQL (DDL & DML) - SPORTBOOK UMKM
-- Proyek Uji Level Kompetensi Keahlian Rekayasa Perangkat Lunak (RPL)
-- SMK Taruna Bhakti - Tahun Pelajaran 2026/2027
-- Nama Database: ujilevel (Lokal) / defaultdb (Aiven Cloud PostgreSQL)
-- ============================================================================

-- 1. TABEL USERS (Autentikasi & Otorisasi Multi-Role)
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'penyewa' CHECK (role IN ('admin', 'penyewa')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. TABEL KATEGORI (Data Utama 1: Master Kategori Cabang Olahraga)
CREATE TABLE IF NOT EXISTS kategori (
    id_kategori SERIAL PRIMARY KEY,
    jenis_olahraga VARCHAR(50) UNIQUE NOT NULL,
    keterangan TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. TABEL LAPANGAN (Data Utama 2: Katalog Lapangan Olahraga UMKM)
CREATE TABLE IF NOT EXISTS lapangan (
    id SERIAL PRIMARY KEY,
    id_kategori INTEGER REFERENCES kategori(id_kategori) ON DELETE RESTRICT ON UPDATE CASCADE,
    nama_lapangan VARCHAR(100) NOT NULL,
    jenis_olahraga VARCHAR(50) NOT NULL,
    harga_per_jam DECIMAL(12, 2) NOT NULL CHECK (harga_per_jam > 0),
    deskripsi TEXT,
    foto_lapangan VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. TABEL BOOKINGS (Data Utama 3: Transaksi Pemesanan & Bukti Pembayaran)
CREATE TABLE IF NOT EXISTS bookings (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE ON UPDATE CASCADE,
    lapangan_id INTEGER NOT NULL REFERENCES lapangan(id) ON DELETE RESTRICT ON UPDATE CASCADE,
    tanggal_sewa DATE NOT NULL,
    jam_mulai VARCHAR(10) NOT NULL,
    durasi_jam INTEGER NOT NULL CHECK (durasi_jam > 0),
    total_harga DECIMAL(12, 2) NOT NULL,
    bukti_bayar VARCHAR(255),
    status_booking VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (status_booking IN ('pending', 'confirmed', 'cancelled', 'completed')),
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- DATA AWAL PENGUJIAN (DML SEEDER)
-- Password default untuk kedua akun di bawah adalah: password123
-- Hash bcryptjs (10 salt rounds): $2a$10$r6X6O7BQoXeCHIUofbP/wOnUAE4./hGsIhEWVOjTmOLUFRuoSE3U.
-- ============================================================================

INSERT INTO users (name, email, password, role)
VALUES
    ('Admin SportBook UMKM', 'admin@sportbook.id', '$2a$10$r6X6O7BQoXeCHIUofbP/wOnUAE4./hGsIhEWVOjTmOLUFRuoSE3U.', 'admin'),
    ('Reyza Penyewa', 'reyza@sportbook.id', '$2a$10$r6X6O7BQoXeCHIUofbP/wOnUAE4./hGsIhEWVOjTmOLUFRuoSE3U.', 'penyewa')
ON CONFLICT (email) DO NOTHING;

INSERT INTO kategori (jenis_olahraga, keterangan)
VALUES
    ('Futsal', 'Lapangan futsal indoor rumput sintetis dan vinyl standar kompetisi'),
    ('Badminton', 'Lapangan bulu tangkis indoor karpet vinyl standar BWF'),
    ('Basket', 'Lapangan bola basket indoor/semi-indoor lantai kayu dan akrilik'),
    ('Tenis', 'Lapangan tenis hard court dengan pencahayaan malam'),
    ('Mini Soccer', 'Lapangan mini soccer outdoor rumput sintetis standar FIFA')
ON CONFLICT (jenis_olahraga) DO NOTHING;

INSERT INTO lapangan (id_kategori, nama_lapangan, jenis_olahraga, harga_per_jam, deskripsi, foto_lapangan)
VALUES
    (1, 'Arena Futsal Sintetis A', 'Futsal', 120000, 'Rumput sintetis monofilamen, lampu LED 400 lux, papan skor digital, ruang ganti.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401809/sportbook/foto_lapangan/eblzcg8dgxmmgu5q225r.jpg'),
    (2, 'Court Badminton Pro B', 'Badminton', 65000, 'Karpet vinyl Li-Ning standar BWF, bebas silau, sirkulasi udara nyaman.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401813/sportbook/foto_lapangan/gfot3bgjtyuvfsfkvmkp.jpg'),
    (3, 'Hall Basket Indoor C', 'Basket', 200000, 'Lapangan basket full court lantai parket, ring kaca tempered, tribun penonton.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401815/sportbook/foto_lapangan/kutrxgtjb6nil0dlxzzq.jpg'),
    (1, 'Kennington Oval Sports Arena', 'Futsal', 150000, 'Arena olahraga sintetis standar turnamen dengan pencahayaan penuh.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401817/sportbook/foto_lapangan/x5lcqyveja5eqhu18vum.jpg'),
    (4, 'Gelora Tenis Court Outdoor', 'Tenis', 110000, 'Permukaan plexipave hard court dengan lampu sorot malam hari.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401825/sportbook/foto_lapangan/goawjp6vqujx9adaplbz.jpg'),
    (5, 'Mini Soccer Champion Fields', 'Mini Soccer', 350000, 'Lapangan 7v7 rumput sintetis standar FIFA, bench pemain, dan lampu stadion.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401831/sportbook/foto_lapangan/edf6zg39v5do7mieguuu.jpg'),
    (2, 'Court Badminton Grand Arena', 'Badminton', 75000, 'Lapangan bulu tangkis indoor karpet standar kompetisi internasional.', 'https://res.cloudinary.com/tbvuu5gv/image/upload/v1795401834/sportbook/foto_lapangan/ycsfh0eqqnmsvnlscqtw.jpg');
