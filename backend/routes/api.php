<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\RoomController;
use App\Http\Controllers\Api\RentalController;
use App\Http\Controllers\Api\TenantController;
use App\Http\Controllers\Api\BillController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\ComplaintController;
use App\Http\Controllers\Api\MessageController;
use App\Http\Controllers\Api\AnnouncementController;

// Login tanpa token
Route::post('/login', [AuthController::class, 'login']);

// Semua endpoint selain login wajib menggunakan token
Route::middleware('auth:sanctum')->group(function () {

    // Auth
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/user', function (Request $request) {
        return response()->json([
            'user' => $request->user(),
        ]);
    });

    // Kamar: admin dan penghuni boleh melihat
    Route::get('/rooms', [RoomController::class, 'index']);
    Route::get('/rooms/{id}', [RoomController::class, 'show']);

    // Kamar: hanya admin
    Route::middleware('admin')->group(function () {
        Route::post('/rooms', [RoomController::class, 'store']);
        Route::put('/rooms/{id}', [RoomController::class, 'update']);
        Route::delete('/rooms/{id}', [RoomController::class, 'destroy']);

        // Daftar penyewaan aktif untuk admin
        Route::get('/rentals', [RentalController::class, 'index']);

        // Pengelolaan penghuni
        Route::get('/tenants', [TenantController::class, 'index']);
        Route::post('/tenants', [TenantController::class, 'store']);
        Route::get('/tenants/{id}', [TenantController::class, 'show']);
        Route::put('/tenants/{id}', [TenantController::class, 'update']);
        Route::delete('/tenants/{id}', [TenantController::class, 'destroy']);

        // Pengelolaan tagihan
        Route::post('/bills', [BillController::class, 'store']);
        Route::put('/bills/{id}', [BillController::class, 'update']);
        Route::delete('/bills/{id}', [BillController::class, 'destroy']);

        // Verifikasi pembayaran
        Route::get('/payments', [PaymentController::class, 'index']);
        Route::get('/payments/{id}/proof', [PaymentController::class, 'showProof']);
        Route::put('/payments/{id}/verify', [PaymentController::class, 'verify']);

        // Pengelolaan pengumuman
        Route::post('/announcements', [AnnouncementController::class, 'store']);
        Route::put('/announcements/{id}', [AnnouncementController::class, 'update']);
        Route::delete('/announcements/{id}', [AnnouncementController::class, 'destroy']);

        // Menghapus pengaduan
        Route::delete('/complaints/{id}', [ComplaintController::class, 'destroy']);
    });

    // Profil penghuni yang sedang login
    Route::get('/tenant/profile', [TenantController::class, 'profile']);

    // Tagihan: admin dan penghuni, dengan pembatasan data di controller
    Route::get('/bills', [BillController::class, 'index']);
    Route::get('/bills/{id}', [BillController::class, 'show']);
// Pembayaran: penghuni mengirim bukti pembayaran
    // Riwayat pembayaran khusus penghuni
    Route::get('/tenant/payments', [PaymentController::class, 'tenantIndex']);

    Route::post('/payments', [PaymentController::class, 'store']);

    // Pengumuman: admin dan penghuni boleh membaca
    Route::get('/announcements', [AnnouncementController::class, 'index']);
    Route::get('/announcements/{id}', [AnnouncementController::class, 'show']);

    // Pengaduan
    Route::get('/complaints', [ComplaintController::class, 'index']);
    Route::post('/complaints', [ComplaintController::class, 'store']);
    Route::get('/complaints/{id}', [ComplaintController::class, 'show']);
    Route::get('/complaints/{id}/photo', [ComplaintController::class, 'showPhoto']);
    Route::put('/complaints/{id}', [ComplaintController::class, 'update']);

    // Pesan pengaduan
    Route::get('/complaints/{complaintId}/messages', [MessageController::class, 'index']);
    Route::post('/messages', [MessageController::class, 'store']);
    Route::put('/messages/{id}/read', [MessageController::class, 'markAsRead']);
});


