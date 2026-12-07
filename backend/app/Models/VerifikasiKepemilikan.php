<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class VerifikasiKepemilikan extends Model
{
    use HasFactory;

    protected $table = 'verifikasi_kepemilikan';
    protected $primaryKey = 'id_verifikasi';
    public $timestamps = false;

    protected $fillable = [
        'id_klaim',
        'id_petugas',
        'tanggal_verifikasi',
        'hasil_verifikasi',
        'catatan_verifikasi',
    ];

    protected $casts = [
        'tanggal_verifikasi' => 'datetime',
    ];

    public function klaim()
    {
        return $this->belongsTo(KlaimBarang::class, 'id_klaim', 'id_klaim');
    }

    public function petugas()
    {
        return $this->belongsTo(User::class, 'id_petugas', 'id_pengguna');
    }

    public function pengembalian()
    {
        return $this->hasOne(PengembalianBarang::class, 'id_verifikasi', 'id_verifikasi');
    }
}
