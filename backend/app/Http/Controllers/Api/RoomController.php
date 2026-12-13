<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Room;
use Illuminate\Http\Request;

class RoomController extends Controller
{
    public function index()
    {
        $rooms = Room::all();

        return response()->json([
            'message' => 'Data kamar berhasil diambil.',
            'data' => $rooms,
        ], 200);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'room_number' => 'required|string|max:255|unique:rooms,room_number',
            'price' => 'required|numeric|min:0',
            'facilities' => 'nullable|string',
            'description' => 'nullable|string',
            'status' => 'required|in:empty,occupied,maintenance',
        ]);

        $room = Room::create($validated);

        return response()->json([
            'message' => 'Kamar berhasil ditambahkan.',
            'data' => $room,
        ], 201);
    }

    public function show(string $id)
    {
        $room = Room::find($id);

        if (!$room) {
            return response()->json([
                'message' => 'Data kamar tidak ditemukan.',
            ], 404);
        }

        return response()->json([
            'message' => 'Detail kamar berhasil diambil.',
            'data' => $room,
        ], 200);
    }

    public function update(Request $request, string $id)
    {
        $room = Room::find($id);

        if (!$room) {
            return response()->json([
                'message' => 'Data kamar tidak ditemukan.',
            ], 404);
        }

        $validated = $request->validate([
            'room_number' => 'sometimes|required|string|max:255|unique:rooms,room_number,' . $id,
            'price' => 'sometimes|required|numeric|min:0',
            'facilities' => 'sometimes|nullable|string',
            'description' => 'sometimes|nullable|string',
            'status' => 'sometimes|required|in:empty,occupied,maintenance',
        ]);

        $room->update($validated);

        return response()->json([
            'message' => 'Data kamar berhasil diperbarui.',
            'data' => $room,
        ], 200);
    }

    public function destroy(string $id)
    {
        $room = Room::find($id);

        if (!$room) {
            return response()->json([
                'message' => 'Data kamar tidak ditemukan.',
            ], 404);
        }

        $room->delete();

        return response()->json([
            'message' => 'Data kamar berhasil dihapus.',
        ], 200);
    }
}
