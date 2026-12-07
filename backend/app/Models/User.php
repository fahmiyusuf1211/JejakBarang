<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $table = 'pengguna';
    protected $primaryKey = 'id_pengguna';
    public $timestamps = false;

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'nama',
        'email',
        'nomor_telepon',
        'username',
        'password',
        'role',
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
    ];

    /**
     * Relasi ke Laporan Kehilangan
     */
    public function laporanKehilangan()
    {
        return $this->hasMany(LaporanKehilangan::class, 'id_pengguna', 'id_pengguna');
    }

    /**
     * Relasi ke Laporan Penemuan
     */
    public function laporanPenemuan()
    {
        return $this->hasMany(LaporanPenemuan::class, 'id_pengguna', 'id_pengguna');
    }

    /**
     * Relasi ke Notifikasi
     */
    public function notifikasi()
    {
        return $this->hasMany(Notifikasi::class, 'id_pengguna', 'id_pengguna');
    }
}
