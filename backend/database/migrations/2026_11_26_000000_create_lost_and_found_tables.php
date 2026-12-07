<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Skema domain Sistem Informasi Jejak Barang Hilang.
 * Mengikuti docs/lost_and_found.sql. Setiap tabel dicek dulu dengan
 * hasTable(), jadi aman dijalankan walau SQL dump sudah pernah diimpor.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('pengguna')) {
            Schema::create('pengguna', function (Blueprint $table) {
                $table->increments('id_pengguna');
                $table->string('nama', 100);
                $table->string('email', 100)->unique();
                $table->string('nomor_telepon', 15);
                $table->string('username', 50)->unique();
                $table->string('password', 255);
                $table->string('role', 20);
            });
        }

        if (! Schema::hasTable('kategori')) {
            Schema::create('kategori', function (Blueprint $table) {
                $table->increments('id_kategori');
                $table->string('nama_kategori', 50);
                $table->text('deskripsi_kategori')->nullable();
            });
        }

        if (! Schema::hasTable('lokasi')) {
            Schema::create('lokasi', function (Blueprint $table) {
                $table->increments('id_lokasi');
                $table->string('nama_lokasi', 100);
                $table->string('gedung', 100);
                $table->text('keterangan_lokasi')->nullable();
            });
        }

        if (! Schema::hasTable('laporan_kehilangan')) {
            Schema::create('laporan_kehilangan', function (Blueprint $table) {
                $table->increments('id_laporan_kehilangan');
                $table->unsignedInteger('id_pengguna');
                $table->unsignedInteger('id_kategori');
                $table->unsignedInteger('id_lokasi');
                $table->string('nama_barang', 100);
                $table->string('warna', 50);
                $table->string('merek', 100)->nullable();
                $table->text('ciri_khusus')->nullable();
                $table->dateTime('waktu_kehilangan');
                $table->string('foto', 255)->nullable();
                $table->text('keterangan')->nullable();
                $table->string('status_laporan', 30);

                $table->foreign('id_pengguna')->references('id_pengguna')->on('pengguna');
                $table->foreign('id_kategori')->references('id_kategori')->on('kategori');
                $table->foreign('id_lokasi')->references('id_lokasi')->on('lokasi');
            });
        }

        if (! Schema::hasTable('laporan_penemuan')) {
            Schema::create('laporan_penemuan', function (Blueprint $table) {
                $table->increments('id_laporan_penemuan');
                $table->unsignedInteger('id_pengguna');
                $table->unsignedInteger('id_kategori');
                $table->unsignedInteger('id_lokasi');
                $table->string('nama_barang', 100);
                $table->string('warna', 50)->nullable();
                $table->string('merek', 100)->nullable();
                $table->text('ciri_terlihat')->nullable();
                $table->dateTime('waktu_ditemukan');
                $table->string('kondisi_barang', 100);
                $table->string('foto', 255)->nullable();
                $table->text('keterangan_penemuan')->nullable();
                $table->string('status_laporan', 30);

                $table->foreign('id_pengguna')->references('id_pengguna')->on('pengguna');
                $table->foreign('id_kategori')->references('id_kategori')->on('kategori');
                $table->foreign('id_lokasi')->references('id_lokasi')->on('lokasi');
            });
        }

        if (! Schema::hasTable('jejak_barang')) {
            Schema::create('jejak_barang', function (Blueprint $table) {
                $table->increments('id_jejak');
                $table->unsignedInteger('id_laporan_penemuan');
                $table->unsignedInteger('id_petugas');
                $table->unsignedInteger('id_lokasi_penyimpanan');
                $table->dateTime('waktu_catat');
                $table->string('aktivitas_status', 100);
                $table->text('keterangan_jejak')->nullable();

                $table->foreign('id_laporan_penemuan')->references('id_laporan_penemuan')->on('laporan_penemuan');
                $table->foreign('id_petugas')->references('id_pengguna')->on('pengguna');
                $table->foreign('id_lokasi_penyimpanan')->references('id_lokasi')->on('lokasi');
            });
        }

        if (! Schema::hasTable('pencocokan_barang')) {
            Schema::create('pencocokan_barang', function (Blueprint $table) {
                $table->increments('id_pencocokan');
                $table->unsignedInteger('id_laporan_kehilangan');
                $table->unsignedInteger('id_laporan_penemuan');
                $table->unsignedInteger('id_petugas');
                $table->decimal('skor_kemiripan', 5, 2)->nullable();
                $table->dateTime('tanggal_pencocokan');
                $table->string('status_pencocokan', 30);

                $table->foreign('id_laporan_kehilangan')->references('id_laporan_kehilangan')->on('laporan_kehilangan');
                $table->foreign('id_laporan_penemuan')->references('id_laporan_penemuan')->on('laporan_penemuan');
                $table->foreign('id_petugas')->references('id_pengguna')->on('pengguna');
            });
        }

        if (! Schema::hasTable('klaim_barang')) {
            Schema::create('klaim_barang', function (Blueprint $table) {
                $table->increments('id_klaim');
                $table->unsignedInteger('id_pencocokan');
                $table->unsignedInteger('id_pengklaim');
                $table->dateTime('waktu_klaim');
                $table->text('rincian_ciri_khusus');
                $table->string('bukti_kepemilikan', 255)->nullable();
                $table->text('keterangan_klaim')->nullable();
                $table->string('status_klaim', 30);

                $table->foreign('id_pencocokan')->references('id_pencocokan')->on('pencocokan_barang');
                $table->foreign('id_pengklaim')->references('id_pengguna')->on('pengguna');
            });
        }

        if (! Schema::hasTable('verifikasi_kepemilikan')) {
            Schema::create('verifikasi_kepemilikan', function (Blueprint $table) {
                $table->increments('id_verifikasi');
                $table->unsignedInteger('id_klaim');
                $table->unsignedInteger('id_petugas');
                $table->dateTime('tanggal_verifikasi');
                $table->string('hasil_verifikasi', 30);
                $table->text('catatan_verifikasi')->nullable();

                $table->foreign('id_klaim')->references('id_klaim')->on('klaim_barang');
                $table->foreign('id_petugas')->references('id_pengguna')->on('pengguna');
            });
        }

        if (! Schema::hasTable('pengembalian_barang')) {
            Schema::create('pengembalian_barang', function (Blueprint $table) {
                $table->increments('id_pengembalian');
                $table->unsignedInteger('id_verifikasi');
                $table->unsignedInteger('id_petugas_penyerah');
                $table->unsignedInteger('id_pemilik_penerima');
                $table->dateTime('waktu_pengembalian');
                $table->string('kondisi_akhir', 100);
                $table->string('bukti_serah_terima', 255)->nullable();
                $table->string('status_pengembalian', 30);

                $table->foreign('id_verifikasi')->references('id_verifikasi')->on('verifikasi_kepemilikan');
                $table->foreign('id_petugas_penyerah')->references('id_pengguna')->on('pengguna');
                $table->foreign('id_pemilik_penerima')->references('id_pengguna')->on('pengguna');
            });
        }

        if (! Schema::hasTable('notifikasi')) {
            Schema::create('notifikasi', function (Blueprint $table) {
                $table->increments('id_notifikasi');
                $table->unsignedInteger('id_pengguna');
                $table->string('jenis_notifikasi', 50);
                $table->text('pesan_notifikasi');
                $table->dateTime('waktu_kirim');
                $table->boolean('status_dibaca')->default(false);

                $table->foreign('id_pengguna')->references('id_pengguna')->on('pengguna');
            });
        }
    }

    public function down(): void
    {
        // Urutan terbalik agar foreign key tidak menghalangi penghapusan
        foreach ([
            'notifikasi',
            'pengembalian_barang',
            'verifikasi_kepemilikan',
            'klaim_barang',
            'pencocokan_barang',
            'jejak_barang',
            'laporan_penemuan',
            'laporan_kehilangan',
            'lokasi',
            'kategori',
            'pengguna',
        ] as $tabel) {
            Schema::dropIfExists($tabel);
        }
    }
};
