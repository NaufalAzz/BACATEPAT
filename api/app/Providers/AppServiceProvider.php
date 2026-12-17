<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Queue\Events\WorkerStarting;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        if ($this->app->environment('production')) {
            $issues = app(\App\Services\ProductionConfiguration::class)->issues();
            if ($issues) {
                config(['app.debug' => false]);
                throw new \RuntimeException('Production configuration incomplete: '.implode('; ', $issues));
            }
        }
        Event::listen(WorkerStarting::class, function (WorkerStarting $event) {
            if ($event->connectionName !== 'learning_audio' || !config('learning_audio.enabled')) return;
            $narration = app(\App\Services\LearningNarration::class);
            foreach (DB::table('questions')->where('review_status', 'approved')
                ->whereNotIn('teacher_id', DB::table('users')->where('username', 'like', 'public-demo-%')->select('id'))
                ->select('id', 'prompt', 'stimulus_text')->lazyById() as $question) {
                $narration->ensure($question->prompt);
                $narration->ensure($question->stimulus_text ?? '');
            }
        });
        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(5)->by('username:'.mb_strtolower((string) $request->string('username'))),
            Limit::perMinute(60)->by('ip:'.$request->ip()),
        ]);
        RateLimiter::for('demo', fn (Request $request) => [
            Limit::perMinute(2)->by('demo-ip:'.$request->ip()),
            Limit::perMinute(40)->by('demo-global'),
        ]);
        // Keep API throttles in a named, versioned namespace. The previous
        // implicit throttle key was only the user identifier, so stale timer
        // entries from older middleware/configuration could poison every API
        // route for that account. Gemini has its own persistent SQL limiter.
        RateLimiter::for('api', fn (Request $request) =>
            Limit::perMinute(str_starts_with($request->user()->username, 'public-demo-') ? config('demo.requests_per_minute') : 60)
                ->by('user:'.(string) $request->user()->getAuthIdentifier())
        );
    }
}
