/// Konstanta global aplikasi Jejak Barang
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Jejak Barang';
  static const String appTagline = 'Sistem Informasi Kehilangan Kampus';

  // --- API Endpoint ---
  // Catatan koneksi:
  // - Android Emulator : http://10.0.2.2:8000
  // - Windows / Web    : http://127.0.0.1:8000
  // - HP Fisik (WiFi)  : http://<IP_KOMPUTER>:8000
  static const String baseUrl = String.fromEnvironment(
    'SERVER_BASE_URL',
    defaultValue: 'http://192.168.1.27:8000',
  );
  static const String apiBaseUrl = '$baseUrl/api';


  // --- Status Laporan ---
  static const String statusMenunggu = 'Menunggu';
  static const String statusTerverifikasi = 'Terverifikasi';
  static const String statusCocok = 'Cocok';
  static const String statusSelesai = 'Selesai';
  static const String statusDitolak = 'Ditolak';

  // --- Status Klaim ---
  static const String klaimMenunggu = 'Menunggu';
  static const String klaimDiterima = 'Diterima';
  static const String klaimDitolak = 'Ditolak';

  // --- Role Pengguna ---
  static const String rolePetugas = 'Petugas';
  static const String rolePemilik = 'Pemilik';
  static const String rolePenemu = 'Penemu';

  // --- Kategori (default) ---
  // ID harus sama dengan tabel `kategori` di database (docs/lost_and_found.sql),
  // karena dikirim sebagai id_kategori dan divalidasi `exists:kategori` di backend.
  // ID 0 hanya penanda filter "Semua" di beranda, tidak pernah dikirim ke server.
  static const int kategoriSemuaId = 0;
  static const List<Map<String, dynamic>> defaultKategori = [
    {'id': kategoriSemuaId, 'nama': 'Semua', 'icon': 'apps'},
    {'id': 1, 'nama': 'Elektronik', 'icon': 'laptop_mac'},
    {'id': 2, 'nama': 'Aksesori', 'icon': 'watch'},
    {'id': 3, 'nama': 'Alat Tulis', 'icon': 'edit'},
  ];

  // --- Kondisi Barang ---
  static const List<String> kondisiBarang = ['Baik', 'Rusak', 'Tidak Diketahui'];

  // Spacing
  static const double marginHorizontal = 16.0;
  static const double cardBorderRadius = 16.0;
  static const double chipBorderRadius = 999.0;
  static const double buttonBorderRadius = 12.0;
  static const double inputBorderRadius = 16.0;
}
