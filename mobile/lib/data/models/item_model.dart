/// Model data untuk Laporan Penemuan (ditampilkan di feed beranda)
class ItemModel {
  final String id;
  final String namaBarang;
  final String? fotoUrl;
  final String kategori;
  final String namaLokasi;
  final String gedung;
  final DateTime waktuDitemukan;
  final String kondisiBarang;
  final String statusLaporan;
  final String?
      storageLabel; // "Pos Satpam" / "Pegang Pelapor" / "Terverifikasi"
  final String? ciriTerlihat;
  final String? merek;
  final String? warna;
  final String jenis; // "penemuan" | "kehilangan"
  final int? idPencocokan;

  const ItemModel({
    required this.id,
    required this.namaBarang,
    this.fotoUrl,
    required this.kategori,
    required this.namaLokasi,
    required this.gedung,
    required this.waktuDitemukan,
    required this.kondisiBarang,
    required this.statusLaporan,
    this.storageLabel,
    this.ciriTerlihat,
    this.merek,
    this.warna,
    this.jenis = 'penemuan',
    this.idPencocokan,
  });

  /// Factory untuk mem-parsing respons JSON dari API backend Laravel
  factory ItemModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id_asli'] ?? json['id'] ?? '0';
    final idStr = rawId.toString().replaceAll(RegExp(r'^(found_|lost_)'), '');

    DateTime waktu;
    if (json['waktu'] != null) {
      waktu = DateTime.tryParse(json['waktu'].toString()) ?? DateTime.now();
    } else if (json['waktu_ditemukan'] != null) {
      waktu = DateTime.tryParse(json['waktu_ditemukan'].toString()) ??
          DateTime.now();
    } else if (json['waktu_kehilangan'] != null) {
      waktu = DateTime.tryParse(json['waktu_kehilangan'].toString()) ??
          DateTime.now();
    } else {
      waktu = DateTime.now();
    }

    final String itemJenis = json['jenis']?.toString() ?? 'penemuan';
    final rawMatchId = json['id_pencocokan'];
    final String defaultStorage =
        itemJenis == 'kehilangan' ? 'Dalam Pencarian' : 'Pos Satpam';

    return ItemModel(
      id: idStr,
      namaBarang: json['nama_barang']?.toString() ?? 'Barang',
      fotoUrl: json['foto_url']?.toString(),
      kategori: json['kategori']?.toString() ?? 'Umum',
      namaLokasi: json['lokasi']?.toString() ?? 'Area Kampus',
      gedung: json['gedung']?.toString() ?? '',
      waktuDitemukan: waktu,
      kondisiBarang: json['kondisi_barang']?.toString() ?? 'Baik',
      statusLaporan: json['status_laporan']?.toString() ?? 'Menunggu',
      storageLabel: json['storage_label']?.toString() ?? defaultStorage,
      ciriTerlihat:
          (json['ciri'] ?? json['ciri_terlihat'] ?? json['ciri_khusus'])
              ?.toString(),
      merek: json['merek']?.toString(),
      warna: json['warna']?.toString(),
      jenis: itemJenis,
      idPencocokan: rawMatchId is num
          ? rawMatchId.toInt()
          : int.tryParse(rawMatchId?.toString() ?? ''),
    );
  }

  String get displayLocation =>
      gedung.isNotEmpty ? '$namaLokasi, $gedung' : namaLokasi;

  String get relativeTime {
    final now = DateTime.now();
    final diff = now.difference(waktuDitemukan);
    if (diff.inMinutes < 1)
      return 'Baru saja'; // juga menangani selisih jam server/perangkat
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return '${diff.inDays ~/ 7} minggu lalu';
  }
}

/// Data dummy untuk demonstrasi UI (akan diganti API di Tahap 2)
class DummyData {
  static List<ItemModel> get foundItems => [
        ItemModel(
          id: '1',
          namaBarang: 'Laptop ASUS',
          kategori: 'Elektronik',
          namaLokasi: 'Perpustakaan',
          gedung: 'Gedung A',
          waktuDitemukan: DateTime.now().subtract(const Duration(hours: 1)),
          kondisiBarang: 'Baik',
          statusLaporan: 'Terverifikasi',
          storageLabel: 'Pos Satpam',
          ciriTerlihat: 'Ada stiker di bagian belakang',
          merek: 'ASUS',
          warna: 'Abu-abu',
        ),
        ItemModel(
          id: '2',
          namaBarang: 'Dompet Hitam',
          kategori: 'Tas & Dompet',
          namaLokasi: 'Laboratorium Komputer',
          gedung: 'Gedung B',
          waktuDitemukan: DateTime.now().subtract(const Duration(hours: 3)),
          kondisiBarang: 'Baik',
          statusLaporan: 'Terverifikasi',
          storageLabel: 'Data Terverifikasi',
          ciriTerlihat: 'Berisi kartu mahasiswa',
          warna: 'Hitam',
        ),
        ItemModel(
          id: '3',
          namaBarang: 'Buku Catatan',
          kategori: 'Alat Tulis',
          namaLokasi: 'Kantin',
          gedung: 'Gedung C',
          waktuDitemukan: DateTime.now().subtract(const Duration(days: 1)),
          kondisiBarang: 'Baik',
          statusLaporan: 'Menunggu',
          storageLabel: 'Pegang Pelapor',
          ciriTerlihat: 'Terdapat nama pada sampul',
          warna: 'Biru',
        ),
        ItemModel(
          id: '4',
          namaBarang: 'Kunci Motor Honda',
          kategori: 'Kunci Motor',
          namaLokasi: 'Parkiran Timur',
          gedung: 'Area Parkir B',
          waktuDitemukan:
              DateTime.now().subtract(const Duration(days: 1, hours: 2)),
          kondisiBarang: 'Baik',
          statusLaporan: 'Terverifikasi',
          storageLabel: 'Pos Satpam',
          warna: 'Hitam',
        ),
      ];

  static Map<String, dynamic> get campusStats => {
        'kembali_minggu_ini': 142,
        'tingkat_kembali': 94,
        'jumlah_pos': 6,
      };
}
