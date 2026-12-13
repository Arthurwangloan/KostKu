<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Complaint;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ComplaintController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Complaint::with('tenant.user')->latest();

        if ($user->role !== 'admin') {
            if (!$user->tenant) {
                return response()->json([
                    'message' => 'Data penghuni tidak ditemukan.'
                ], 403);
            }

            $query->where('tenant_id', $user->tenant->id);
        }

        return response()->json([
            'message' => 'Data pengaduan berhasil diambil.',
            'data' => $query->get()
        ]);
    }

    public function store(Request $request)
    {
        $user = $request->user();

        if ($user->role !== 'tenant' || !$user->tenant) {
            return response()->json([
                'message' => 'Hanya penghuni yang dapat membuat pengaduan.'
            ], 403);
        }

        $validated = $request->validate([
            'title' => 'required|string|max:150',
            'category' => 'required|string|max:100',
            'description' => 'required|string',
            'photo' => 'nullable|image|mimes:jpg,jpeg,png|max:2048',
        ]);

        if ($request->hasFile('photo')) {
            $validated['photo'] = $request->file('photo')
                ->store('complaint-photos', 'public');
        }

        $validated['tenant_id'] = $user->tenant->id;
        $validated['status'] = 'waiting';

        $complaint = Complaint::create($validated);

        return response()->json([
            'message' => 'Pengaduan berhasil ditambahkan.',
            'data' => $complaint
        ], 201);
    }

    public function show(Request $request, string $id)
    {
        $complaint = Complaint::with('tenant.user')->find($id);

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
                'message' => 'Akses ditolak.'
            ], 403);
        }

        return response()->json([
            'message' => 'Detail pengaduan berhasil diambil.',
            'data' => $complaint
        ]);
    }

    public function update(Request $request, string $id)
    {
        $complaint = Complaint::find($id);

        if (!$complaint) {
            return response()->json([
                'message' => 'Data pengaduan tidak ditemukan.'
            ], 404);
        }

        $user = $request->user();

        if ($user->role === 'admin') {
            $validated = $request->validate([
                'title' => 'sometimes|required|string|max:150',
                'category' => 'sometimes|required|string|max:100',
                'description' => 'sometimes|required|string',
                'status' => 'sometimes|required|in:waiting,processing,completed',
                'admin_response' => 'nullable|string',
                'photo' => 'nullable|image|mimes:jpg,jpeg,png|max:2048',
            ]);
        } else {
            if (
                $user->role !== 'tenant' ||
                !$user->tenant ||
                $complaint->tenant_id !== $user->tenant->id
            ) {
                return response()->json([
                    'message' => 'Akses ditolak.'
                ], 403);
            }

            if ($complaint->status !== 'waiting') {
                return response()->json([
                    'message' => 'Pengaduan hanya dapat diubah saat masih menunggu.'
                ], 422);
            }

            $validated = $request->validate([
                'title' => 'sometimes|required|string|max:150',
                'category' => 'sometimes|required|string|max:100',
                'description' => 'sometimes|required|string',
                'photo' => 'nullable|image|mimes:jpg,jpeg,png|max:2048',
            ]);
        }

        if ($request->hasFile('photo')) {
            if ($complaint->photo) {
                Storage::disk('public')->delete($complaint->photo);
            }

            $validated['photo'] = $request->file('photo')
                ->store('complaint-photos', 'public');
        }

        $complaint->update($validated);

        return response()->json([
            'message' => 'Pengaduan berhasil diperbarui.',
            'data' => $complaint->fresh()
        ]);
    }

    public function showPhoto(Request $request, string $id)
    {
        if ($request->user()->role !== 'admin') {
            return response()->json([
                'message' => 'Hanya admin yang dapat melihat foto pengaduan.'
            ], 403);
        }

        $complaint = Complaint::find($id);

        if (!$complaint || !$complaint->photo) {
            return response()->json([
                'message' => 'Foto pengaduan tidak ditemukan.'
            ], 404);
        }

        $disk = Storage::disk('public');

        if (!$disk->exists($complaint->photo)) {
            return response()->json([
                'message' => 'File foto tidak ditemukan.'
            ], 404);
        }

        return response()->file($disk->path($complaint->photo), [
            'Content-Type' => $disk->mimeType($complaint->photo),
        ]);
    }
    public function destroy(Request $request, string $id)
    {
        if ($request->user()->role !== 'admin') {
            return response()->json([
                'message' => 'Hanya admin yang dapat menghapus pengaduan.'
            ], 403);
        }

        $complaint = Complaint::find($id);

        if (!$complaint) {
            return response()->json([
                'message' => 'Data pengaduan tidak ditemukan.'
            ], 404);
        }

        if ($complaint->photo) {
            Storage::disk('public')->delete($complaint->photo);
        }

        $complaint->delete();

        return response()->json([
            'message' => 'Pengaduan berhasil dihapus.'
        ]);
    }
}
