<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Models\Bill;
use Illuminate\Http\Request;

class PaymentController extends Controller
{
    public function index()
    {
        $payments = Payment::with('bill.rental.tenant.user', 'bill.rental.room')->get();

        return response()->json([
            'message' => 'Data pembayaran berhasil diambil.',
            'data' => $payments,
        ], 200);
    }

    public function store(Request $request)
    {
        $user = $request->user();

        if ($user->role !== 'tenant' || !$user->tenant) {
            return response()->json([
                'message' => 'Hanya penghuni yang dapat mengirim pembayaran.'
            ], 403);
        }

        $validated = $request->validate([
            'bill_id' => 'required|exists:bills,id',
            'amount' => 'required|numeric|min:1',
            'payment_date' => 'nullable|date',
            'proof_image' => 'required|image|mimes:jpg,jpeg,png|max:2048',
        ]);

        $bill = Bill::with('rental.tenant')->findOrFail($validated['bill_id']);

        if (
            !$bill->rental ||
            !$bill->rental->tenant ||
            $bill->rental->tenant->user_id !== $user->id
        ) {
            return response()->json([
                'message' => 'Akses ditolak. Tagihan ini bukan milik Anda.'
            ], 403);
        }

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

    public function showProof($id)
    {
        $payment = Payment::find($id);

        if (!$payment || !$payment->proof_image) {
            abort(404, 'Bukti pembayaran tidak ditemukan.');
        }

        $disk = \Illuminate\Support\Facades\Storage::disk('public');

        if (!$disk->exists($payment->proof_image)) {
            abort(404, 'File bukti pembayaran tidak ditemukan.');
        }

        return response()->file(
            $disk->path($payment->proof_image),
            ['Content-Type' => $disk->mimeType($payment->proof_image)]
        );
    }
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

        $payment->bill->update([
            'status' => $validated['status'] === 'approved' ? 'paid' : 'rejected',
        ]);

        return response()->json([
            'message' => $validated['status'] === 'approved'
                ? 'Pembayaran berhasil disetujui.'
                : 'Pembayaran berhasil ditolak.',
            'data' => $payment->load('bill'),
        ], 200);
    }
}