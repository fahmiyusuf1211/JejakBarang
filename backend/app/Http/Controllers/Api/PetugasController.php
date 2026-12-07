<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\JejakBarang;
use App\Models\LaporanKehilangan;
use App\Models\LaporanPenemuan;
use App\Models\Notifikasi;
use App\Models\PencocokanBarang;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

/**
 * Aksi yang hanya boleh dilakukan Petugas (Admin/Satpam):
 * verifikasi laporan, melihat kandidat pencocokan, dan menyetujui pencocokan.
 */
class PetugasController extends Controller
{
    /**
     * Tolak request jika pengguna bukan Petugas.
     */
    private function tolakJikaBukanPetugas(Request $request)
    {
        $user = $request->user();
        if (!$user || $user->role !== 'Petugas') {
            return response()->json([
                'success' => false,
                'message' => 'Aksi ini hanya dapat dilakukan oleh Petugas',
            ], 403);
        }
        return null;
    }

    /**
     * Verifikasi atau tolak sebuah laporan (status awal harus "Menunggu").
     * PATCH /api/laporan/{jenis}/{id}/status
     */
    public function updateStatus(Request $request, $jenis, $id)
    {
        if ($tolak = $this->tolakJikaBukanPetugas($request)) {
            return $tolak;
        }

        $validator = Validator::make($request->all(), [
            'status' => 'required|in:Terverifikasi,Ditolak',
            'catatan' => 'nullable|string|max:500',
        ], [
            'status.required' => 'Status baru wajib diisi',
            'status.in' => 'Status harus Terverifikasi atau Ditolak',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        if ($jenis === 'penemuan') {
            $laporan = LaporanPenemuan::find($id);
        } elseif ($jenis === 'kehilangan') {
            $laporan = LaporanKehilangan::find($id);
        } else {
            return response()->json(['success' => false, 'message' => 'Jenis laporan tidak valid'], 400);
        }

        if (!$laporan) {
            return response()->json(['success' => false, 'message' => 'Laporan tidak ditemukan'], 404);
        }

        if ($laporan->status_laporan !== 'Menunggu') {
            return response()->json([
                'success' => false,
                'message' => "Laporan sudah berstatus '{$laporan->status_laporan}' dan tidak dapat diverifikasi lagi",
            ], 422);
        }

        $status = $request->input('status');
        $catatan = $request->input('catatan');
        $diterima = $status === 'Terverifikasi';
        $petugas = $request->user();

        DB::transaction(function () use ($laporan, $jenis, $status, $catatan, $diterima, $petugas) {
            $laporan->status_laporan = $status;
            $laporan->save();

            // Audit trail hanya ada untuk barang temuan (tabel jejak_barang)
            if ($jenis === 'penemuan') {
                JejakBarang::create([
                    'id_laporan_penemuan' => $laporan->id_laporan_penemuan,
                    'id_petugas' => $petugas->id_pengguna,
                    'id_lokasi_penyimpanan' => $laporan->id_lokasi,
                    'waktu_catat' => now(),
                    'aktivitas_status' => $diterima ? 'Laporan diverifikasi petugas' : 'Laporan ditolak petugas',
                    'keterangan_jejak' => $catatan ?: ($diterima
                        ? 'Laporan temuan telah diverifikasi oleh ' . $petugas->nama
                        : 'Laporan temuan ditolak oleh ' . $petugas->nama),
                ]);
            }

            Notifikasi::create([
                'id_pengguna' => $laporan->id_pengguna,
                'jenis_notifikasi' => 'Verifikasi',
                'pesan_notifikasi' => $diterima
                    ? "Laporan '{$laporan->nama_barang}' telah diverifikasi petugas."
                    : "Laporan '{$laporan->nama_barang}' ditolak petugas." . ($catatan ? " Catatan: {$catatan}" : ''),
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);
        });

        return response()->json([
            'success' => true,
            'message' => $diterima ? 'Laporan berhasil diverifikasi' : 'Laporan berhasil ditolak',
            'data' => ['status_laporan' => $status],
        ]);
    }

    /**
     * Daftar laporan kehilangan yang berpotensi cocok dengan sebuah barang temuan,
     * diurutkan dari skor kemiripan tertinggi.
     * GET /api/laporan/penemuan/{id}/kandidat
     */
    public function kandidat(Request $request, $id)
    {
        if ($tolak = $this->tolakJikaBukanPetugas($request)) {
            return $tolak;
        }

        $penemuan = LaporanPenemuan::find($id);
        if (!$penemuan) {
            return response()->json(['success' => false, 'message' => 'Laporan penemuan tidak ditemukan'], 404);
        }

        // Laporan kehilangan yang sudah pernah dicocokkan tidak ditawarkan lagi
        $sudahDicocokkan = PencocokanBarang::pluck('id_laporan_kehilangan');

        $daftar = LaporanKehilangan::with(['kategori', 'lokasi', 'pengguna'])
            ->whereIn('status_laporan', ['Menunggu', 'Terverifikasi'])
            ->whereNotIn('id_laporan_kehilangan', $sudahDicocokkan)
            ->get()
            ->map(function ($k) use ($penemuan) {
                return [
                    'id_asli' => $k->id_laporan_kehilangan,
                    'nama_barang' => $k->nama_barang,
                    'kategori' => $k->kategori ? $k->kategori->nama_kategori : null,
                    'warna' => $k->warna,
                    'merek' => $k->merek,
                    'ciri' => $k->ciri_khusus,
                    'lokasi' => $k->lokasi ? $k->lokasi->nama_lokasi : null,
                    'waktu' => $k->waktu_kehilangan ? $k->waktu_kehilangan->toIso8601String() : null,
                    'status_laporan' => $k->status_laporan,
                    'pelapor' => $k->pengguna ? $k->pengguna->nama : null,
                    'skor_kemiripan' => $this->hitungSkor($penemuan, $k),
                ];
            })
            ->sortByDesc('skor_kemiripan')
            ->values()
            ->take(20);

        return response()->json([
            'success' => true,
            'data' => $daftar,
        ]);
    }

    /**
     * Petugas menyetujui pencocokan antara barang temuan dan laporan kehilangan.
     * POST /api/pencocokan
     */
    public function setujuiPencocokan(Request $request)
    {
        if ($tolak = $this->tolakJikaBukanPetugas($request)) {
            return $tolak;
        }

        $validator = Validator::make($request->all(), [
            'id_laporan_penemuan' => 'required|integer|exists:laporan_penemuan,id_laporan_penemuan',
            'id_laporan_kehilangan' => 'required|integer|exists:laporan_kehilangan,id_laporan_kehilangan',
        ], [
            'id_laporan_penemuan.exists' => 'Laporan penemuan tidak ditemukan',
            'id_laporan_kehilangan.exists' => 'Laporan kehilangan tidak ditemukan',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        $penemuan = LaporanPenemuan::findOrFail($request->id_laporan_penemuan);
        $kehilangan = LaporanKehilangan::findOrFail($request->id_laporan_kehilangan);

        if ($penemuan->status_laporan !== 'Terverifikasi') {
            return response()->json([
                'success' => false,
                'message' => 'Verifikasi laporan temuan terlebih dahulu sebelum mencocokkan',
            ], 422);
        }

        if (!in_array($kehilangan->status_laporan, ['Menunggu', 'Terverifikasi'])) {
            return response()->json([
                'success' => false,
                'message' => "Laporan kehilangan berstatus '{$kehilangan->status_laporan}' dan tidak dapat dicocokkan",
            ], 422);
        }

        $sudahAda = PencocokanBarang::where('id_laporan_penemuan', $penemuan->id_laporan_penemuan)
            ->orWhere('id_laporan_kehilangan', $kehilangan->id_laporan_kehilangan)
            ->exists();
        if ($sudahAda) {
            return response()->json([
                'success' => false,
                'message' => 'Salah satu laporan ini sudah pernah dicocokkan',
            ], 422);
        }

        $petugas = $request->user();
        $skor = $this->hitungSkor($penemuan, $kehilangan);

        $pencocokan = DB::transaction(function () use ($penemuan, $kehilangan, $petugas, $skor) {
            $pencocokan = PencocokanBarang::create([
                'id_laporan_kehilangan' => $kehilangan->id_laporan_kehilangan,
                'id_laporan_penemuan' => $penemuan->id_laporan_penemuan,
                'id_petugas' => $petugas->id_pengguna,
                'skor_kemiripan' => $skor,
                'tanggal_pencocokan' => now(),
                'status_pencocokan' => 'Cocok',
            ]);

            $penemuan->status_laporan = 'Cocok';
            $penemuan->save();
            $kehilangan->status_laporan = 'Cocok';
            $kehilangan->save();

            JejakBarang::create([
                'id_laporan_penemuan' => $penemuan->id_laporan_penemuan,
                'id_petugas' => $petugas->id_pengguna,
                'id_lokasi_penyimpanan' => $penemuan->id_lokasi,
                'waktu_catat' => now(),
                'aktivitas_status' => 'Dicocokkan dengan laporan kehilangan',
                'keterangan_jejak' => "Dicocokkan dengan laporan kehilangan '{$kehilangan->nama_barang}' (kemiripan {$skor}%)",
            ]);

            Notifikasi::create([
                'id_pengguna' => $kehilangan->id_pengguna,
                'jenis_notifikasi' => 'Pencocokan',
                'pesan_notifikasi' => "Kabar baik! Laporan kehilangan '{$kehilangan->nama_barang}' cocok dengan barang temuan. Silakan ajukan klaim.",
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            Notifikasi::create([
                'id_pengguna' => $penemuan->id_pengguna,
                'jenis_notifikasi' => 'Pencocokan',
                'pesan_notifikasi' => "Barang temuan '{$penemuan->nama_barang}' yang kamu laporkan telah dicocokkan dengan pemiliknya.",
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            return $pencocokan;
        });

        return response()->json([
            'success' => true,
            'message' => 'Pencocokan berhasil disetujui',
            'data' => [
                'id_pencocokan' => $pencocokan->id_pencocokan,
                'skor_kemiripan' => $skor,
            ],
        ], 201);
    }

    /**
     * Skor kemiripan 0-100: kategori (40) + warna (20) + merek (20) + kemiripan nama (20).
     * Hanya perkiraan awal untuk membantu petugas; keputusan akhir tetap di tangan petugas.
     */
    private function hitungSkor(LaporanPenemuan $penemuan, LaporanKehilangan $kehilangan): float
    {
        $skor = 0;

        if ((int) $penemuan->id_kategori === (int) $kehilangan->id_kategori) {
            $skor += 40;
        }

        $warnaA = mb_strtolower(trim((string) $penemuan->warna));
        $warnaB = mb_strtolower(trim((string) $kehilangan->warna));
        if ($warnaA !== '' && $warnaB !== '' && $warnaB !== '-' && $warnaA === $warnaB) {
            $skor += 20;
        }

        $merekA = mb_strtolower(trim((string) $penemuan->merek));
        $merekB = mb_strtolower(trim((string) $kehilangan->merek));
        if ($merekA !== '' && $merekB !== '' && $merekA === $merekB) {
            $skor += 20;
        }

        similar_text(
            mb_strtolower((string) $penemuan->nama_barang),
            mb_strtolower((string) $kehilangan->nama_barang),
            $persenNama
        );
        $skor += $persenNama * 0.2;

        return round(min($skor, 100), 2);
    }
}
