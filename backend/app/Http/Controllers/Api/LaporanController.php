<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\JejakBarang;
use App\Models\Kategori;
use App\Models\LaporanKehilangan;
use App\Models\LaporanPenemuan;
use App\Models\Lokasi;
use App\Models\Notifikasi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class LaporanController extends Controller
{
    /**
     * Mengambil daftar feed gabungan laporan barang hilang & temuan
     * GET /api/laporan
     */
    public function index(Request $request)
    {
        $jenis = $request->query('jenis', 'semua'); // 'semua' | 'penemuan' | 'kehilangan'
        $kategoriId = $request->query('kategori');
        $lokasiId = $request->query('lokasi');
        $status = $request->query('status');
        $keyword = $request->query('q');

        $items = collect();
        $isPetugas = $request->user('sanctum')?->role === 'Petugas';

        // 1. Ambil Laporan Penemuan (jika filter jenis adalah 'semua' atau 'penemuan')
        if (in_array($jenis, ['semua', 'penemuan'])) {
            $queryPenemuan = LaporanPenemuan::with(['kategori', 'lokasi', 'pengguna', 'jejak.lokasiPenyimpanan']);
            if (! $isPetugas) {
                $queryPenemuan->whereIn('status_laporan', ['Terverifikasi', 'Cocok', 'Sedang Diklaim', 'Selesai']);
            }

            if ($kategoriId) {
                $queryPenemuan->where('id_kategori', $kategoriId);
            }
            if ($lokasiId) {
                $queryPenemuan->where('id_lokasi', $lokasiId);
            }
            if ($status) {
                $queryPenemuan->where('status_laporan', $status);
            }
            if ($keyword) {
                $queryPenemuan->where(function ($q) use ($keyword) {
                    $q->where('nama_barang', 'like', "%{$keyword}%")
                        ->orWhere('merek', 'like', "%{$keyword}%")
                        ->orWhere('warna', 'like', "%{$keyword}%")
                        ->orWhere('ciri_terlihat', 'like', "%{$keyword}%");
                });
            }

            $listPenemuan = $queryPenemuan->get()->map(function ($item) {
                $latestJejak = $item->jejak->sortByDesc('waktu_catat')->first();
                $storageLabel = 'Pos Satpam';
                if ($latestJejak && $latestJejak->lokasiPenyimpanan) {
                    $storageLabel = $latestJejak->lokasiPenyimpanan->nama_lokasi;
                }

                return [
                    'id' => 'found_'.$item->id_laporan_penemuan,
                    'id_asli' => $item->id_laporan_penemuan,
                    'id_pencocokan' => DB::table('pencocokan_barang')
                        ->where('id_laporan_penemuan', $item->id_laporan_penemuan)
                        ->where('status_pencocokan', 'Cocok')
                        ->value('id_pencocokan'),
                    'jenis' => 'penemuan',
                    'nama_barang' => $item->nama_barang,
                    'kategori' => $item->kategori ? $item->kategori->nama_kategori : null,
                    'id_kategori' => $item->id_kategori,
                    'lokasi' => $item->lokasi ? $item->lokasi->nama_lokasi : null,
                    'gedung' => $item->lokasi ? $item->lokasi->gedung : null,
                    'id_lokasi' => $item->id_lokasi,
                    'waktu' => $item->waktu_ditemukan ? $item->waktu_ditemukan->toIso8601String() : null,
                    'kondisi_barang' => $item->kondisi_barang,
                    'ciri' => $item->ciri_terlihat,
                    'merek' => $item->merek,
                    'warna' => $item->warna,
                    'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                    'status_laporan' => $item->status_laporan,
                    'storage_label' => $storageLabel,
                    'pelapor' => [
                        'id' => $item->pengguna ? $item->pengguna->id_pengguna : null,
                        'nama' => $item->pengguna ? $item->pengguna->nama : null,
                        'role' => $item->pengguna ? $item->pengguna->role : null,
                    ],
                ];
            });

            $items = $items->concat($listPenemuan);
        }

        // 2. Ambil Laporan Kehilangan (jika filter jenis adalah 'semua' atau 'kehilangan')
        if ($isPetugas && in_array($jenis, ['semua', 'kehilangan'])) {
            $queryKehilangan = LaporanKehilangan::with(['kategori', 'lokasi', 'pengguna']);

            if ($kategoriId) {
                $queryKehilangan->where('id_kategori', $kategoriId);
            }
            if ($lokasiId) {
                $queryKehilangan->where('id_lokasi', $lokasiId);
            }
            if ($status) {
                $queryKehilangan->where('status_laporan', $status);
            }
            if ($keyword) {
                $queryKehilangan->where(function ($q) use ($keyword) {
                    $q->where('nama_barang', 'like', "%{$keyword}%")
                        ->orWhere('merek', 'like', "%{$keyword}%")
                        ->orWhere('warna', 'like', "%{$keyword}%")
                        ->orWhere('ciri_khusus', 'like', "%{$keyword}%");
                });
            }

            $listKehilangan = $queryKehilangan->get()->map(function ($item) {
                return [
                    'id' => 'lost_'.$item->id_laporan_kehilangan,
                    'id_asli' => $item->id_laporan_kehilangan,
                    'jenis' => 'kehilangan',
                    'nama_barang' => $item->nama_barang,
                    'kategori' => $item->kategori ? $item->kategori->nama_kategori : null,
                    'id_kategori' => $item->id_kategori,
                    'lokasi' => $item->lokasi ? $item->lokasi->nama_lokasi : null,
                    'gedung' => $item->lokasi ? $item->lokasi->gedung : null,
                    'id_lokasi' => $item->id_lokasi,
                    'waktu' => $item->waktu_kehilangan ? $item->waktu_kehilangan->toIso8601String() : null,
                    'kondisi_barang' => null,
                    'ciri' => null,
                    'merek' => $item->merek,
                    'warna' => $item->warna,
                    'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                    'status_laporan' => $item->status_laporan,
                    'storage_label' => 'Dalam Pencarian',
                    'pelapor' => [
                        'id' => $item->pengguna ? $item->pengguna->id_pengguna : null,
                        'nama' => $item->pengguna ? $item->pengguna->nama : null,
                        'role' => $item->pengguna ? $item->pengguna->role : null,
                    ],
                ];
            });

            $items = $items->concat($listKehilangan);
        }

        // Urutkan berdasarkan waktu terbaru
        $sortedItems = $items->sortByDesc('waktu')->values();

        return response()->json([
            'success' => true,
            'message' => 'Feed laporan berhasil dimuat',
            'total' => $sortedItems->count(),
            'data' => $sortedItems,
        ]);
    }

    /**
     * Membuat laporan baru (Kehilangan atau Penemuan)
     * POST /api/laporan
     */
    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'jenis' => 'required|string|in:kehilangan,penemuan',
            'nama_barang' => 'required|string|max:100',
            'id_kategori' => 'required|integer|exists:kategori,id_kategori',
            'id_lokasi' => 'required|integer|exists:lokasi,id_lokasi',
            'warna' => 'required_if:jenis,kehilangan|nullable|string|max:50',
            'merek' => 'nullable|string|max:100',
            'waktu' => 'required|date',
            'foto' => 'required_if:jenis,penemuan|nullable|image|max:5120', // max 5MB
            'ciri_khusus' => 'required_if:jenis,kehilangan|nullable|string|min:3',
            'ciri_terlihat' => 'required_if:jenis,penemuan|nullable|string|min:3',
            'kondisi_barang' => 'required_if:jenis,penemuan|nullable|string|in:Baik,Rusak,Tidak Diketahui',
            // Spesifik kehilangan
            'keterangan' => 'nullable|string',
            // Spesifik penemuan
            'keterangan_penemuan' => 'nullable|string',
        ], [
            'jenis.required' => 'Jenis laporan harus ditentukan (kehilangan atau penemuan)',
            'jenis.in' => 'Jenis laporan harus bernilai kehilangan atau penemuan',
            'nama_barang.required' => 'Nama barang wajib diisi',
            'id_kategori.required' => 'Kategori barang wajib dipilih',
            'id_kategori.exists' => 'Kategori yang dipilih tidak valid',
            'id_lokasi.required' => 'Lokasi wajib dipilih',
            'id_lokasi.exists' => 'Lokasi yang dipilih tidak valid',
            'waktu.required' => 'Waktu kejadian wajib diisi',
            'foto.image' => 'Berkas foto harus berformat gambar',
            'foto.max' => 'Ukuran foto maksimal 5 MB',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi formulir laporan gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Tentukan ID Pengguna (dari auth Sanctum jika ada, atau fallback input)
        // Route ini di luar middleware auth:sanctum, jadi guard harus disebut eksplisit
        // supaya token Bearer tetap dikenali. Tanpa ini user() selalu null.
        $reporter = $request->user('sanctum');
        if (! $reporter) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }
        $userId = $reporter->id_pengguna;

        // Unggah foto jika ada
        $fotoPath = null;
        if ($request->hasFile('foto')) {
            $fotoPath = $request->file('foto')->store('laporan', 'public');
        }

        $jenis = $request->input('jenis');

        if ($jenis === 'kehilangan') {
            $laporan = LaporanKehilangan::create([
                'id_pengguna' => $userId,
                'id_kategori' => $request->id_kategori,
                'id_lokasi' => $request->id_lokasi,
                'nama_barang' => $request->nama_barang,
                'warna' => $request->warna ?? '-',
                'merek' => $request->merek,
                'ciri_khusus' => $request->ciri_khusus,
                'waktu_kehilangan' => $request->waktu,
                'foto' => $fotoPath,
                'keterangan' => $request->keterangan,
                'status_laporan' => 'Menunggu',
            ]);

            // Kirim notifikasi konfirmasi pelaporan
            Notifikasi::create([
                'id_pengguna' => $userId,
                'jenis_notifikasi' => 'Kehilangan',
                'pesan_notifikasi' => "Laporan kehilangan '{$laporan->nama_barang}' telah terkirim dan menunggu verifikasi posko.",
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Laporan kehilangan berhasil dibuat',
                'data' => [
                    'id' => 'lost_'.$laporan->id_laporan_kehilangan,
                    'id_asli' => $laporan->id_laporan_kehilangan,
                    'jenis' => 'kehilangan',
                    'nama_barang' => $laporan->nama_barang,
                    'status_laporan' => $laporan->status_laporan,
                    'foto_url' => $fotoPath ? asset('storage/'.$fotoPath) : null,
                ],
            ], 201);
        } else {
            $laporan = LaporanPenemuan::create([
                'id_pengguna' => $userId,
                'id_kategori' => $request->id_kategori,
                'id_lokasi' => $request->id_lokasi,
                'nama_barang' => $request->nama_barang,
                'warna' => $request->warna,
                'merek' => $request->merek,
                'ciri_terlihat' => $request->ciri_terlihat,
                'waktu_ditemukan' => $request->waktu,
                'kondisi_barang' => $request->kondisi_barang ?? 'Baik',
                'foto' => $fotoPath,
                'keterangan_penemuan' => $request->keterangan_penemuan,
                'status_laporan' => 'Menunggu',
            ]);

            // Buat entri awal jejak barang (audit trail)
            JejakBarang::create([
                'id_laporan_penemuan' => $laporan->id_laporan_penemuan,
                'id_petugas' => $userId,
                'id_lokasi_penyimpanan' => $request->id_lokasi,
                'waktu_catat' => now(),
                'aktivitas_status' => 'Laporan barang temuan dibuat',
                'keterangan_jejak' => 'Laporan temuan dikirim oleh '.$reporter->nama.' dan menunggu verifikasi petugas.',
            ]);

            // Kirim notifikasi
            Notifikasi::create([
                'id_pengguna' => $userId,
                'jenis_notifikasi' => 'Penemuan',
                'pesan_notifikasi' => "Terima kasih! Laporan penemuan '{$laporan->nama_barang}' berhasil dibuat. Silakan serahkan barang ke Posko Satpam terdekat.",
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Laporan penemuan berhasil dibuat',
                'data' => [
                    'id' => 'found_'.$laporan->id_laporan_penemuan,
                    'id_asli' => $laporan->id_laporan_penemuan,
                    'jenis' => 'penemuan',
                    'nama_barang' => $laporan->nama_barang,
                    'status_laporan' => $laporan->status_laporan,
                    'foto_url' => $fotoPath ? asset('storage/'.$fotoPath) : null,
                ],
            ], 201);
        }
    }

    /**
     * Mengambil detail laporan tunggal
     * GET /api/laporan/{jenis}/{id}
     */
    public function show(Request $request, $jenis, $id)
    {
        $currentUser = $request->user('sanctum');
        if ($jenis === 'penemuan') {
            $item = LaporanPenemuan::with(['kategori', 'lokasi', 'pengguna', 'jejak.lokasiPenyimpanan', 'jejak.petugas'])
                ->find($id);

            if (! $item) {
                return response()->json(['success' => false, 'message' => 'Laporan penemuan tidak ditemukan'], 404);
            }
            if (
                $item->status_laporan === 'Menunggu'
                && $currentUser?->id_pengguna !== $item->id_pengguna
                && $currentUser?->role !== 'Petugas'
            ) {
                return response()->json(['success' => false, 'message' => 'Laporan belum diverifikasi'], 403);
            }

            return response()->json([
                'success' => true,
                'data' => [
                    'id' => 'found_'.$item->id_laporan_penemuan,
                    'id_asli' => $item->id_laporan_penemuan,
                    'id_pencocokan' => DB::table('pencocokan_barang')
                        ->where('id_laporan_penemuan', $item->id_laporan_penemuan)
                        ->where('status_pencocokan', 'Cocok')
                        ->value('id_pencocokan'),
                    'jenis' => 'penemuan',
                    'nama_barang' => $item->nama_barang,
                    'kategori' => $item->kategori ? $item->kategori->nama_kategori : null,
                    'id_kategori' => $item->id_kategori,
                    'lokasi' => $item->lokasi ? $item->lokasi->nama_lokasi : null,
                    'gedung' => $item->lokasi ? $item->lokasi->gedung : null,
                    'id_lokasi' => $item->id_lokasi,
                    'waktu' => $item->waktu_ditemukan ? $item->waktu_ditemukan->toIso8601String() : null,
                    'kondisi_barang' => $item->kondisi_barang,
                    'ciri' => $item->ciri_terlihat,
                    'merek' => $item->merek,
                    'warna' => $item->warna,
                    'keterangan' => $item->keterangan_penemuan,
                    'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                    'status_laporan' => $item->status_laporan,
                    'jejak_linimasa' => $item->jejak->sortBy('waktu_catat')->values()->map(function ($j) {
                        return [
                            'id_jejak' => $j->id_jejak,
                            'aktivitas' => $j->aktivitas_status,
                            'waktu' => $j->waktu_catat ? $j->waktu_catat->toIso8601String() : null,
                            'lokasi' => $j->lokasiPenyimpanan ? $j->lokasiPenyimpanan->nama_lokasi : null,
                            'keterangan' => $j->keterangan_jejak,
                            'petugas' => $j->petugas ? $j->petugas->nama : null,
                        ];
                    }),
                ],
            ]);
        } elseif ($jenis === 'kehilangan') {
            $item = LaporanKehilangan::with(['kategori', 'lokasi', 'pengguna'])->find($id);

            if (! $item) {
                return response()->json(['success' => false, 'message' => 'Laporan kehilangan tidak ditemukan'], 404);
            }
            if (
                $currentUser?->id_pengguna !== $item->id_pengguna
                && $currentUser?->role !== 'Petugas'
            ) {
                return response()->json(['success' => false, 'message' => 'Laporan kehilangan hanya dapat dilihat pemilik dan petugas'], 403);
            }

            return response()->json([
                'success' => true,
                'data' => [
                    'id' => 'lost_'.$item->id_laporan_kehilangan,
                    'id_asli' => $item->id_laporan_kehilangan,
                    'jenis' => 'kehilangan',
                    'nama_barang' => $item->nama_barang,
                    'kategori' => $item->kategori ? $item->kategori->nama_kategori : null,
                    'id_kategori' => $item->id_kategori,
                    'lokasi' => $item->lokasi ? $item->lokasi->nama_lokasi : null,
                    'gedung' => $item->lokasi ? $item->lokasi->gedung : null,
                    'id_lokasi' => $item->id_lokasi,
                    'waktu' => $item->waktu_kehilangan ? $item->waktu_kehilangan->toIso8601String() : null,
                    'ciri' => ($currentUser?->id_pengguna === $item->id_pengguna || $currentUser?->role === 'Petugas') ? $item->ciri_khusus : null,
                    'merek' => $item->merek,
                    'warna' => $item->warna,
                    'keterangan' => $item->keterangan,
                    'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                    'status_laporan' => $item->status_laporan,
                ],
            ]);
        }

        return response()->json(['success' => false, 'message' => 'Jenis laporan tidak valid'], 400);
    }

    /**
     * Mengambil daftar master kategori
     * GET /api/kategori
     */
    public function getKategori()
    {
        $kategori = Kategori::all();

        return response()->json([
            'success' => true,
            'data' => $kategori,
        ]);
    }

    /**
     * Mengambil daftar master lokasi kampus
     * GET /api/lokasi
     */
    public function getLokasi()
    {
        $lokasi = Lokasi::all();

        return response()->json([
            'success' => true,
            'data' => $lokasi,
        ]);
    }

    /**
     * Mengambil statistik ringkas untuk banner beranda mobile
     * GET /api/statistik
     */
    public function getStatistik(): JsonResponse
    {
        $totalHilang = LaporanKehilangan::count();
        $totalTemuan = LaporanPenemuan::count();
        $totalKembali = DB::table('pengembalian_barang')
            ->where('status_pengembalian', 'Selesai')
            ->count();

        $tingkatKembali = $totalHilang > 0
            ? round(min(100, ($totalKembali / $totalHilang) * 100), 1)
            : 0;

        return response()->json([
            'success' => true,
            'data' => [
                'total_kehilangan' => $totalHilang,
                'total_temuan' => $totalTemuan,
                'total_kembali' => $totalKembali,
                'tingkat_kembali_persen' => $tingkatKembali,
                'total_posko' => Lokasi::count(),
            ],
        ]);
    }

    public function analyzeStatistik(Request $request): JsonResponse
    {
        $currentUser = $request->user('sanctum');
        if ($currentUser?->role !== 'Petugas') {
            return response()->json(['success' => false, 'message' => 'Aksi ini hanya dapat dilakukan oleh Petugas'], 403);
        }

        $validator = Validator::make($request->query(), [
            'tanggal_mulai' => 'required|date',
            'tanggal_selesai' => 'required|date|after_or_equal:tanggal_mulai',
            'id_kategori' => 'nullable|integer|exists:kategori,id_kategori',
        ]);
        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Filter statistik tidak valid', 'errors' => $validator->errors()], 422);
        }

        $start = Carbon::parse($request->query('tanggal_mulai'))->startOfDay();
        $end = Carbon::parse($request->query('tanggal_selesai'))->endOfDay();
        if ($start->diffInDays($end) > 366) {
            return response()->json(['success' => false, 'message' => 'Periode maksimal 366 hari'], 422);
        }
        $categoryId = $request->query('id_kategori');

        $lostQuery = DB::table('laporan_kehilangan')->whereBetween('waktu_kehilangan', [$start, $end]);
        $foundQuery = DB::table('laporan_penemuan')->whereBetween('waktu_ditemukan', [$start, $end]);
        if ($categoryId) {
            $lostQuery->where('id_kategori', $categoryId);
            $foundQuery->where('id_kategori', $categoryId);
        }
        $totalLost = (clone $lostQuery)->count();
        $totalFound = (clone $foundQuery)->count();
        $matchingQuery = DB::table('pencocokan_barang')
            ->join('laporan_kehilangan', 'pencocokan_barang.id_laporan_kehilangan', '=', 'laporan_kehilangan.id_laporan_kehilangan')
            ->whereBetween('pencocokan_barang.tanggal_pencocokan', [$start, $end]);
        $claimQuery = DB::table('klaim_barang')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_kehilangan', 'pencocokan_barang.id_laporan_kehilangan', '=', 'laporan_kehilangan.id_laporan_kehilangan')
            ->whereBetween('klaim_barang.waktu_klaim', [$start, $end]);
        if ($categoryId) {
            $matchingQuery->where('laporan_kehilangan.id_kategori', $categoryId);
            $claimQuery->where('laporan_kehilangan.id_kategori', $categoryId);
        }
        $totalMatches = (clone $matchingQuery)->count();
        $totalClaims = (clone $claimQuery)->count();
        $statusTotals = [];
        foreach ([(clone $lostQuery), (clone $foundQuery)] as $reportQuery) {
            foreach ($reportQuery->select('status_laporan')->selectRaw('COUNT(*) as total')->groupBy('status_laporan')->get() as $statusRow) {
                $statusTotals[$statusRow->status_laporan] = ($statusTotals[$statusRow->status_laporan] ?? 0) + (int) $statusRow->total;
            }
        }

        $daily = [];
        for ($day = $start->copy()->startOfDay(); $day->lte($end); $day->addDay()) {
            $key = $day->toDateString();
            $daily[$key] = ['tanggal' => $key, 'kehilangan' => 0, 'penemuan' => 0, 'pengembalian' => 0];
        }
        foreach ((clone $lostQuery)->selectRaw('DATE(waktu_kehilangan) as tanggal, COUNT(*) as total')->groupByRaw('DATE(waktu_kehilangan)')->get() as $row) {
            if (isset($daily[$row->tanggal])) {
                $daily[$row->tanggal]['kehilangan'] = (int) $row->total;
            }
        }
        foreach ((clone $foundQuery)->selectRaw('DATE(waktu_ditemukan) as tanggal, COUNT(*) as total')->groupByRaw('DATE(waktu_ditemukan)')->get() as $row) {
            if (isset($daily[$row->tanggal])) {
                $daily[$row->tanggal]['penemuan'] = (int) $row->total;
            }
        }
        $returnQuery = DB::table('pengembalian_barang')
            ->join('verifikasi_kepemilikan', 'pengembalian_barang.id_verifikasi', '=', 'verifikasi_kepemilikan.id_verifikasi')
            ->join('klaim_barang', 'verifikasi_kepemilikan.id_klaim', '=', 'klaim_barang.id_klaim')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_kehilangan', 'pencocokan_barang.id_laporan_kehilangan', '=', 'laporan_kehilangan.id_laporan_kehilangan')
            ->where('pengembalian_barang.status_pengembalian', 'Selesai')
            ->whereBetween('pengembalian_barang.waktu_pengembalian', [$start, $end]);
        if ($categoryId) {
            $returnQuery->where('laporan_kehilangan.id_kategori', $categoryId);
        }
        foreach ($returnQuery->selectRaw('DATE(pengembalian_barang.waktu_pengembalian) as tanggal, COUNT(*) as total')->groupByRaw('DATE(pengembalian_barang.waktu_pengembalian)')->get() as $row) {
            if (isset($daily[$row->tanggal])) {
                $daily[$row->tanggal]['pengembalian'] = (int) $row->total;
            }
        }

        $locationTotals = [];
        foreach ([['laporan_kehilangan', 'waktu_kehilangan'], ['laporan_penemuan', 'waktu_ditemukan']] as [$table, $timeColumn]) {
            $locationQuery = DB::table($table)
                ->join('lokasi', 'lokasi.id_lokasi', '=', $table.'.id_lokasi')
                ->whereBetween($table.'.'.$timeColumn, [$start, $end])
                ->select('lokasi.id_lokasi', 'lokasi.nama_lokasi', 'lokasi.gedung')
                ->selectRaw('COUNT(*) as total')
                ->groupBy('lokasi.id_lokasi', 'lokasi.nama_lokasi', 'lokasi.gedung');
            if ($categoryId) {
                $locationQuery->where($table.'.id_kategori', $categoryId);
            }
            foreach ($locationQuery->get() as $row) {
                $id = (int) $row->id_lokasi;
                $locationTotals[$id] ??= [
                    'id_lokasi' => $id,
                    'nama_lokasi' => $row->nama_lokasi,
                    'gedung' => $row->gedung,
                    'jumlah_laporan' => 0,
                ];
                $locationTotals[$id]['jumlah_laporan'] += (int) $row->total;
            }
        }
        $hotspots = collect(array_values($locationTotals))
            ->sortByDesc('jumlah_laporan')
            ->take(5)
            ->values();

        $returned = (clone $returnQuery)->count();
        $returnRate = $totalLost > 0 ? round(min(100, ($returned / $totalLost) * 100), 1) : 0;
        $recommendations = [];
        if ($hotspots->isNotEmpty()) {
            $top = $hotspots->first();
            $recommendations[] = 'Tingkatkan patroli dan pengawasan di '.$top['nama_lokasi'].' ('.$top['gedung'].') karena memiliki laporan terbanyak.';
        }
        if ($returnRate < 30 && $totalLost > 0) {
            $recommendations[] = 'Percepat pencocokan laporan kehilangan dan temuan serta tindak lanjut klaim.';
        } elseif ($returnRate >= 30) {
            $recommendations[] = 'Pertahankan koordinasi pos petugas dan pelapor agar proses pengembalian tetap cepat.';
        }
        if ($recommendations === []) {
            $recommendations[] = 'Belum ada cukup data pada periode ini. Evaluasi kembali setelah laporan bertambah.';
        }

        return response()->json([
            'success' => true,
            'data' => [
                'tanggal_mulai' => $start->toDateString(),
                'tanggal_selesai' => $end->toDateString(),
                'total_kehilangan' => $totalLost,
                'total_temuan' => $totalFound,
                'total_laporan' => $totalLost + $totalFound,
                'total_pencocokan' => $totalMatches,
                'total_klaim' => $totalClaims,
                'status_laporan' => $statusTotals,
                'total_pengembalian' => $returned,
                'tingkat_kembali_persen' => $returnRate,
                'tren_harian' => array_values($daily),
                'lokasi_rawan' => $hotspots,
                'rekomendasi' => $recommendations,
            ],
        ]);
    }

    /**
     * Menampilkan daftar laporan (hilang & temu) milik user yang sedang login
     */
    public function myReports(Request $request)
    {
        $user = $request->user();
        if (! $user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }

        // Ambil laporan kehilangan
        $lostItems = DB::table('laporan_kehilangan')
            ->join('kategori', 'laporan_kehilangan.id_kategori', '=', 'kategori.id_kategori')
            ->join('lokasi', 'laporan_kehilangan.id_lokasi', '=', 'lokasi.id_lokasi')
            ->where('id_pengguna', $user->id_pengguna)
            ->select('laporan_kehilangan.*', 'kategori.nama_kategori as kategori', 'lokasi.nama_lokasi as lokasi', 'lokasi.gedung')
            ->orderByDesc('waktu_kehilangan')
            ->get();

        // Ambil laporan penemuan
        $foundItems = DB::table('laporan_penemuan')
            ->join('kategori', 'laporan_penemuan.id_kategori', '=', 'kategori.id_kategori')
            ->join('lokasi', 'laporan_penemuan.id_lokasi', '=', 'lokasi.id_lokasi')
            ->where('id_pengguna', $user->id_pengguna)
            ->select('laporan_penemuan.*', 'kategori.nama_kategori as kategori', 'lokasi.nama_lokasi as lokasi', 'lokasi.gedung')
            ->orderByDesc('waktu_ditemukan')
            ->get();

        // Format data gabungan
        $formattedData = collect([]);

        foreach ($foundItems as $item) {
            $formattedData->push([
                'id' => 'found_'.$item->id_laporan_penemuan,
                'id_asli' => $item->id_laporan_penemuan,
                'jenis' => 'penemuan',
                'nama_barang' => $item->nama_barang,
                'kategori' => $item->kategori,
                'lokasi' => $item->lokasi,
                'gedung' => $item->gedung,
                'waktu' => $item->waktu_ditemukan,
                'status_laporan' => $item->status_laporan,
                'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                'storage_label' => $item->lokasi,
            ]);
        }

        foreach ($lostItems as $item) {
            $formattedData->push([
                'id' => 'lost_'.$item->id_laporan_kehilangan,
                'id_asli' => $item->id_laporan_kehilangan,
                'jenis' => 'kehilangan',
                'nama_barang' => $item->nama_barang,
                'kategori' => $item->kategori,
                'lokasi' => $item->lokasi,
                'gedung' => $item->gedung,
                'waktu' => $item->waktu_kehilangan,
                'status_laporan' => $item->status_laporan,
                'foto_url' => $item->foto ? asset('storage/'.$item->foto) : null,
                'storage_label' => 'Dalam Pencarian',
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Laporan milik saya berhasil diambil',
            'data' => $formattedData->sortByDesc('waktu')->values()->all(),
        ]);
    }
}
