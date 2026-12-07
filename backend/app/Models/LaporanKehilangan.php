<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class LaporanKehilangan extends Model
{
    use HasFactory;

    protected $table = 'laporan_kehilangan';
    protected $primaryKey = 'id_laporan_kehilangan';
    public $timestamps = false;

    protected $fillable = [
        'id_pengguna',
        'id_kategori',
        'id_lokasi',
        'nama_barang',
        'warna',
        'merek',
        'ciri_khusus',
        'waktu_kehilangan',
        'foto',
        'keterangan',
        'status_laporan',
    ];

    protected $casts = [
        'waktu_kehilangan' => 'datetime',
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

    public function pencocokan()
    {
        return $this->hasMany(PencocokanBarang::class, 'id_laporan_kehilangan', 'id_laporan_kehilangan');
    }
}
