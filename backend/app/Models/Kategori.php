<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Kategori extends Model
{
    use HasFactory;

    protected $table = 'kategori';
    protected $primaryKey = 'id_kategori';
    public $timestamps = false;

    protected $fillable = [
        'nama_kategori',
        'deskripsi_kategori',
    ];

    public function laporanKehilangan()
    {
        return $this->hasMany(LaporanKehilangan::class, 'id_kategori', 'id_kategori');
    }

    public function laporanPenemuan()
    {
        return $this->hasMany(LaporanPenemuan::class, 'id_kategori', 'id_kategori');
    }
}
