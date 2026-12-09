<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('role')->default('tenant')->after('password');
        });

        DB::table('users')
            ->where('email', 'admin@kostmanage.com')
            ->update(['role' => 'admin']);

        DB::table('users')
            ->whereIn('id', function ($query) {
                $query->select('user_id')->from('tenants');
            })
            ->update(['role' => 'tenant']);
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('role');
        });
    }
};
