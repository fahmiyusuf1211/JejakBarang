<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class PencocokanBarang extends Model
{
    use HasFactory;

    protected $table = 'pencocokan_barang';
    protected $primaryKey = 'id_pencocokan';
    public $timestamps = false;

    protected $fillable = [
        'id_laporan_kehilangan',
        'id_laporan_penemuan',
        'id_petugas',
        'skor_kemiripan',
        'tanggal_pencocokan',
        'status_pencocokan',
    ];

    protected $casts = [
        'skor_kemiripan' => 'float',
        'tanggal_pencocokan' => 'datetime',
    ];

    public function laporanKehilangan()
    {
        return $this->belongsTo(LaporanKehilangan::class, 'id_laporan_kehilangan', 'id_laporan_kehilangan');
    }

    public function laporanPenemuan()
    {
        return $this->belongsTo(LaporanPenemuan::class, 'id_laporan_penemuan', 'id_laporan_penemuan');
    }

    public function petugas()
    {
        return $this->belongsTo(User::class, 'id_petugas', 'id_pengguna');
    }

    public function klaim()
    {
        return $this->hasMany(KlaimBarang::class, 'id_pencocokan', 'id_pencocokan');
    }
}
