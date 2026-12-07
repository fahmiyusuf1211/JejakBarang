<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class LaporanPenemuan extends Model
{
    use HasFactory;

    protected $table = 'laporan_penemuan';
    protected $primaryKey = 'id_laporan_penemuan';
    public $timestamps = false;

    protected $fillable = [
        'id_pengguna',
        'id_kategori',
        'id_lokasi',
        'nama_barang',
        'warna',
        'merek',
        'ciri_terlihat',
        'waktu_ditemukan',
        'kondisi_barang',
        'foto',
        'keterangan_penemuan',
        'status_laporan',
    ];

    protected $casts = [
        'waktu_ditemukan' => 'datetime',
    ];

    public function pengguna()
    {
        return $this->belongsTo(User::class, 'id_pengguna', 'id_pengguna');
    }

    public function kategori()
    {
        return $this->belongsTo(Kategori::class, 'id_kategori', 'id_kategori');
    }

    public function lokasi()
    {
        return $this->belongsTo(Lokasi::class, 'id_lokasi', 'id_lokasi');
    }

    public function jejak()
    {
        return $this->hasMany(JejakBarang::class, 'id_laporan_penemuan', 'id_laporan_penemuan');
    }

    public function pencocokan()
    {
        return $this->hasMany(PencocokanBarang::class, 'id_laporan_penemuan', 'id_laporan_penemuan');
    }
}
