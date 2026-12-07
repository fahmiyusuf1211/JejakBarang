<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class KlaimBarang extends Model
{
    use HasFactory;

    protected $table = 'klaim_barang';
    protected $primaryKey = 'id_klaim';
    public $timestamps = false;

    protected $fillable = [
        'id_pencocokan',
        'id_pengklaim',
        'waktu_klaim',
        'rincian_ciri_khusus',
        'bukti_kepemilikan',
        'keterangan_klaim',
        'status_klaim',
    ];

    protected $casts = [
        'waktu_klaim' => 'datetime',
    ];

    public function pencocokan()
    {
        return $this->belongsTo(PencocokanBarang::class, 'id_pencocokan', 'id_pencocokan');
    }

    public function pengklaim()
    {
        return $this->belongsTo(User::class, 'id_pengklaim', 'id_pengguna');
    }

    public function verifikasi()
    {
        return $this->hasOne(VerifikasiKepemilikan::class, 'id_klaim', 'id_klaim');
    }
}
