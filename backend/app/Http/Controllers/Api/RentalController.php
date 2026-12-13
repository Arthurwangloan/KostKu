<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Rental;
use Illuminate\Http\Request;

class RentalController extends Controller
{
    public function index()
    {
        $rentals = Rental::with(['tenant.user', 'room'])
            ->where('status', 'active')
            ->latest()
            ->get();

        return response()->json([
            'message' => 'Data penyewaan aktif berhasil diambil.',
            'data' => $rentals,
        ]);
    }
}
