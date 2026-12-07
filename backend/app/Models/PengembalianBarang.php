<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class PengembalianBarang extends Model
{
    use HasFactory;

    protected $table = 'pengembalian_barang';
    protected $primaryKey = 'id_pengembalian';
    public $timestamps = false;

    protected $fillable = [
        'id_verifikasi',
        'id_petugas_penyerah',
        'id_pemilik_penerima',
        'waktu_pengembalian',
        'kondisi_akhir',
        'bukti_serah_terima',
        'status_pengembalian',
    ];

    protected $casts = [
        'waktu_pengembalian' => 'datetime',
    ];

    public function verifikasi()
    {
        return $this->belongsTo(VerifikasiKepemilikan::class, 'id_verifikasi', 'id_verifikasi');
    }

    public function petugasPenyerah()
    {
        return $this->belongsTo(User::class, 'id_petugas_penyerah', 'id_pengguna');
    }

    public function pemilikPenerima()
    {
        return $this->belongsTo(User::class, 'id_pemilik_penerima', 'id_pengguna');
    }
}
