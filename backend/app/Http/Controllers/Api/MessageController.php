<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Message;
use App\Models\Complaint;
use Illuminate\Http\Request;

class MessageController extends Controller
{
    public function index(Request $request, string $complaintId)
    {
        $complaint = Complaint::with('tenant')->find($complaintId);

        if (!$complaint) {
            return response()->json([
                'message' => 'Data pengaduan tidak ditemukan.'
            ], 404);
        }

        $user = $request->user();

        if (
            $user->role !== 'admin' &&
            (!$user->tenant || $complaint->tenant_id !== $user->tenant->id)
        ) {
            return response()->json([
                'message' => 'Akses ditolak. Anda tidak memiliki pengaduan ini.'
            ], 403);
        }

        $messages = Message::with('sender')
            ->where('complaint_id', $complaintId)
            ->orderBy('created_at', 'asc')
            ->get();

        return response()->json([
            'message' => 'Riwayat pesan berhasil diambil.',
            'data' => $messages
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'complaint_id' => 'required|exists:complaints,id',
            'message' => 'required|string',
        ]);

        $user = $request->user();
        $complaint = Complaint::with('tenant')->findOrFail($validated['complaint_id']);

        if (
            $user->role !== 'admin' &&
            (!$user->tenant || $complaint->tenant_id !== $user->tenant->id)
        ) {
            return response()->json([
                'message' => 'Akses ditolak. Anda tidak memiliki pengaduan ini.'
            ], 403);
        }

        $newMessage = Message::create([
            'complaint_id' => $complaint->id,
            'sender_id' => $user->id,
            'message' => $validated['message'],
        ]);

        $newMessage->load('sender');

        return response()->json([
            'message' => 'Pesan berhasil dikirim.',
            'data' => $newMessage
        ], 201);
    }

    public function markAsRead(Request $request, string $id)
    {
        $message = Message::with('complaint.tenant')->find($id);

        if (!$message) {
            return response()->json([
                'message' => 'Pesan tidak ditemukan.'
            ], 404);
        }

        $user = $request->user();
        $complaint = $message->complaint;

        if (
            $user->role !== 'admin' &&
            (!$user->tenant || $complaint->tenant_id !== $user->tenant->id)
        ) {
            return response()->json([
                'message' => 'Akses ditolak.'
            ], 403);
        }

        $message->update([
            'read_at' => now()
        ]);

        $message->refresh();

        return response()->json([
            'message' => 'Pesan berhasil ditandai sudah dibaca.',
            'data' => $message
        ]);
    }
}