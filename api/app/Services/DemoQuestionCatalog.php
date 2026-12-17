<?php

namespace App\Services;

final class DemoQuestionCatalog
{
    public const TARGETS = [
        'multiple_choice' => 25, 'oral_reading' => 10, 'short_answer' => 8,
        'essay' => 7, 'audio_comprehension' => 8, 'word_arrangement' => 8,
        'matching' => 7, 'true_false' => 7,
    ];

    public static function all(array $audioIds): array
    {
        $questions = [];
        $add = static function (string $type, string $aspect, int $level, string $prompt,
            array $assessment = [], array $options = [], ?string $correct = null, ?string $stimulus = null,
            ?string $target = null) use (&$questions): void {
            $questions[] = compact('type', 'aspect', 'level', 'prompt', 'assessment', 'options', 'correct', 'stimulus', 'target');
        };

        $multipleChoice = [
            ['huruf',1,'Huruf pertama pada kata apel adalah ...','a',['a','i','u']],
            ['huruf',1,'Kata buku dimulai dengan huruf ...','b',['b','d','p']],
            ['huruf',1,'Huruf pertama pada kata sapu adalah ...','s',['s','m','t']],
            ['huruf',1,'Kata meja dimulai dengan huruf ...','m',['m','n','w']],
            ['huruf',1,'Huruf terakhir pada kata ikan adalah ...','n',['n','k','a']],
            ['huruf',1,'Huruf terakhir pada kata atap adalah ...','p',['p','a','t']],
            ['huruf',2,'Kata bola dan buku sama-sama dimulai dengan huruf ...','b',['b','d','p']],
            ['huruf',2,'Huruf pertama pada kata roti adalah ...','r',['r','t','l']],
            ['huruf',2,'Huruf terakhir pada kata pensil adalah ...','l',['l','i','p']],
            ['suku_kata',1,'Suku kata pertama pada kata baju adalah ...','ba',['ba','bu','ju']],
            ['suku_kata',1,'Kata bibi dimulai dengan suku kata ...','bi',['bi','ba','bu']],
            ['suku_kata',1,'Suku kata pertama pada kata buku adalah ...','bu',['bu','be','ku']],
            ['suku_kata',1,'Kata mata dapat dibagi menjadi ...','ma-ta',['ma-ta','mat-a','m-at-a']],
            ['suku_kata',2,'Suku kata terakhir pada kata sepatu adalah ...','tu',['tu','se','pa']],
            ['suku_kata',2,'Kata kelapa tersusun dari ...','ke-la-pa',['ke-la-pa','kel-a-pa','ke-lap-a']],
            ['kata',1,'Benda yang memiliki halaman untuk dibaca adalah ...','buku',['buku','bola','baju']],
            ['kata',1,'Kata untuk benda yang dipakai di kaki adalah ...','sepatu',['sepatu','meja','pintu']],
            ['kata',1,'Nama benda untuk menyimpan air minum adalah ...','botol',['botol','kapur','roti']],
            ['kata',2,'Kata yang sesuai untuk benda di ruang kelas adalah ...','papan',['papan','ombak','kebun']],
            ['kata',2,'Benda yang digunakan untuk menulis adalah ...','pensil',['pensil','piring','payung']],
            ['kalimat',1,'Pilih kalimat dengan urutan kata yang tepat.','Ibu membaca buku.',['Ibu membaca buku.','Buku ibu membaca.','Membaca buku ibu.']],
            ['kalimat',1,'Kalimat yang menceritakan kegiatan membaca adalah ...','Rani membaca cerita.',['Rani membaca cerita.','Cerita Rani membaca.','Membaca Rani cerita.']],
            ['kalimat',2,'Pilih kalimat yang menjelaskan kegiatan di sekolah.','Siswa merapikan buku.',['Siswa merapikan buku.','Buku siswa merapikan.','Merapikan siswa buku.']],
            ['kalimat',2,'Kalimat yang susunannya benar adalah ...','Ayah menyiram tanaman.',['Ayah menyiram tanaman.','Tanaman ayah menyiram.','Menyiram tanaman ayah.']],
            ['kalimat',2,'Kata yang tepat untuk melengkapi: Nisa ... pintu kelas.','membuka',['membuka','hijau','pagi']],
        ];
        foreach ($multipleChoice as [$aspect, $level, $prompt, $correct, $options]) {
            $add('multiple_choice', $aspect, $level, $prompt, ['skor_maksimal' => 100], $options, $correct);
        }

        foreach ([
            ['huruf',1,'Bacalah huruf dan kata ini dengan perlahan.','a','Amati huruf a pada kata apel.'],
            ['huruf',2,'Bacalah dua kata berikut dengan jelas.','buku dan bola','Perhatikan huruf awal pada kedua kata.'],
            ['suku_kata',1,'Bacalah suku kata berikut satu demi satu.','ba, bi, bu','Berhenti sejenak di antara suku kata.'],
            ['suku_kata',2,'Bacalah kata dengan memperhatikan setiap suku katanya.','kelapa','Kata ini dapat dibaca ke-la-pa.'],
            ['kata',1,'Bacalah nama benda berikut dengan suara nyaman.','buku','Baca dari kiri ke kanan.'],
            ['kata',2,'Bacalah kata benda berikut sampai selesai.','sepeda','Perhatikan suku kata se-pe-da.'],
            ['kalimat',1,'Bacalah kalimat pendek berikut.','Ibu membaca buku.','Gunakan jeda di akhir kalimat.'],
            ['kalimat',2,'Bacalah kalimat kegiatan ini dengan runtut.','Rani merapikan meja.','Baca setiap kata sesuai urutannya.'],
            ['kalimat',2,'Bacalah kalimat berikut dengan intonasi wajar.','Ayah menyiram tanaman.','Tarik napas sebelum mulai.'],
            ['kata',2,'Bacalah nama benda di kelas ini.','penghapus','Kamu boleh membaca per suku kata.'],
        ] as [$aspect, $level, $prompt, $target, $stimulus]) {
            $add('oral_reading', $aspect, $level, $prompt, ['skor_maksimal' => 100], [], null, $stimulus, $target);
        }

        foreach ([
            ['huruf',1,'Tuliskan huruf pertama pada kata meja.',['m']],
            ['huruf',2,'Tuliskan huruf terakhir pada kata ikan.',['n']],
            ['suku_kata',1,'Tuliskan suku kata pertama pada kata baju.',['ba']],
            ['suku_kata',2,'Tuliskan suku kata terakhir pada kata sepatu.',['tu']],
            ['kata',1,'Lengkapi kata ini: bu-u.',['buku']],
            ['kata',2,'Tuliskan nama benda yang dipakai untuk membaca.',['buku']],
            ['kalimat',1,'Lengkapi: Ibu ... buku.',['membaca']],
            ['kalimat',2,'Tuliskan kata yang hilang: Siswa merapikan ....',['meja','buku']],
        ] as [$aspect, $level, $prompt, $answers]) {
            $add('short_answer', $aspect, $level, $prompt, ['skor_maksimal' => 100, 'jawaban' => $answers]);
        }

        foreach ([
            ['suku_kata',1,'Ceritakan cara menemukan suku kata awal pada sebuah kata.','Saya membaca bunyi pertama yang membentuk kata itu.'],
            ['huruf',2,'Bandingkan huruf awal dan huruf akhir pada kata buku.','Huruf awal buku adalah b dan huruf akhirnya u.'],
            ['suku_kata',1,'Jelaskan cara membaca kata baju per suku kata.','Saya membaca ba lalu ju.'],
            ['suku_kata',2,'Tuliskan cara membagi kata kelapa menjadi suku kata.','Kata kelapa dibaca ke-la-pa.'],
            ['kata',1,'Ceritakan satu benda di rumah dan kegunaannya.','Buku digunakan untuk dibaca.'],
            ['kata',2,'Jelaskan perbedaan kegunaan pensil dan penghapus.','Pensil untuk menulis dan penghapus untuk menghapus tulisan.'],
            ['kalimat',2,'Buat satu kalimat tentang kegiatan merapikan kelas.','Siswa merapikan buku di kelas.'],
        ] as [$aspect, $level, $prompt, $example]) {
            $add('essay', $aspect, $level, $prompt, [
                'skor_maksimal' => 100, 'contoh_jawaban' => $example,
                'rubrik' => 'Nilai ketepatan isi (0–60) dan kejelasan kalimat (0–40). Jawaban dengan susunan sendiri tetap diterima bila sesuai tujuan.',
            ]);
        }

        $audioItems = [
            ['huruf',1,'Dengarkan bunyi huruf, lalu pilih huruf yang sesuai.','a',['a','i','u'],'a'],
            ['huruf',1,'Dengarkan nama huruf dan pilih tulisannya.','b',['b','d','p'],'b'],
            ['huruf',2,'Dengarkan bunyi awal, lalu pilih huruf yang terdengar.','m',['m','n','w'],'m'],
            ['huruf',2,'Dengarkan bunyi huruf, lalu tentukan jawabannya.','s',['s','t','r'],'s'],
            ['huruf',1,'Dengarkan nama huruf, lalu pilih huruf yang sama.','b',['b','d','p'],'b'],
            ['suku_kata',2,'Dengarkan bunyi awal kata, lalu pilih hurufnya.','s',['s','m','t'],'s'],
            ['kata',1,'Dengarkan kata, lalu pilih tulisan yang sesuai.','buku',['buku','bola','baju'],'b'],
            ['huruf',1,'Dengarkan nama huruf, lalu pilih huruf yang sama.','a',['a','i','u'],'a'],
        ];
        foreach ($audioItems as [$aspect, $level, $prompt, $answer, $options, $sample]) {
            $add('audio_comprehension', $aspect, $level, $prompt,
                ['skor_maksimal' => 100, 'audio_id' => $audioIds[$sample]], $options, $answer,
                null);
        }

        foreach ([
            ['huruf',1,'Susun kata berikut menjadi kalimat.','Ibu baca buku.'],
            ['huruf',2,'Susun kata berikut menjadi kalimat yang runtut.','Rani baca buku.'],
            ['suku_kata',1,'Susun kata menjadi kalimat.','Budi bawa bola.'],
            ['suku_kata',2,'Susun kata agar menjadi kalimat lengkap.','Nisa membaca cerita.'],
            ['kata',1,'Susun kata menjadi kalimat tentang buku.','Alya membuka buku.'],
            ['kata',2,'Susun kata menjadi kalimat yang masuk akal.','Siswa membawa pensil.'],
            ['kalimat',1,'Susun kata berikut dengan urutan yang tepat.','Ibu menata meja.'],
            ['kalimat',2,'Susun kata menjadi kalimat kegiatan di kelas.','Murid merapikan kelas.'],
        ] as [$aspect, $level, $prompt, $answer]) {
            $add('word_arrangement', $aspect, $level, $prompt,
                ['skor_maksimal' => 100, 'jawaban' => [$answer]]);
        }

        foreach ([
            ['huruf',1,'Pasangkan suku kata awal dengan kata yang sesuai.',[['bu','buku'],['bo','bola']]],
            ['huruf',2,'Pasangkan kata dengan huruf awalnya.',[['meja','m'],['roti','r']]],
            ['suku_kata',1,'Pasangkan suku kata dengan kata yang diawali suku kata itu.',[['ba','baju'],['bi','bibi']]],
            ['suku_kata',2,'Pasangkan kata dengan suku kata akhirnya.',[['sepatu','tu'],['kelapa','pa']]],
            ['kata',1,'Pasangkan benda dengan kegunaannya.',[['buku','dibaca'],['pensil','menulis']]],
            ['kata',2,'Pasangkan kegiatan dengan benda yang digunakan.',[['menyiram','air'],['menghapus','penghapus']]],
            ['kalimat',2,'Pasangkan pelaku dengan kegiatan yang sesuai.',[['Ibu','membaca'],['Ayah','menyiram']]],
        ] as [$aspect, $level, $prompt, $pairs]) {
            $add('matching', $aspect, $level, $prompt, ['skor_maksimal' => 100, 'pasangan' => array_map(
                static fn ($pair) => ['kiri' => $pair[0], 'kanan' => $pair[1]], $pairs)]);
        }

        foreach ([
            ['huruf',1,'Kata apel dimulai dengan huruf a.','Benar'],
            ['huruf',2,'Huruf terakhir pada kata buku adalah b.','Salah'],
            ['suku_kata',1,'Kata baju dimulai dengan suku kata ba.','Benar'],
            ['suku_kata',2,'Kata kelapa terdiri dari dua suku kata.','Salah'],
            ['kata',1,'Buku dapat digunakan untuk dibaca.','Benar'],
            ['kata',2,'Pensil digunakan untuk menghapus tulisan.','Salah'],
            ['kalimat',2,'Kalimat biasanya dimulai dengan huruf kapital.','Benar'],
        ] as [$aspect, $level, $prompt, $correct]) {
            $add('true_false', $aspect, $level, $prompt, ['skor_maksimal' => 100], ['Benar', 'Salah'], $correct);
        }

        return $questions;
    }
}
