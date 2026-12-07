<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class JejakController extends Controller
{
    /**
     * Menampilkan riwayat jejak/audit trail dari sebuah barang temuan
     */
    public function show($id_laporan_penemuan)
    {
        $jejak = DB::table('jejak_barang')
            ->leftJoin('pengguna', 'jejak_barang.id_petugas', '=', 'pengguna.id_pengguna')
            ->leftJoin('lokasi', 'jejak_barang.id_lokasi_penyimpanan', '=', 'lokasi.id_lokasi')
            ->where('id_laporan_penemuan', $id_laporan_penemuan)
            ->select(
                'jejak_barang.*',
                'pengguna.nama as nama_petugas',
                'lokasi.nama_lokasi as lokasi_simpan'
            )
            ->orderBy('waktu_catat', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Jejak barang berhasil dimuat',
            'data' => $jejak
        ]);
    }
}
