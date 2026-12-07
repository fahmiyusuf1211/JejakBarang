<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\JejakBarang;
use App\Models\Notifikasi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class AdminWorkflowController extends Controller
{
    private function authorizePetugas(Request $request): ?JsonResponse
    {
        if ($request->user()?->role !== 'Petugas') {
            return response()->json(['success' => false, 'message' => 'Aksi ini hanya dapat dilakukan oleh Petugas'], 403);
        }

        return null;
    }

    public function claims(Request $request): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $claims = DB::table('klaim_barang')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
            ->join('laporan_kehilangan', 'pencocokan_barang.id_laporan_kehilangan', '=', 'laporan_kehilangan.id_laporan_kehilangan')
            ->join('kategori', 'laporan_penemuan.id_kategori', '=', 'kategori.id_kategori')
            ->join('lokasi', 'laporan_penemuan.id_lokasi', '=', 'lokasi.id_lokasi')
            ->join('pengguna as pengklaim', 'klaim_barang.id_pengklaim', '=', 'pengklaim.id_pengguna')
            ->where('klaim_barang.status_klaim', 'Menunggu')
            ->select(
                'klaim_barang.id_klaim',
                'klaim_barang.waktu_klaim',
                'klaim_barang.rincian_ciri_khusus',
                'klaim_barang.keterangan_klaim',
                'klaim_barang.bukti_kepemilikan',
                'laporan_penemuan.nama_barang',
                'laporan_penemuan.foto',
                'laporan_penemuan.warna as warna_barang',
                'laporan_penemuan.merek as merek_barang',
                'laporan_penemuan.kondisi_barang',
                'laporan_penemuan.ciri_terlihat',
                'kategori.nama_kategori',
                'lokasi.nama_lokasi',
                'lokasi.gedung',
                'laporan_kehilangan.nama_barang as nama_barang_hilang',
                'laporan_kehilangan.warna as warna_barang_hilang',
                'laporan_kehilangan.merek as merek_barang_hilang',
                'laporan_kehilangan.ciri_khusus',
                'pengklaim.nama as nama_pengklaim',
                'pengklaim.email as email_pengklaim'
            )
            ->orderBy('klaim_barang.waktu_klaim')
            ->get();

        $claims->transform(function ($claim) {
            $claim->foto = $claim->foto ? asset('storage/'.$claim->foto) : null;
            $claim->bukti_kepemilikan = $claim->bukti_kepemilikan
                ? asset('storage/'.$claim->bukti_kepemilikan)
                : null;

            return $claim;
        });

        return response()->json(['success' => true, 'data' => $claims]);
    }

    public function pendingReports(Request $request): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $lost = DB::table('laporan_kehilangan')
            ->join('kategori', 'laporan_kehilangan.id_kategori', '=', 'kategori.id_kategori')
            ->join('lokasi', 'laporan_kehilangan.id_lokasi', '=', 'lokasi.id_lokasi')
            ->join('pengguna', 'laporan_kehilangan.id_pengguna', '=', 'pengguna.id_pengguna')
            ->where('laporan_kehilangan.status_laporan', 'Menunggu')
            ->select(
                'laporan_kehilangan.id_laporan_kehilangan as id_asli',
                'laporan_kehilangan.nama_barang',
                'laporan_kehilangan.warna',
                'laporan_kehilangan.merek',
                'laporan_kehilangan.ciri_khusus as ciri',
                'laporan_kehilangan.keterangan',
                'laporan_kehilangan.waktu_kehilangan as waktu',
                'laporan_kehilangan.foto',
                'kategori.nama_kategori as kategori',
                'lokasi.nama_lokasi as lokasi',
                'lokasi.gedung',
                'pengguna.nama as nama_pelapor',
                'pengguna.email as email_pelapor'
            )
            ->get()
            ->map(function ($item) {
                $item->jenis = 'kehilangan';
                $item->foto_url = $item->foto ? asset('storage/'.$item->foto) : null;
                unset($item->foto);

                return $item;
            });

        $found = DB::table('laporan_penemuan')
            ->join('kategori', 'laporan_penemuan.id_kategori', '=', 'kategori.id_kategori')
            ->join('lokasi', 'laporan_penemuan.id_lokasi', '=', 'lokasi.id_lokasi')
            ->join('pengguna', 'laporan_penemuan.id_pengguna', '=', 'pengguna.id_pengguna')
            ->where('laporan_penemuan.status_laporan', 'Menunggu')
            ->select(
                'laporan_penemuan.id_laporan_penemuan as id_asli',
                'laporan_penemuan.nama_barang',
                'laporan_penemuan.warna',
                'laporan_penemuan.merek',
                'laporan_penemuan.ciri_terlihat as ciri',
                'laporan_penemuan.keterangan_penemuan as keterangan',
                'laporan_penemuan.waktu_ditemukan as waktu',
                'laporan_penemuan.kondisi_barang',
                'laporan_penemuan.foto',
                'kategori.nama_kategori as kategori',
                'lokasi.nama_lokasi as lokasi',
                'lokasi.gedung',
                'pengguna.nama as nama_pelapor',
                'pengguna.email as email_pelapor'
            )
            ->get()
            ->map(function ($item) {
                $item->jenis = 'penemuan';
                $item->foto_url = $item->foto ? asset('storage/'.$item->foto) : null;
                unset($item->foto);

                return $item;
            });

        return response()->json([
            'success' => true,
            'data' => $lost->concat($found)->sortByDesc('waktu')->values(),
        ]);
    }

    public function verifyClaim(Request $request, int $id): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $validator = Validator::make($request->all(), [
            'hasil_verifikasi' => 'required|in:Terverifikasi,Ditolak',
            'catatan_verifikasi' => 'nullable|string|max:1000',
        ]);
        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Validasi gagal', 'errors' => $validator->errors()], 422);
        }

        $claim = DB::table('klaim_barang')->where('id_klaim', $id)->first();
        if (! $claim) {
            return response()->json(['success' => false, 'message' => 'Klaim tidak ditemukan'], 404);
        }
        if ($claim->status_klaim !== 'Menunggu') {
            return response()->json(['success' => false, 'message' => 'Klaim sudah pernah diproses'], 422);
        }

        $petugas = $request->user();
        $approved = $request->hasil_verifikasi === 'Terverifikasi';
        $verificationId = DB::transaction(function () use ($request, $claim, $petugas, $approved) {
            $id = DB::table('verifikasi_kepemilikan')->insertGetId([
                'id_klaim' => $claim->id_klaim,
                'id_petugas' => $petugas->id_pengguna,
                'tanggal_verifikasi' => now(),
                'hasil_verifikasi' => $request->hasil_verifikasi,
                'catatan_verifikasi' => $request->catatan_verifikasi,
            ]);
            DB::table('klaim_barang')->where('id_klaim', $claim->id_klaim)
                ->update(['status_klaim' => $approved ? 'Diterima' : 'Ditolak']);
            $match = DB::table('pencocokan_barang')
                ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
                ->where('pencocokan_barang.id_pencocokan', $claim->id_pencocokan)
                ->select('pencocokan_barang.id_laporan_penemuan', 'laporan_penemuan.id_lokasi')
                ->first();
            if ($match) {
                if (! $approved) {
                    DB::table('laporan_penemuan')
                        ->where('id_laporan_penemuan', $match->id_laporan_penemuan)
                        ->where('status_laporan', 'Sedang Diklaim')
                        ->update(['status_laporan' => 'Cocok']);
                }
                JejakBarang::create([
                    'id_laporan_penemuan' => $match->id_laporan_penemuan,
                    'id_petugas' => $petugas->id_pengguna,
                    'id_lokasi_penyimpanan' => $match->id_lokasi,
                    'waktu_catat' => now(),
                    'aktivitas_status' => $approved ? 'Klaim kepemilikan diverifikasi' : 'Klaim kepemilikan ditolak',
                    'keterangan_jejak' => $request->catatan_verifikasi ?: ($approved
                        ? 'Petugas menerima klaim setelah memeriksa bukti dan ciri khusus.'
                        : 'Petugas menolak klaim setelah memeriksa bukti dan ciri khusus.'),
                ]);
            }
            Notifikasi::create([
                'id_pengguna' => $claim->id_pengklaim,
                'jenis_notifikasi' => 'Klaim',
                'pesan_notifikasi' => $approved
                    ? 'Klaim kepemilikan Anda diterima. Silakan koordinasikan pengambilan barang dengan petugas.'
                    : 'Klaim kepemilikan Anda ditolak.'.($request->catatan_verifikasi ? ' Catatan: '.$request->catatan_verifikasi : ''),
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            return $id;
        });

        return response()->json([
            'success' => true,
            'message' => $approved ? 'Klaim disetujui dan siap diserahterimakan' : 'Klaim ditolak',
            'data' => ['id_verifikasi' => $verificationId],
        ]);
    }

    public function pendingReturns(Request $request): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $items = DB::table('verifikasi_kepemilikan')
            ->join('klaim_barang', 'verifikasi_kepemilikan.id_klaim', '=', 'klaim_barang.id_klaim')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
            ->join('pengguna', 'klaim_barang.id_pengklaim', '=', 'pengguna.id_pengguna')
            ->whereIn('verifikasi_kepemilikan.hasil_verifikasi', ['Terverifikasi', 'Diterima'])
            ->whereNotExists(function ($query) {
                $query->selectRaw('1')
                    ->from('verifikasi_kepemilikan as verifikasi_lebih_baru')
                    ->whereColumn('verifikasi_lebih_baru.id_klaim', 'klaim_barang.id_klaim')
                    ->whereColumn('verifikasi_lebih_baru.id_verifikasi', '>', 'verifikasi_kepemilikan.id_verifikasi');
            })
            ->whereNotExists(function ($query) {
                $query->selectRaw('1')
                    ->from('pengembalian_barang as pengembalian_tercatat')
                    ->join('verifikasi_kepemilikan as verifikasi_tercatat', 'pengembalian_tercatat.id_verifikasi', '=', 'verifikasi_tercatat.id_verifikasi')
                    ->whereColumn('verifikasi_tercatat.id_klaim', 'klaim_barang.id_klaim');
            })
            ->select(
                'verifikasi_kepemilikan.id_verifikasi',
                'klaim_barang.id_klaim',
                'laporan_penemuan.id_laporan_penemuan',
                'laporan_penemuan.nama_barang',
                'pengguna.nama as nama_pemilik'
            )
            ->orderBy('verifikasi_kepemilikan.tanggal_verifikasi')
            ->get();

        return response()->json(['success' => true, 'data' => $items]);
    }

    public function returnHistory(Request $request): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $items = DB::table('pengembalian_barang')
            ->join('verifikasi_kepemilikan', 'pengembalian_barang.id_verifikasi', '=', 'verifikasi_kepemilikan.id_verifikasi')
            ->join('klaim_barang', 'verifikasi_kepemilikan.id_klaim', '=', 'klaim_barang.id_klaim')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
            ->join('pengguna as penerima', 'pengembalian_barang.id_pemilik_penerima', '=', 'penerima.id_pengguna')
            ->join('pengguna as petugas', 'pengembalian_barang.id_petugas_penyerah', '=', 'petugas.id_pengguna')
            ->select(
                'pengembalian_barang.id_pengembalian',
                'pengembalian_barang.waktu_pengembalian',
                'pengembalian_barang.kondisi_akhir',
                'pengembalian_barang.bukti_serah_terima',
                'pengembalian_barang.status_pengembalian',
                'laporan_penemuan.nama_barang',
                'penerima.nama as nama_pemilik',
                'petugas.nama as nama_petugas'
            )
            ->orderByDesc('pengembalian_barang.waktu_pengembalian')
            ->get()
            ->map(function ($item) {
                $item->bukti_serah_terima = $item->bukti_serah_terima
                    ? asset('storage/'.$item->bukti_serah_terima)
                    : null;

                return $item;
            });

        return response()->json(['success' => true, 'data' => $items]);
    }

    public function returnItem(Request $request): JsonResponse
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        $validator = Validator::make($request->all(), [
            'id_verifikasi' => 'required|integer|exists:verifikasi_kepemilikan,id_verifikasi',
            'kondisi_akhir' => 'required|string|max:100',
            'identitas_terverifikasi' => 'accepted',
            'bukti_serah_terima' => 'required|image|max:5120',
        ]);
        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Validasi gagal', 'errors' => $validator->errors()], 422);
        }

        $verification = DB::table('verifikasi_kepemilikan')
            ->join('klaim_barang', 'verifikasi_kepemilikan.id_klaim', '=', 'klaim_barang.id_klaim')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->where('verifikasi_kepemilikan.id_verifikasi', $request->id_verifikasi)
            ->select(
                'verifikasi_kepemilikan.*',
                'klaim_barang.id_pengklaim',
                'klaim_barang.status_klaim',
                'pencocokan_barang.id_laporan_penemuan',
                'pencocokan_barang.id_laporan_kehilangan'
            )
            ->first();
        if (! $verification || ! in_array($verification->hasil_verifikasi, ['Terverifikasi', 'Diterima'], true)) {
            return response()->json(['success' => false, 'message' => 'Klaim belum disetujui untuk serah terima'], 422);
        }
        if (DB::table('pengembalian_barang')->where('id_verifikasi', $request->id_verifikasi)->exists()) {
            return response()->json(['success' => false, 'message' => 'Serah terima klaim ini sudah dicatat'], 422);
        }

        $petugas = $request->user();
        $proofPath = $request->file('bukti_serah_terima')->store('bukti_serah-terima', 'public');
        DB::transaction(function () use ($request, $verification, $petugas, $proofPath) {
            DB::table('pengembalian_barang')->insert([
                'id_verifikasi' => $verification->id_verifikasi,
                'id_petugas_penyerah' => $petugas->id_pengguna,
                'id_pemilik_penerima' => $verification->id_pengklaim,
                'waktu_pengembalian' => now(),
                'kondisi_akhir' => $request->kondisi_akhir,
                'bukti_serah_terima' => $proofPath,
                'status_pengembalian' => 'Selesai',
            ]);
            DB::table('klaim_barang')->where('id_klaim', $verification->id_klaim)
                ->update(['status_klaim' => 'Diterima']);
            DB::table('laporan_penemuan')
                ->where('id_laporan_penemuan', $verification->id_laporan_penemuan)
                ->update(['status_laporan' => 'Selesai']);
            DB::table('laporan_kehilangan')
                ->where('id_laporan_kehilangan', $verification->id_laporan_kehilangan)
                ->update(['status_laporan' => 'Selesai']);
            JejakBarang::create([
                'id_laporan_penemuan' => $verification->id_laporan_penemuan,
                'id_petugas' => $petugas->id_pengguna,
                'id_lokasi_penyimpanan' => DB::table('laporan_penemuan')
                    ->where('id_laporan_penemuan', $verification->id_laporan_penemuan)->value('id_lokasi'),
                'waktu_catat' => now(),
                'aktivitas_status' => 'Barang diserahkan kepada pemilik',
                'keterangan_jejak' => 'Serah terima selesai. Kondisi akhir: '.$request->kondisi_akhir,
            ]);
            Notifikasi::create([
                'id_pengguna' => $verification->id_pengklaim,
                'jenis_notifikasi' => 'Pengembalian',
                'pesan_notifikasi' => 'Serah terima barang telah dicatat oleh petugas. Laporan selesai.',
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);
        });

        return response()->json(['success' => true, 'message' => 'Serah terima berhasil dicatat']);
    }
}
