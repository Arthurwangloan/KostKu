<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Complaint;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ComplaintController extends Controller
{
    public function index()
    {
        $complaints = Complaint::with('tenant.user')->latest()->get();

        return response()->json([
            'message' => 'Data pengaduan berhasil diambil.',
            'data' => $complaints
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'tenant_id' => 'required|exists:tenants,id',
            'title' => 'required|string|max:150',
            'category' => 'required|string|max:100',
            'description' => 'required|string',
            'photo' => 'nullable|image|mimes:jpg,jpeg,png|max:2048',
        ]);

        if ($request->hasFile('photo')) {
            $validated['photo'] = $request->file('photo')
                ->store('complaint-photos', 'public');
        }

        $complaint = Complaint::create($validated);

        return response()->json([
            'message' => 'Pengaduan berhasil ditambahkan.',
            'data' => $complaint
        ], 201);
    }

    public function show(string $id)
    {
        $complaint = Complaint::with('tenant.user')->find($id);

        if (!$complaint) {
            return response()->json([
                'message' => 'Data pengaduan tidak ditemukan.'
            ], 404);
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

        $validated = $request->validate([
            'title' => 'sometimes|required|string|max:150',
            'category' => 'sometimes|required|string|max:100',
            'description' => 'sometimes|required|string',
            'status' => 'sometimes|in:waiting,processing,completed',
            'admin_response' => 'nullable|string',
            'photo' => 'nullable|image|mimes:jpg,jpeg,png|max:2048',
        ]);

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
            'data' => $complaint
        ]);
    }

    public function destroy(string $id)
    {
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
