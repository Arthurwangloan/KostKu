<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Message;
use App\Models\Complaint;
use Illuminate\Http\Request;

class MessageController extends Controller
{
    // Menampilkan riwayat pesan berdasarkan pengaduan
    public function index($complaintId)
    {
        $complaint = Complaint::find($complaintId);

        if (!$complaint) {
            return response()->json([
                'message' => 'Data pengaduan tidak ditemukan.'
            ], 404);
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

    // Mengirim pesan baru
    public function store(Request $request)
    {
        $validated = $request->validate([
            'complaint_id' => 'required|exists:complaints,id',
            'sender_id' => 'required|exists:users,id',
            'message' => 'required|string',
        ]);

        $newMessage = Message::create([
            'complaint_id' => $validated['complaint_id'],
            'sender_id' => $validated['sender_id'],
            'message' => $validated['message'],
        ]);

        $newMessage->load('sender');

        return response()->json([
            'message' => 'Pesan berhasil dikirim.',
            'data' => $newMessage
        ], 201);
    }

    // Menandai pesan sebagai sudah dibaca
    public function markAsRead($id)
    {
        $message = Message::find($id);

        if (!$message) {
            return response()->json([
                'message' => 'Pesan tidak ditemukan.'
            ], 404);
        }

        $message->update([
            'read_at' => now()
        ]);

        return response()->json([
            'message' => 'Pesan berhasil ditandai sudah dibaca.',
            'data' => $message
        ]);
    }
}
