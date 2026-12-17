<?php

namespace App\Http\Controllers;

use App\Services\DemoWorkspace;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Carbon;

class DemoController
{
    public function availability()
    {
        return ['data' => ['available' => config('demo.enabled') && Schema::hasTable('demo_sessions')]];
    }

    public function start(Request $request, DemoWorkspace $workspaces)
    {
        $data = $request->validate(['role' => 'required|in:guru,siswa']);
        abort_unless(Schema::hasTable('demo_sessions'), 503, 'Mode demo belum siap.');
        $created = $workspaces->start($data['role']);
        $profile = (new AuthController)->profile($created['user']);
        return response()->json(['data' => ['token' => $created['token'], 'user' => $profile]], 201);
    }

    public function reset(Request $request, DemoWorkspace $workspaces)
    {
        $session = $workspaces->sessionFor($request->user()->id);
        abort_unless($session && Carbon::parse($session->expires_at)->isFuture(), 401);
        $role = $session->role;
        $workspaces->purge($session);
        $created = $workspaces->start($role);
        return ['data' => ['token' => $created['token'], 'user' => (new AuthController)->profile($created['user'])]];
    }
}
