<?php

namespace App\Services;

use App\Mail\RecordingExpiryNotice;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;

class RecordingRetention
{
    public function validate(): void
    {
        foreach (['policy_approved', 'delete_enabled', 'notify_enabled'] as $key) {
            if (!is_bool(config('recordings.'.$key))) throw new \InvalidArgumentException('Invalid recordings.'.$key);
        }
        foreach (['pending_days', 'reviewed_days', 'notice_days'] as $key) {
            $value = config('recordings.'.$key);
            if (filter_var($value, FILTER_VALIDATE_INT) === false || $value < 1 || $value > 3650) {
                throw new \InvalidArgumentException('Invalid recordings.'.$key);
            }
        }
        if (!in_array(config('recordings.reviewed_mode'), ['teacher', 'fixed'], true)) {
            throw new \InvalidArgumentException('Invalid recordings.reviewed_mode');
        }
    }

    public function reviewedDeadline(int $teacherDays): string
    {
        $this->validate();
        $days = config('recordings.reviewed_mode') === 'fixed' ? (int) config('recordings.reviewed_days') : $teacherDays;
        if ($days < 1 || $days > 3650) throw new \InvalidArgumentException('Invalid teacher recording retention.');
        return CarbonImmutable::today()->addDays($days)->toDateString();
    }

    public function pendingDeadline(): ?string
    {
        $this->validate();
        return config('recordings.policy_approved') === true
            ? CarbonImmutable::today()->addDays((int) config('recordings.pending_days'))->toDateString() : null;
    }

    protected function sendNotice(string $email, int $id, string $expiry, int $noticeDays): void
    {
        try {
            $sent = Mail::to($email)->send(new RecordingExpiryNotice($id, $expiry, $noticeDays));
        } catch (\Throwable $error) {
            throw new \RuntimeException('Retention notice delivery failed; no deletion for this recording.', 0, $error);
        }
        if ($sent === null) throw new \RuntimeException('Notice was not accepted by the mail transport; deletion remains blocked.');
    }

    public function query()
    {
        return DB::table('voice_recordings as r')->join('students as s', 's.id', '=', 'r.student_id')
            ->leftJoin('diagnostic_attempts as d', 'd.id', '=', 'r.diagnostic_attempt_id')
            ->leftJoin('practice_attempts as p', 'p.id', '=', 'r.practice_attempt_id')
            ->join('classes as c', 'c.id', '=', DB::raw('COALESCE(d.class_id,p.class_id)'))
            ->join('users as t', 't.id', '=', 'c.teacher_id')
            ->leftJoin('audio_evaluations as e', 'e.recording_id', '=', 'r.id')
            ->whereNotNull('r.private_storage_path')
            ->select(['r.*', 't.email as teacher_email', 't.audio_retention_days', 'e.evaluated_at']);
    }

    public function expiry(object $row): CarbonImmutable
    {
        if ($row->delete_after) return CarbonImmutable::parse($row->delete_after)->startOfDay();
        $reviewed = $row->evaluated_at !== null;
        $days = $reviewed
            ? (config('recordings.reviewed_mode') === 'fixed' ? config('recordings.reviewed_days') : $row->audio_retention_days)
            : config('recordings.pending_days');
        return CarbonImmutable::parse($reviewed ? $row->evaluated_at : $row->submitted_at)
            ->startOfDay()->addDays((int) $days);
    }

    public function run(bool $execute = false, bool $notify = false): array
    {
        $this->validate();
        if (($execute || $notify) && config('recordings.policy_approved') !== true) {
            throw new \RuntimeException('Retention policy is not approved. No data changed.');
        }
        if ($execute && config('recordings.delete_enabled') !== true) {
            throw new \RuntimeException('Retention deletion is disabled. No data changed.');
        }
        $transport = config('mail.mailers.'.config('mail.default').'.transport');
        if ($notify && (config('recordings.notify_enabled') !== true || !in_array($transport, ['smtp', 'ses', 'postmark', 'resend'], true))) {
            throw new \RuntimeException('Retention notifications require approval, enablement, and a delivery mail transport.');
        }
        if (!Schema::hasColumns('voice_recordings', ['retention_notified_at', 'retention_notice_for', 'retention_notice_days'])) {
            throw new \RuntimeException('Retention notice migration is required; no data changed.');
        }
        $report = ['mode' => $execute ? 'execute' : ($notify ? 'notify' : 'dry-run'), 'deleted' => 0, 'notified' => 0, 'records' => []];
        $this->query()->chunkById(100, function ($rows) use ($execute, $notify, &$report) {
            foreach ($rows as $candidate) {
                DB::transaction(function () use ($candidate, $execute, $notify, &$report) {
                    // Recheck after locking: evaluation, manual deletion and concurrent cleanup may have changed the row.
                    DB::table('voice_recordings')->where('id', $candidate->id)->lockForUpdate()->first();
                    $row = $this->query()->where('r.id', $candidate->id)->first();
                    if (!$row) return;
                    $expiry = $this->expiry($row);
                    $noticeDays = (int) config('recordings.notice_days');
                    $warn = CarbonImmutable::today()->addDays($noticeDays)->greaterThanOrEqualTo($expiry);
                    $noticed = $row->retention_notice_for === $expiry->toDateString() && $row->retention_notified_at !== null
                        && $row->retention_notice_days !== null && $row->retention_notice_days >= 1;
                    $action = 'keep';
                    if ($warn && !$noticed) {
                        $action = 'needs_notice';
                        if ($notify && filter_var($row->teacher_email, FILTER_VALIDATE_EMAIL)) {
                            $this->sendNotice($row->teacher_email, $row->id, $expiry->toDateString(), $noticeDays);
                            DB::table('voice_recordings')->where('id', $row->id)->update([
                                'retention_notified_at' => now(), 'retention_notice_for' => $expiry->toDateString(),
                                'retention_notice_days' => $noticeDays, 'delete_after' => $expiry->toDateString(),
                            ]);
                            $report['notified']++;
                            $action = 'notice_sent';
                        }
                    }
                    if ($noticed && CarbonImmutable::today()->greaterThanOrEqualTo($expiry)) {
                        $graceDays = max($noticeDays, (int) $row->retention_notice_days);
                        $ready = CarbonImmutable::now()->greaterThanOrEqualTo(CarbonImmutable::parse($row->retention_notified_at)->addDays($graceDays));
                        $action = $ready ? 'eligible' : 'notice_grace';
                        if ($ready && $execute) {
                            if (!preg_match('~\Arecordings/[a-zA-Z0-9][a-zA-Z0-9._-]*\z~', $row->private_storage_path)) {
                                throw new \RuntimeException('Unsafe recording storage path; deletion refused.');
                            }
                            $disk = Storage::disk('local');
                            if ($disk->exists($row->private_storage_path) && !$disk->delete($row->private_storage_path)) {
                                throw new \RuntimeException('Recording file deletion failed; retry required.');
                            }
                            DB::table('voice_recordings')->where('id', $row->id)->update([
                                'private_storage_path' => null, 'status' => 'file_deleted', 'file_deleted_at' => now(),
                            ]);
                            $report['deleted']++;
                            $action = 'deleted';
                        }
                    }
                    $report['records'][] = ['recording_id' => $row->id, 'phase' => $row->evaluated_at ? 'reviewed' : 'pending',
                        'expires_on' => $expiry->toDateString(), 'action' => $action];
                });
            }
        }, 'r.id', 'id');
        return $report;
    }
}
