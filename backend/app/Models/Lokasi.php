<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Lokasi extends Model
{
    use HasFactory;

    protected $table = 'lokasi';
    protected $primaryKey = 'id_lokasi';
    public $timestamps = false;

    protected $fillable = [
        'nama_lokasi',
        'gedung',
        'keterangan_lokasi',
    ];

    public function laporanKehilangan()
    {
        return $this->hasMany(LaporanKehilangan::class, 'id_lokasi', 'id_lokasi');
    }

    public function laporanPenemuan()
    {
        return $this->hasMany(LaporanPenemuan::class, 'id_lokasi', 'id_lokasi');
    }
}
