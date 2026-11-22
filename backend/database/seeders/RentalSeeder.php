<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Rental;
use App\Models\Room;

class RentalSeeder extends Seeder
{
    public function run(): void
    {
        Rental::updateOrCreate(
            [
                'tenant_id' => 1,
                'room_id' => 1,
            ],
            [
                'start_date' => '2026-11-22',
                'end_date' => null,
                'status' => 'active',
            ]
        );

        Room::where('id', 1)->update([
            'status' => 'occupied',
        ]);
    }
}
