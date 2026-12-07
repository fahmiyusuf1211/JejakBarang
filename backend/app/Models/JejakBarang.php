<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class JejakBarang extends Model
{
    use HasFactory;

    protected $table = 'jejak_barang';
    protected $primaryKey = 'id_jejak';
    public $timestamps = false;

    protected $fillable = [
        'id_laporan_penemuan',
        'id_petugas',
        'id_lokasi_penyimpanan',
        'waktu_catat',
        'aktivitas_status',
        'keterangan_jejak',
    ];

    protected $casts = [
        'waktu_catat' => 'datetime',
    ];

    public function laporanPenemuan()
    {
        return $this->belongsTo(LaporanPenemuan::class, 'id_laporan_penemuan', 'id_laporan_penemuan');
    }

    public function petugas()
    {
        return $this->belongsTo(User::class, 'id_petugas', 'id_pengguna');
    }

    public function lokasiPenyimpanan()
    {
        return $this->belongsTo(Lokasi::class, 'id_lokasi_penyimpanan', 'id_lokasi');
    }
}
