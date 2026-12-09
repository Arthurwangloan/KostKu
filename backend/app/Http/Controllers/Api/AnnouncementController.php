<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use Illuminate\Http\Request;

class AnnouncementController extends Controller
{
    // Menampilkan semua pengumuman
    public function index()
    {
        $announcements = Announcement::latest()->get();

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
    public function show(string $id)
    {
        $announcement = Announcement::find($id);

        if (!$announcement) {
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
