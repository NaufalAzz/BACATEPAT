<?php

namespace App\Services;

class ProductionConfiguration
{
    public function issues(): array
    {
        $issues = [];
        if (config('app.debug') !== false) $issues[] = 'APP_DEBUG must be false';
        $key = (string) config('app.key');
        $decoded = str_starts_with($key, 'base64:') ? base64_decode(substr($key, 7), true) : $key;
        if (!is_string($decoded) || strlen($decoded) !== 32) $issues[] = 'APP_KEY must be an existing valid 32-byte key';
        if (!$this->https((string) config('app.url'))) $issues[] = 'APP_URL must be a non-loopback HTTPS URL';
        $connection = config('database.connections.'.config('database.default'), []);
        foreach (['host', 'database', 'username', 'password'] as $name) {
            if (trim((string) ($connection[$name] ?? '')) === '') $issues[] = 'DB_'.strtoupper($name).' is required';
        }
        if (in_array($connection['username'] ?? '', ['root', 'postgres'], true)) $issues[] = 'DB_USERNAME must be a restricted application user';
        $origins = config('cors.allowed_origins', []);
        if (!$origins) $issues[] = 'WEB_ORIGINS requires an explicit HTTPS allowlist';
        foreach ($origins as $origin) {
            if (!$this->https($origin) || !in_array(parse_url($origin, PHP_URL_PATH), [null, '', '/'], true)) {
                $issues[] = 'WEB_ORIGINS must contain only HTTPS origins without paths or wildcards';
                break;
            }
        }
        if (config('filesystems.disks.local.root') !== storage_path('app/private')) $issues[] = 'Private recording storage must remain outside the public webroot';
        try { app(RecordingRetention::class)->validate(); }
        catch (\InvalidArgumentException $error) { $issues[] = $error->getMessage(); }
        if ((config('recordings.delete_enabled') || config('recordings.notify_enabled')) && config('recordings.policy_approved') !== true) {
            $issues[] = 'Retention activation requires explicit owner approval';
        }
        if (config('recordings.notify_enabled') === true) {
            $mailer = config('mail.mailers.'.config('mail.default'), []);
            if (!in_array($mailer['transport'] ?? '', ['smtp', 'ses', 'postmark', 'resend'], true)
                || !filter_var(config('mail.from.address'), FILTER_VALIDATE_EMAIL)
                || (($mailer['transport'] ?? '') === 'smtp' && empty($mailer['host']))) {
                $issues[] = 'Retention notices require configured delivery mail and sender';
            }
        }
        return $issues;
    }

    private function https(string $url): bool
    {
        $parts = parse_url($url);
        return is_array($parts) && ($parts['scheme'] ?? '') === 'https' && !empty($parts['host'])
            && !in_array(strtolower($parts['host']), ['localhost', '127.0.0.1', '[::1]', '::1', '10.0.2.2', '*'], true)
            && !str_ends_with(strtolower($parts['host']), '.localhost')
            && !isset($parts['user']) && !isset($parts['pass'])
            && !isset($parts['query']) && !isset($parts['fragment']) && !str_contains($parts['host'], '*');
    }
}
