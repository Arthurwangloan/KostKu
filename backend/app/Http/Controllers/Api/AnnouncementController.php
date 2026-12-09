<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use Illuminate\Http\Request;

class AnnouncementController extends Controller
{
    // Menampilkan pengumuman
    public function index(Request $request)
    {
        $user = $request->user();

        if ($user->role === 'admin') {
            $announcements = Announcement::latest()->get();
        } elseif ($user->role === 'tenant') {
            $announcements = Announcement::where('is_active', true)
                ->latest()
                ->get();
        } else {
            return response()->json([
                'message' => 'Akses ditolak.'
            ], 403);
        }

        return response()->json([
            'message' => 'Data pengumuman berhasil diambil.',
            'data' => $announcements
        ]);
    }

    // Menambahkan pengumuman baru
    public function store(Request $request)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'content' => 'required|string',
            'published_at' => 'nullable|date',
            'is_active' => 'sometimes|boolean',
        ]);

        $announcement = Announcement::create($validated);

        return response()->json([
            'message' => 'Pengumuman berhasil ditambahkan.',
            'data' => $announcement
        ], 201);
    }

    // Menampilkan detail pengumuman
    public function show(Request $request, string $id)
    {
        $announcement = Announcement::find($id);

        if (!$announcement) {
            return response()->json([
                'message' => 'Pengumuman tidak ditemukan.'
            ], 404);
        }

        if (
            $request->user()->role === 'tenant' &&
            !$announcement->is_active
        ) {
            return response()->json([
                'message' => 'Pengumuman tidak ditemukan.'
            ], 404);
        }

        return response()->json([
            'message' => 'Detail pengumuman berhasil diambil.',
            'data' => $announcement
        ]);
    }

    // Memperbarui pengumuman
    public function update(Request $request, string $id)
    {
        $announcement = Announcement::find($id);

        if (!$announcement) {
            return response()->json([
                'message' => 'Pengumuman tidak ditemukan.'
            ], 404);
        }

        $validated = $request->validate([
            'title' => 'sometimes|required|string|max:255',
            'content' => 'sometimes|required|string',
            'published_at' => 'nullable|date',
            'is_active' => 'sometimes|boolean',
        ]);

        $announcement->update($validated);

        return response()->json([
            'message' => 'Pengumuman berhasil diperbarui.',
            'data' => $announcement
        ]);
    }

    // Menghapus pengumuman
    public function destroy(string $id)
    {
        $announcement = Announcement::find($id);

        if (!$announcement) {
            return response()->json([
                'message' => 'Pengumuman tidak ditemukan.'
            ], 404);
        }

        $announcement->delete();

        return response()->json([
            'message' => 'Pengumuman berhasil dihapus.'
        ]);
    }
}