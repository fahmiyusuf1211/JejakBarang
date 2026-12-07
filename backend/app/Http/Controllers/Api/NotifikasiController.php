<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Auth;

class NotifikasiController extends Controller
{
    /**
     * Menampilkan daftar notifikasi user yang login
     */
    public function index()
    {
        $user = Auth::guard('sanctum')->user();
        if (!$user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }
        $notifikasi = DB::table('notifikasi')
            ->where('id_pengguna', $user->id_pengguna)
            ->orderByDesc('waktu_kirim')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Notifikasi berhasil dimuat',
            'data' => $notifikasi
        ]);
    }

    /**
     * Tandai notifikasi sudah dibaca
     */
    public function markAsRead($id)
    {
        $user = Auth::guard('sanctum')->user();
        if (!$user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }
        $updated = DB::table('notifikasi')
            ->where('id_notifikasi', $id)
            ->where('id_pengguna', $user->id_pengguna)
            ->update(['status_dibaca' => 1]);

        if ($updated) {
            return response()->json([
                'success' => true,
                'message' => 'Notifikasi ditandai sudah dibaca'
            ]);
        }

        return response()->json([
            'success' => false,
            'message' => 'Notifikasi tidak ditemukan atau Anda tidak berhak'
        ], 404);
    }
}
