<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;

class RecordingExpiryNotice extends Mailable
{
    public function __construct(public int $recordingId, public string $expiresOn, public int $noticeDays) {}

    public function build(): static
    {
        return $this->subject('BacaTepat: masa simpan rekaman akan berakhir')
            ->html('<p>Rekaman #'.(int) $this->recordingId.' dijadwalkan kedaluwarsa pada '.e($this->expiresOn).'.</p>'
                .'<p>Penghapusan otomatis paling cepat '.$this->noticeDays.' hari setelah pemberitahuan ini. '
                .'Silakan tinjau rekaman melalui akun guru BacaTepat. Nilai, progres, dan riwayat pembelajaran tetap tersimpan.</p>');
    }
}
