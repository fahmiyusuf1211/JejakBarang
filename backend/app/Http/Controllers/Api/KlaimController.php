<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\JejakBarang;
use App\Models\Notifikasi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class KlaimController extends Controller
{
    /**
     * Mengajukan klaim atas pencocokan barang
     */
    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'id_pencocokan' => 'required|integer|exists:pencocokan_barang,id_pencocokan',
            'rincian_ciri_khusus' => 'required|string|min:10',
            'keterangan_klaim' => 'nullable|string',
            'bukti_kepemilikan' => 'nullable|image|max:5120',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        $user = Auth::guard('sanctum')->user();
        if (! $user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }

        // Klaim hanya dapat diajukan oleh pemilik laporan kehilangan yang dipasangkan.
        $match = DB::table('pencocokan_barang')
            ->join('laporan_kehilangan', 'pencocokan_barang.id_laporan_kehilangan', '=', 'laporan_kehilangan.id_laporan_kehilangan')
            ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
            ->where('pencocokan_barang.id_pencocokan', $request->id_pencocokan)
            ->select(
                'pencocokan_barang.status_pencocokan',
                'pencocokan_barang.id_laporan_penemuan',
                'laporan_kehilangan.id_pengguna as id_pemilik',
                'laporan_penemuan.id_lokasi'
            )
            ->first();
        $pemilikLaporan = $match?->id_pemilik;
        if (! $match || $match->status_pencocokan !== 'Cocok') {
            return response()->json(['success' => false, 'message' => 'Barang ini belum memiliki pencocokan yang aktif untuk diklaim.'], 422);
        }
        if (! $pemilikLaporan || (int) $pemilikLaporan !== (int) $user->id_pengguna) {
            return response()->json([
                'success' => false,
                'message' => 'Klaim hanya dapat diajukan oleh pemilik laporan kehilangan yang cocok.',
            ], 403);
        }

        // Cek apakah sudah pernah klaim
        $hasActiveClaim = DB::table('klaim_barang')
            ->where('id_pencocokan', $request->id_pencocokan)
            ->whereIn('status_klaim', ['Menunggu', 'Diterima'])
            ->exists();

        if ($hasActiveClaim) {
            return response()->json([
                'success' => false,
                'message' => 'Anda sudah mengajukan klaim untuk barang ini.',
            ], 400);
        }

        $buktiPath = null;
        if ($request->hasFile('bukti_kepemilikan')) {
            $buktiPath = $request->file('bukti_kepemilikan')->store('bukti_klaim', 'public');
        }

        $petugasId = DB::table('pengguna')->where('role', 'Petugas')->value('id_pengguna');
        if (! $petugasId) {
            return response()->json(['success' => false, 'message' => 'Akun petugas belum tersedia untuk memproses klaim.'], 503);
        }

        $idKlaim = DB::transaction(function () use ($request, $user, $match, $buktiPath, $petugasId) {
            $id = DB::table('klaim_barang')->insertGetId([
                'id_pencocokan' => $request->id_pencocokan,
                'id_pengklaim' => $user->id_pengguna,
                'waktu_klaim' => now(),
                'rincian_ciri_khusus' => $request->rincian_ciri_khusus,
                'bukti_kepemilikan' => $buktiPath,
                'keterangan_klaim' => $request->keterangan_klaim,
                'status_klaim' => 'Menunggu',
            ]);
            DB::table('laporan_penemuan')
                ->where('id_laporan_penemuan', $match->id_laporan_penemuan)
                ->update(['status_laporan' => 'Sedang Diklaim']);
            JejakBarang::create([
                'id_laporan_penemuan' => $match->id_laporan_penemuan,
                'id_petugas' => $petugasId,
                'id_lokasi_penyimpanan' => $match->id_lokasi,
                'waktu_catat' => now(),
                'aktivitas_status' => 'Klaim kepemilikan diajukan',
                'keterangan_jejak' => 'Klaim baru diajukan dan menunggu verifikasi petugas.',
            ]);
            Notifikasi::create([
                'id_pengguna' => $petugasId,
                'jenis_notifikasi' => 'Klaim',
                'pesan_notifikasi' => "Klaim baru diajukan oleh {$user->nama} (ID Klaim: {$id}).",
                'waktu_kirim' => now(),
                'status_dibaca' => false,
            ]);

            return $id;
        });

        return response()->json([
            'success' => true,
            'message' => 'Klaim berhasil diajukan dan sedang menunggu verifikasi.',
            'data' => ['id_klaim' => $idKlaim],
        ], 201);
    }

    /**
     * Menampilkan daftar klaim milik user yang sedang login
     */
    public function myClaims(Request $request)
    {
        $user = Auth::guard('sanctum')->user();
        if (! $user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }
        $claims = DB::table('klaim_barang')
            ->join('pencocokan_barang', 'klaim_barang.id_pencocokan', '=', 'pencocokan_barang.id_pencocokan')
            ->join('laporan_penemuan', 'pencocokan_barang.id_laporan_penemuan', '=', 'laporan_penemuan.id_laporan_penemuan')
            ->leftJoin('verifikasi_kepemilikan', 'klaim_barang.id_klaim', '=', 'verifikasi_kepemilikan.id_klaim')
            ->where('klaim_barang.id_pengklaim', $user->id_pengguna)
            ->select(
                'klaim_barang.*',
                'laporan_penemuan.nama_barang',
                'laporan_penemuan.foto as foto_barang',
                'verifikasi_kepemilikan.hasil_verifikasi',
                'verifikasi_kepemilikan.catatan_verifikasi',
                'verifikasi_kepemilikan.tanggal_verifikasi'
            )
            ->orderByDesc('klaim_barang.waktu_klaim')
            ->get();

        // format foto url
        $claims->transform(function ($item) {
            if ($item->foto_barang) {
                $item->foto_barang = asset('storage/'.$item->foto_barang);
            }
            if ($item->bukti_kepemilikan) {
                $item->bukti_kepemilikan = asset('storage/'.$item->bukti_kepemilikan);
            }

            return $item;
        });

        return response()->json([
            'success' => true,
            'message' => 'Daftar klaim berhasil diambil',
            'data' => $claims,
        ]);
    }
}
