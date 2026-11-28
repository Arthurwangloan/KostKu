<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Models\Bill;
use Illuminate\Http\Request;

class PaymentController extends Controller
{
    // Menampilkan semua data pembayaran
    public function index()
    {
        $payments = Payment::with('bill.rental.tenant.user', 'bill.rental.room')->get();

        return response()->json([
            'message' => 'Data pembayaran berhasil diambil.',
            'data' => $payments,
        ], 200);
    }

    // Menambahkan pembayaran dan bukti transfer
    public function store(Request $request)
    {
        $validated = $request->validate([
            'bill_id' => 'required|exists:bills,id',
            'amount' => 'required|numeric|min:1',
            'payment_date' => 'nullable|date',
            'proof_image' => 'required|image|mimes:jpg,jpeg,png|max:2048',
        ]);

        $bill = Bill::findOrFail($validated['bill_id']);

        if ($bill->status === 'paid') {
            return response()->json([
                'message' => 'Tagihan ini sudah dibayar.',
            ], 422);
        }

        $existingPayment = Payment::where('bill_id', $bill->id)
            ->where('status', 'pending')
            ->exists();

        if ($existingPayment) {
            return response()->json([
                'message' => 'Pembayaran untuk tagihan ini sedang menunggu verifikasi.',
            ], 422);
        }

        $proofPath = $request->file('proof_image')
            ->store('payment-proofs', 'public');

        $payment = Payment::create([
            'bill_id' => $validated['bill_id'],
            'amount' => $validated['amount'],
            'payment_date' => $validated['payment_date'] ?? now()->toDateString(),
            'proof_image' => $proofPath,
            'status' => 'pending',
        ]);

        $bill->update([
            'status' => 'pending',
        ]);

        return response()->json([
            'message' => 'Pembayaran berhasil dikirim dan menunggu verifikasi.',
            'data' => $payment,
        ], 201);
    }

    // Menyetujui atau menolak pembayaran
    public function verify(Request $request, $id)
    {
        $validated = $request->validate([
            'status' => 'required|in:approved,rejected',
            'rejection_reason' => 'required_if:status,rejected|nullable|string|max:500',
        ]);

        $payment = Payment::with('bill')->find($id);

        if (!$payment) {
            return response()->json([
                'message' => 'Data pembayaran tidak ditemukan.',
            ], 404);
        }

        if ($payment->status !== 'pending') {
            return response()->json([
                'message' => 'Pembayaran ini sudah diverifikasi sebelumnya.',
            ], 422);
        }

        $payment->update([
            'status' => $validated['status'],
            'verified_at' => now(),
            'rejection_reason' => $validated['status'] === 'rejected'
                ? $validated['rejection_reason']
                : null,
        ]);

        if ($validated['status'] === 'approved') {
            $payment->bill->update([
                'status' => 'paid',
            ]);
        } else {
            $payment->bill->update([
                'status' => 'rejected',
            ]);
        }

        return response()->json([
            'message' => $validated['status'] === 'approved'
                ? 'Pembayaran berhasil disetujui.'
                : 'Pembayaran berhasil ditolak.',
            'data' => $payment->load('bill'),
        ], 200);
    }
}
