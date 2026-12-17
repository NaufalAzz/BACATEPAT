<?php

namespace App\Http\Middleware;

use App\Services\DemoWorkspace;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Carbon;

class DemoGuard
{
    public function handle(Request $request, Closure $next)
    {
        $user = $request->user();
        if (! str_starts_with($user->username, 'public-demo-')) return $next($request);
        $session = app(DemoWorkspace::class)->sessionFor($user->id);
        abort_unless(config('demo.enabled') && $session && Carbon::parse($session->expires_at)->isFuture(), 401, 'Sesi demo telah berakhir.');
        abort_unless(($session->role === 'guru' ? $session->teacher_user_id : $session->student_user_id) == $user->id, 403);
        $path = $request->path();
        $privateAttachmentRead = $request->isMethod('GET')
            && preg_match('#^api/v1/lampiran/[0-9a-fA-F-]{36}$#D', $path);
        abort_if(preg_match('#^api/v1/(?:learning-audio|siswa/rekaman)#', $path)
            || (preg_match('#^api/v1/lampiran(?:/|$)#', $path) && !$privateAttachmentRead),
            403, 'Fitur ini tidak tersedia dalam mode demo.');
        if ($request->isMethod('GET')) return $next($request);
        $route = preg_replace('#^api/v1/#', '', $path);
        if (in_array($route, ['auth/logout', 'auth/demo/reset'], true)) return $next($request);
        if ($session->role === 'siswa') {
            $allowed = preg_match('#^siswa/(?:materi/[0-9]+/selesai|latihan/mulai|latihan/[0-9]+/(?:jawaban|selesai)|diagnostik/mulai|diagnostik/hasil/[0-9]+/(?:jawaban|selesai)|tugas/[0-9]+/mulai)$#', $route);
            abort_unless($allowed && $request->isMethod('POST'), 403, 'Aksi ini tidak tersedia dalam mode demo.');
        } else {
            $allowed = preg_match('#^guru/(?:materi(?:/[0-9]+(?:/status)?)?|soal(?:/[0-9]+(?:/review)?)?|ai/permintaan/[0-9]+/simpan|penilaian-esai/(?:practice|diagnostic)/[0-9]+)$#', $route);
            abort_unless($allowed && in_array($request->method(), ['POST', 'PUT', 'PATCH'], true),
                403, 'Aksi ini hanya dapat dilihat dalam mode demo.');
            if ($request->isMethod('POST') && $route === 'guru/materi') {
                abort_if(DB::table('materials')->where('teacher_id', $user->id)->count() >= 12 + config('demo.max_created_materials'), 429,
                    'Batas draf demo tercapai. Atur ulang ruang demo untuk mulai lagi.');
            }
            if ($request->isMethod('POST') && $route === 'guru/soal') {
                abort_if(DB::table('questions')->where('teacher_id', $user->id)->count() >= 80 + config('demo.max_created_questions'), 429,
                    'Batas soal demo tercapai. Atur ulang ruang demo untuk mulai lagi.');
            }
            if ($request->isMethod('POST') && preg_match('#^guru/ai/permintaan/[0-9]+/simpan$#', $route)) {
                abort_if(DB::table('materials')->where('teacher_id', $user->id)->count() >= 12 + config('demo.max_created_materials')
                    || DB::table('questions')->where('teacher_id', $user->id)->count() >= 80 + config('demo.max_created_questions'), 429,
                    'Batas draf demo tercapai.');
            }
        }
        return $next($request);
    }
}
