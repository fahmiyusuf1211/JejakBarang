<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Notifikasi extends Model
{
    use HasFactory;

    protected $table = 'notifikasi';
    protected $primaryKey = 'id_notifikasi';
    public $timestamps = false;

    protected $fillable = [
        'id_pengguna',
        'jenis_notifikasi',
        'pesan_notifikasi',
        'waktu_kirim',
        'status_dibaca',
    ];

    protected $casts = [
        'waktu_kirim' => 'datetime',
        'status_dibaca' => 'boolean',
    ];

    public function pengguna()
    {
        return $this->belongsTo(User::class, 'id_pengguna', 'id_pengguna');
    }
}
