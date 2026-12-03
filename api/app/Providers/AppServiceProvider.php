<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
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
        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(5)->by('username:'.mb_strtolower((string) $request->string('username'))),
            Limit::perMinute(60)->by('ip:'.$request->ip()),
        ]);
    }
}
