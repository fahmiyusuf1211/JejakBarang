<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Kategori;
use App\Models\Lokasi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class AdminDataController extends Controller
{
    private function authorizePetugas(Request $request)
    {
        if ($request->user()?->role !== 'Petugas') {
            return response()->json(['success' => false, 'message' => 'Aksi ini hanya dapat dilakukan oleh Petugas'], 403);
        }

        return null;
    }

    public function store(Request $request, string $jenis)
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        if ($jenis === 'kategori') {
            $validator = Validator::make($request->all(), [
                'nama_kategori' => 'required|string|max:50',
                'deskripsi_kategori' => 'nullable|string',
            ]);
            if ($validator->fails()) {
                return response()->json(['success' => false, 'message' => 'Validasi gagal', 'errors' => $validator->errors()], 422);
            }
            $record = Kategori::create($validator->validated());
        } elseif ($jenis === 'lokasi') {
            $validator = Validator::make($request->all(), [
                'nama_lokasi' => 'required|string|max:100',
                'gedung' => 'required|string|max:100',
                'keterangan_lokasi' => 'nullable|string',
            ]);
            if ($validator->fails()) {
                return response()->json(['success' => false, 'message' => 'Validasi gagal', 'errors' => $validator->errors()], 422);
            }
            $record = Lokasi::create($validator->validated());
        } else {
            return response()->json(['success' => false, 'message' => 'Jenis data tidak valid'], 404);
        }

        return response()->json(['success' => true, 'data' => $record], 201);
    }

    public function update(Request $request, string $jenis, int $id)
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        if ($jenis === 'kategori') {
            $record = Kategori::find($id);
            $validator = Validator::make($request->all(), [
                'nama_kategori' => 'required|string|max:50',
                'deskripsi_kategori' => 'nullable|string',
            ]);
        } elseif ($jenis === 'lokasi') {
            $record = Lokasi::find($id);
            $validator = Validator::make($request->all(), [
                'nama_lokasi' => 'required|string|max:100',
                'gedung' => 'required|string|max:100',
                'keterangan_lokasi' => 'nullable|string',
            ]);
        } else {
            return response()->json(['success' => false, 'message' => 'Jenis data tidak valid'], 404);
        }
        if (! $record) {
            return response()->json(['success' => false, 'message' => 'Data tidak ditemukan'], 404);
        }
        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Validasi gagal', 'errors' => $validator->errors()], 422);
        }

        $record->update($validator->validated());

        return response()->json(['success' => true, 'data' => $record]);
    }

    public function destroy(Request $request, string $jenis, int $id)
    {
        if ($denied = $this->authorizePetugas($request)) {
            return $denied;
        }

        if ($jenis === 'kategori') {
            $record = Kategori::find($id);
            $inUse = DB::table('laporan_kehilangan')->where('id_kategori', $id)->exists()
                || DB::table('laporan_penemuan')->where('id_kategori', $id)->exists();
        } elseif ($jenis === 'lokasi') {
            $record = Lokasi::find($id);
            $inUse = DB::table('laporan_kehilangan')->where('id_lokasi', $id)->exists()
                || DB::table('laporan_penemuan')->where('id_lokasi', $id)->exists()
                || DB::table('jejak_barang')->where('id_lokasi_penyimpanan', $id)->exists();
        } else {
            return response()->json(['success' => false, 'message' => 'Jenis data tidak valid'], 404);
        }
        if (! $record) {
            return response()->json(['success' => false, 'message' => 'Data tidak ditemukan'], 404);
        }
        if ($inUse) {
            return response()->json(['success' => false, 'message' => 'Data sudah dipakai laporan dan tidak dapat dihapus'], 409);
        }

        $record->delete();

        return response()->json(['success' => true, 'message' => 'Data berhasil dihapus']);
    }
}
