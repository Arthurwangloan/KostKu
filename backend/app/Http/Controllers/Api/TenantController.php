<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Tenant;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;

class TenantController extends Controller
{
    public function profile(Request $request)
    {
        if ($request->user()->role !== 'tenant') {
            return response()->json([
                'message' => 'Akses hanya untuk penghuni.',
            ], 403);
        }

        $tenant = Tenant::with([
            'user',
            'rentals' => function ($query) {
                $query->where('status', 'active')
                    ->with('room')
                    ->latest();
            },
        ])->where('user_id', $request->user()->id)->first();

        if (!$tenant) {
            return response()->json([
                'message' => 'Profil penghuni tidak ditemukan.',
            ], 404);
        }

        return response()->json([
            'message' => 'Profil penghuni berhasil diambil.',
            'data' => $tenant,
        ], 200);
    }

    public function index()
    {
        $tenants = Tenant::with('user')->get();

        return response()->json([
            'message' => 'Data penghuni berhasil diambil.',
            'data' => $tenants,
        ], 200);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|unique:users,email',
            'password' => 'required|string|min:8',
            'phone' => 'required|string|max:20',
            'address' => 'required|string',
            'identity_number' => 'required|string|max:50|unique:tenants,identity_number',
        ]);

        $tenant = DB::transaction(function () use ($validated) {
            $user = User::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'password' => Hash::make($validated['password']),
                'role' => 'tenant',
            ]);

            return Tenant::create([
                'user_id' => $user->id,
                'phone' => $validated['phone'],
                'address' => $validated['address'],
                'identity_number' => $validated['identity_number'],
            ]);
        });

        return response()->json([
            'message' => 'Penghuni berhasil ditambahkan.',
            'data' => Tenant::with('user')->find($tenant->id),
        ], 201);
    }

    public function show(string $id)
    {
        $tenant = Tenant::with('user')->find($id);

        if (!$tenant) {
            return response()->json([
                'message' => 'Data penghuni tidak ditemukan.',
            ], 404);
        }

        return response()->json([
            'message' => 'Detail penghuni berhasil diambil.',
            'data' => $tenant,
        ], 200);
    }

    public function update(Request $request, string $id)
    {
        $tenant = Tenant::with('user')->find($id);

        if (!$tenant) {
            return response()->json([
                'message' => 'Data penghuni tidak ditemukan.',
            ], 404);
        }

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'email' => 'sometimes|required|email|unique:users,email,' . $tenant->user_id,
            'password' => 'sometimes|required|string|min:8',
            'phone' => 'sometimes|required|string|max:20',
            'address' => 'sometimes|required|string',
            'identity_number' => 'sometimes|required|string|max:50|unique:tenants,identity_number,' . $tenant->id,
        ]);

        DB::transaction(function () use ($tenant, $validated) {
            $userData = [];

            foreach (['name', 'email'] as $field) {
                if (isset($validated[$field])) {
                    $userData[$field] = $validated[$field];
                }
            }

            if (isset($validated['password'])) {
                $userData['password'] = Hash::make($validated['password']);
            }

            if (!empty($userData)) {
                $tenant->user->update($userData);
            }

            $tenantData = [];

            foreach (['phone', 'address', 'identity_number'] as $field) {
                if (array_key_exists($field, $validated)) {
                    $tenantData[$field] = $validated[$field];
                }
            }

            if (!empty($tenantData)) {
                $tenant->update($tenantData);
            }
        });

        return response()->json([
            'message' => 'Data penghuni berhasil diperbarui.',
            'data' => Tenant::with('user')->find($tenant->id),
        ], 200);
    }

    public function destroy(string $id)
    {
        $tenant = Tenant::find($id);

        if (!$tenant) {
            return response()->json([
                'message' => 'Data penghuni tidak ditemukan.',
            ], 404);
        }

        if ($tenant->rentals()->exists() || $tenant->complaints()->exists()) {
            return response()->json([
                'message' => 'Penghuni tidak dapat dihapus karena masih memiliki riwayat sewa atau pengaduan.',
            ], 409);
        }

        $user = User::find($tenant->user_id);

        DB::transaction(function () use ($tenant, $user) {
            $tenant->delete();

            if ($user) {
                $user->delete();
            }
        });

        return response()->json([
            'message' => 'Data penghuni berhasil dihapus.',
        ], 200);
    }
}

