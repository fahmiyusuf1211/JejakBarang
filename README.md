# Jejak Barang — Sistem Informasi Lost and Found Kampus

Aplikasi Android untuk membantu mahasiswa melaporkan kehilangan barang, melaporkan barang temuan, mengajukan klaim kepemilikan, dan mencatat proses pengembalian melalui petugas kampus.

## Fitur utama

- Registrasi dan login menggunakan email atau username.
- Laporan kehilangan dan penemuan dengan kategori, lokasi, waktu, foto, dan status.
- Verifikasi laporan dan pencocokan barang oleh petugas.
- Pengajuan klaim dengan rincian rahasia dan bukti pendukung.
- Verifikasi identitas, pencatatan serah terima, bukti transaksi, linimasa barang, dan riwayat.
- Profil dan laporan milik pengguna.
- Pengelolaan kategori dan lokasi oleh petugas.
- Statistik laporan, pengembalian, tren, kategori, dan lokasi rawan.

Alur serah terima harus diselesaikan oleh Petugas: klaim disetujui → identitas pemilik dicocokkan → kondisi dan bukti serah terima dicatat → status laporan menjadi `Selesai` dan transaksi muncul di Riwayat.

## Teknologi

- Mobile: Flutter / Dart
- Backend: Laravel 13, PHP 8.3+
- Database: MySQL atau MariaDB
- Autentikasi API: Laravel Sanctum

## Struktur project

```text
LostAndFound/
├── backend/       # REST API Laravel
├── mobile/        # Aplikasi Flutter; buka folder ini di Android Studio
├── docs/          # Dokumen perancangan dan referensi akademik
└── README.md
```

## Persiapan backend

Pastikan PHP 8.3 atau lebih baru, Composer, dan MySQL/MariaDB tersedia. Contoh berikut memakai Laragon dan PowerShell.

1. Jalankan MySQL dari Laragon, lalu buat database kosong bernama `lost_and_found` melalui phpMyAdmin.
2. Buka terminal di folder `backend`, buat file `.env` dari contoh, lalu atur koneksi database:

   Jalankan dari folder `backend`:

   ```powershell
   Copy-Item .env.example .env
   ```

   Lalu isi konfigurasi berikut di dalam `.env`:

   ```dotenv
   DB_CONNECTION=mysql
   DB_HOST=127.0.0.1
   DB_PORT=3306
   DB_DATABASE=lost_and_found
   DB_USERNAME=root
   DB_PASSWORD=
   ```

   Isi `DB_USERNAME` dan `DB_PASSWORD` sesuai konfigurasi MySQL lokal.

3. Jalankan perintah berikut dari folder `backend`:

   ```powershell
   composer install
   php artisan key:generate
   php artisan migrate
   php artisan storage:link
   php artisan serve --host=0.0.0.0 --port=8000
   ```

   Biarkan terminal backend tetap berjalan. Migrasi membuat tabel aplikasi. SQL export lokal `docs/lost_and_found.sql` tidak dipakai sebagai sumber setup Git karena berisi data demo dan password seed teks biasa; file itu diabaikan oleh Git.

4. Daftarkan akun melalui aplikasi. Registrasi membuat akun `Pemilik` atau `Penemu`. Untuk akun petugas awal di database lokal, ubah role akun yang kamu daftarkan melalui phpMyAdmin:

   ```sql
   UPDATE pengguna SET role = 'Petugas' WHERE email = 'email-petugasmu@example.com';
   ```

   Ganti alamat email dengan akun milikmu sendiri. Jangan gunakan akun Petugas untuk pemakaian publik tanpa mengamankan proses pembuatan akun Petugas.

## Persiapan dan menjalankan aplikasi Android

Pastikan Flutter SDK dan Android Studio sudah terpasang. Buka folder `mobile` di Android Studio, sambungkan ponsel dengan USB debugging atau jalankan emulator, lalu ambil dependency:

```powershell
cd mobile
flutter pub get
```

Aplikasi harus mengarah ke alamat komputer yang menjalankan Laravel. Nilai server dapat diatur tanpa mengubah source code menggunakan `SERVER_BASE_URL` (alamat ini tanpa akhiran `/api`):

- Android Emulator: `http://10.0.2.2:8000`
- Ponsel fisik: `http://<IP-KOMPUTER>:8000` — cari IPv4 komputer dengan `ipconfig`; ponsel dan komputer harus berada di jaringan yang sama.

Jalankan dari terminal di folder `mobile`:

```powershell
flutter run --dart-define=SERVER_BASE_URL=http://10.0.2.2:8000
```

Untuk ponsel fisik, ganti `10.0.2.2` dengan IPv4 komputer, misalnya `192.168.1.27`:

```powershell
flutter run -d V2025 --dart-define=SERVER_BASE_URL=http://192.168.1.27:8000
```

Di Android Studio, argumen `--dart-define=SERVER_BASE_URL=...` dapat dimasukkan pada **Run > Edit Configurations > Additional run args**. Jika ponsel tidak dapat mengakses API, pastikan server dijalankan dengan `--host=0.0.0.0`, ponsel dan komputer satu Wi-Fi, serta Windows Firewall mengizinkan port `8000`.

## Alur penggunaan ringkas

1. Pengguna mendaftar atau masuk, lalu membuat laporan kehilangan atau penemuan.
2. Petugas memverifikasi laporan dan membuat pencocokan yang sesuai.
3. Pemilik mengajukan klaim menggunakan informasi khusus yang tidak dipublikasikan.
4. Petugas memeriksa klaim. Klaim yang disetujui tampil pada **Siap Serah**.
5. Saat barang benar-benar diserahkan, Petugas mencocokkan identitas, mengisi kondisi akhir, dan mengunggah bukti serah terima bertanda tangan.
6. Setelah transaksi berhasil disimpan, laporan menjadi `Selesai` dan tampil pada **Riwayat**.

## Menyiapkan repository GitHub

Buat repository baru di GitHub. Untuk pertama kali, biarkan repository GitHub kosong (jangan buat README atau `.gitignore` di GitHub). Dari PowerShell, jalankan perintah berikut di folder project:

```powershell
git init
git add README.md .gitignore backend mobile
git status
git commit -m "Initial commit: Jejak Barang lost and found"
git branch -M main
git remote add origin https://github.com/USERNAME/NAMA-REPOSITORY.git
git push -u origin main
```

Ganti `USERNAME` dan `NAMA-REPOSITORY` dengan alamat repository GitHub milikmu. Periksa hasil `git status` sebelum commit: `.env`, `vendor`, `build`, database SQLite lokal, unggahan foto, file ZIP, dan SQL export lokal tidak boleh ikut terunggah. PDF dan dokumen modul di folder project maupun `docs/` mencantumkan nomor identitas mahasiswa; gunakan repository **Private** jika dokumen tersebut ikut dimasukkan. Untuk repository publik, jangan tambahkan dokumen akademik tersebut.

Jika repository sudah memiliki remote `origin`, jangan tambahkan remote kedua. Periksa dengan `git remote -v`, lalu gunakan `git remote set-url origin https://github.com/USERNAME/NAMA-REPOSITORY.git` bila alamatnya perlu diganti.

Untuk memasukkan dokumen perancangan ke repository **Private**, jalankan sebelum git status:

```powershell
git add docs
git add -- '*.pdf' '*.docx'
```
