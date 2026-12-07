<?php

use App\Http\Controllers\Api\AdminDataController;
use App\Http\Controllers\Api\AdminWorkflowController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\JejakController;
use App\Http\Controllers\Api\KlaimController;
use App\Http\Controllers\Api\LaporanController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\PetugasController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes - Sistem Informasi Jejak Barang Hilang
|--------------------------------------------------------------------------
| Semua endpoint diawali prefix /api/...
*/

// --- Public Endpoints ---
Route::post('/auth/register', [AuthController::class, 'register']);
Route::post('/auth/login', [AuthController::class, 'login']);

// Alias ringkas
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Feed & Master Data
Route::get('/laporan', [LaporanController::class, 'index']);
Route::get('/laporan/{jenis}/{id}', [LaporanController::class, 'show']);
Route::get('/kategori', [LaporanController::class, 'getKategori']);
Route::get('/lokasi', [LaporanController::class, 'getLokasi']);
Route::get('/statistik', [LaporanController::class, 'getStatistik']);

// Buat Laporan Baru (mendukung request dengan token maupun guest/pengujian)

// --- Authenticated Endpoints (Sanctum) ---
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::put('/profil', [AuthController::class, 'updateProfile']);
    Route::get('/user', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::post('/laporan', [LaporanController::class, 'store']);
    Route::get('/laporan/saya', [LaporanController::class, 'myReports']);

    // --- Verifikasi klaim dan serah terima khusus Petugas ---
    Route::get('/admin/laporan/menunggu', [AdminWorkflowController::class, 'pendingReports']);
    Route::get('/admin/klaim', [AdminWorkflowController::class, 'claims']);
    Route::patch('/admin/klaim/{id}', [AdminWorkflowController::class, 'verifyClaim']);
    Route::get('/admin/pengembalian/menunggu', [AdminWorkflowController::class, 'pendingReturns']);
    Route::get('/admin/pengembalian/riwayat', [AdminWorkflowController::class, 'returnHistory']);
    Route::get('/admin/statistik/analisis', [LaporanController::class, 'analyzeStatistik']);
    Route::post('/admin/pengembalian', [AdminWorkflowController::class, 'returnItem']);

    // --- Data master khusus Petugas ---
    Route::post('/admin/{jenis}', [AdminDataController::class, 'store']);
    Route::put('/admin/{jenis}/{id}', [AdminDataController::class, 'update']);
    Route::delete('/admin/{jenis}/{id}', [AdminDataController::class, 'destroy']);

    // --- Khusus Petugas (role dicek di PetugasController) ---
    Route::patch('/laporan/{jenis}/{id}/status', [PetugasController::class, 'updateStatus']);
    Route::get('/laporan/penemuan/{id}/kandidat', [PetugasController::class, 'kandidat']);
    Route::post('/pencocokan', [PetugasController::class, 'setujuiPencocokan']);

    // Klaim (Pemilik)
    Route::post('/klaim', [KlaimController::class, 'store']);
    Route::get('/klaim/saya', [KlaimController::class, 'myClaims']);

    // Notifikasi
    Route::get('/notifikasi', [NotifikasiController::class, 'index']);
    Route::patch('/notifikasi/{id}/baca', [NotifikasiController::class, 'markAsRead']);
});

// Jejak Barang
Route::get('/jejak/{id_laporan_penemuan}', [JejakController::class, 'show']);
