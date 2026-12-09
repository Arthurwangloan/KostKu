<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Bill;
use Illuminate\Http\Request;

class BillController extends Controller
{
    public function index(Request $request)
    {
        $query = Bill::with('rental.tenant.user', 'rental.room');

        if ($request->user()->role !== 'admin') {
            $tenant = $request->user()->tenant;

            if (!$tenant) {
                return response()->json([
                    'message' => 'Data penghuni tidak ditemukan.'
                ], 403);
            }

            $query->whereHas('rental', function ($rentalQuery) use ($tenant) {
                $rentalQuery->where('tenant_id', $tenant->id);
            });
        }

        return response()->json([
            'message' => 'Data tagihan berhasil diambil.',
            'data' => $query->get(),
        ], 200);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'rental_id' => 'required|exists:rentals,id',
            'billing_month' => 'required|date',
            'amount' => 'required|numeric|min:0',
            'due_date' => 'required|date',
            'status' => 'required|in:unpaid,pending,paid,rejected,overdue',
            'description' => 'nullable|string',
        ]);

        $bill = Bill::create($validated);

        return response()->json([
            'message' => 'Tagihan berhasil ditambahkan.',
            'data' => $bill->load('rental.tenant.user', 'rental.room'),
        ], 201);
    }

    public function show(Request $request, string $id)
    {
        $bill = Bill::with('rental.tenant.user', 'rental.room')->find($id);

        if (!$bill) {
            return response()->json([
                'message' => 'Data tagihan tidak ditemukan.',
            ], 404);
        }

        $user = $request->user();

        if ($user->role !== 'admin') {
            if (
                !$user->tenant ||
                !$bill->rental ||
                $bill->rental->tenant_id !== $user->tenant->id
            ) {
                return response()->json([
                    'message' => 'Akses ditolak. Tagihan ini bukan milik Anda.'
                ], 403);
            }
        }

        return response()->json([
            'message' => 'Detail tagihan berhasil diambil.',
            'data' => $bill,
        ], 200);
    }

    public function update(Request $request, string $id)
    {
        $bill = Bill::find($id);

        if (!$bill) {
            return response()->json([
                'message' => 'Data tagihan tidak ditemukan.',
            ], 404);
        }

        $validated = $request->validate([
            'rental_id' => 'sometimes|required|exists:rentals,id',
            'billing_month' => 'sometimes|required|date',
            'amount' => 'sometimes|required|numeric|min:0',
            'due_date' => 'sometimes|required|date',
            'status' => 'sometimes|required|in:unpaid,pending,paid,rejected,overdue',
            'description' => 'sometimes|nullable|string',
        ]);

        $bill->update($validated);

        return response()->json([
            'message' => 'Data tagihan berhasil diperbarui.',
            'data' => $bill->load('rental.tenant.user', 'rental.room'),
        ], 200);
    }

    public function destroy(string $id)
    {
        $bill = Bill::find($id);

        if (!$bill) {
            return response()->json([
                'message' => 'Data tagihan tidak ditemukan.',
            ], 404);
        }

        if ($bill->payments()->exists()) {
            return response()->json([
                'message' => 'Tagihan tidak dapat dihapus karena memiliki riwayat pembayaran.',
            ], 409);
        }

        $bill->delete();

        return response()->json([
            'message' => 'Data tagihan berhasil dihapus.',
        ], 200);
    }
}