# Find-Kost

Aplikasi web pencari kost untuk mahasiswa di sekitar kampus UNNES (Sekaran, Banaran, Patemon, Ngijo, Semarang).

**Demo:** https://find-kost.vercel.app
**Konteks:** Proyek mata kuliah Pemrograman Web, Semester 3, 2026

<!-- Tambahkan 2 sampai 3 screenshot di sini: beranda, daftar kost, detail kost. -->

## Fitur

| Fitur | Status |
|---|---|
| Daftar dan masuk akun (email + password, Supabase Auth) | Berjalan |
| Sesi login tersimpan dan diperbarui otomatis (`AuthContext`) | Berjalan |
| Halaman rute yang hanya bisa dibuka setelah login (`ProtectedRoute`) | Belum digunakan (halaman saat ini bersifat publik) |
| Halaman detail kost (foto, fasilitas, deskripsi, harga per bulan) | Tampilan selesai, data masih statis |
| Daftar kost dari database | Belum (masih menggunakan data statis) |
| Tombol "Hubungi Pemilik" dan booking | Belum terhubung |

Daftar ini sengaja jujur. Perbarui tabelnya setiap kali satu fitur selesai.

## Teknologi

- React dan Vite
- Tailwind CSS
- Supabase (Auth dan PostgreSQL)
- Deployment di Vercel

## Skema database

File lengkap ada di [`sql/skema_database.sql`](sql/skema_database.sql). Tiga tabel:

- `profiles`: nama lengkap, nomor HP, dan tipe pengguna (`pencari` atau `pemilik`). Terhubung ke `auth.users`.
- `kosts`: nama, alamat, area (`Sekaran`, `Banaran`, `Patemon`, `Ngijo`), deskripsi, dan pemilik.
- `rooms`: tipe kamar, harga per bulan, daftar fasilitas, dan status tersedia. Satu kost bisa punya beberapa tipe kamar.

Hak akses (Row Level Security): [ISI setelah kebijakan RLS dibuat dan diuji. Jangan tulis bagian ini sebelum itu benar.]

## Menjalankan di komputer sendiri

```bash
git clone https://github.com/razzell6/find-kost.git
cd find-kost
npm install
cp .env.example .env     # lalu isi dengan URL dan kunci publishable dari project Supabase Anda
npm run dev
```

Variabel yang dibutuhkan (lihat `.env.example`):

```
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
```

Untuk database baru, jalankan `sql/skema_database.sql` di SQL Editor Supabase.

## Struktur folder

```
src/
  components/   Navbar, Footer, ProtectedRoute
  context/      AuthContext (sesi dan fungsi login)
  pages/        halaman, termasuk KostDetail
  utils/        klien Supabase dan router
sql/            skema database
```

[ISI: samakan dengan struktur folder sebenarnya sebelum dipublikasikan.]

## Catatan pengembangan

Kerangka proyek, struktur folder, logika komponen utama, dan alur data saya susun sendiri. Styling Tailwind, boilerplate komponen UI, dan sebagian debugging saya kerjakan dengan bantuan AI.

## Rencana

- Hubungkan halaman daftar dan detail ke tabel `kosts` dan `rooms`
- Aktifkan Row Level Security dan uji tiap peran
- Fitur pemilik: tambah dan kelola kost
- Fitur kontak pemilik

## Penulis

Hafidz Raharjo, Sistem Informasi, Universitas Negeri Semarang.
