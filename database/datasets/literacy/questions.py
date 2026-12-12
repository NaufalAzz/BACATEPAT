"""Original question entries, reviewed against the corresponding lesson."""

# material | prompt | accepted answer(s)
SHORT = '''
1|Tuliskan semua huruf vokal yang berbeda pada kata ibu, sesuai urutannya.|i u;i, u
2|Tuliskan huruf kecil dari G.|g
3|Huruf apa yang mengawali kata dadu?|d
4|Tuliskan huruf pertama pada kata payung.|p
5|Tuliskan huruf yang muncul dua kali pada kata mama.|m;a
6|Tuliskan huruf awal kata roti.|r
7|Tuliskan huruf terakhir pada kata kebun.|n
8|Pada kata pita dan peta, huruf i diganti dengan huruf apa?|e
9|Tuliskan huruf pertama pada nama Sari.|s
10|Tuliskan huruf kedua pada kata teman.|e
11|Gabungkan bu dan ku menjadi satu kata.|buku
12|Lengkapi ma-... agar menjadi madu. Tuliskan bagian yang hilang saja.|du
13|Tuliskan suku kata pertama pada kata siku.|si
14|Gabungkan ka dan yu menjadi satu kata.|kayu
15|Tuliskan suku kata terakhir pada ro-ti.|ti
16|Tuliskan bagian tengah dari se-pa-tu.|pa
17|Tuliskan konsonan terakhir pada bagian lam dalam lam-pu.|m
18|Gabungan dua huruf apa yang terdapat pada awal bagian nga dalam bu-nga?|ng
19|Tuliskan gabungan dua huruf pada awal kata nyala.|ny
20|Susun penggalan la dan bo menjadi nama benda untuk bermain.|bola
21|Benda untuk menghapus tulisan pensil disebut apa?|penghapus
22|Bagian tubuh yang membantu mendengar disebut apa?|telinga
23|Baca: Tono melompat. Tuliskan kata kegiatannya.|melompat
24|Baca: Bantal itu empuk. Tuliskan kata yang menjelaskan keadaan bantal.|empuk
25|Apa lawan kata kosong saat membicarakan isi gelas?|penuh
26|Baca: Ikan bernapas dengan insang. Dengan apa ikan bernapas?|insang
27|Baca daftar: jeruk, apel, pisang. Tuliskan buah yang berada di tengah.|apel
28|Baca: Sandal berada di bawah bangku. Tuliskan kata posisi sandal.|bawah;di bawah
29|Baca: Wati mengantre di depan loket. Ia menunggu giliran. Apa arti mengantre pada bacaan itu?|menunggu giliran
30|Lengkapi dengan satu kata: Kita memotong kertas menggunakan ....|gunting
31|Baca: Raka menyapu teras. Siapa yang menyapu teras?|Raka
32|Tanda baca apa yang mengakhiri kalimat berita?|titik;tanda titik
33|Kata tanya apa yang digunakan untuk menanyakan orang?|siapa
34|Baca: Basahi tangan, lalu gunakan sabun. Apa yang dilakukan lebih dahulu?|membasahi tangan;basahi tangan
35|Baca: Dini membaca di teras. Di mana Dini membaca?|teras;di teras
36|Baca: Sari mengambil apel, mencucinya, lalu memakannya. Apa yang dilakukan setelah mengambil apel?|mencuci apel;mencucinya
37|Baca: Pot jatuh karena tersenggol bola. Apa yang menyenggol pot?|bola
38|Baca: Beni membawa payung. Ia berjalan ke sekolah. Siapa yang dimaksud dengan ia?|Beni
39|Baca: Mila mengisi pot dengan tanah. Ia menanam biji dan menyiramnya. Apa yang ditanam Mila?|biji
40|Baca: Ada dua buku dan satu penggaris di tas. Berapa jumlah buku?|dua;2
'''.strip().splitlines()

# material | task | reference answer | content-specific scoring criteria
ESSAY = '''
1|Pada kata susu, vokal apa yang terlihat? Jelaskan berapa kali vokal itu muncul.|Vokal u muncul dua kali.|Menyebut u (50); menyebut dua kemunculan (50).
2|Jelaskan mengapa A dan a dapat dipasangkan meskipun bentuknya berbeda.|A adalah huruf kapital dan a adalah bentuk kecil dari huruf yang sama.|Menyebut kapital dan kecil (50); menjelaskan keduanya huruf yang sama (50).
3|Bagaimana kamu membedakan b dan d pada tulisan cetak?|Pada b, bulatan di kanan garis. Pada d, bulatan di kiri garis.|Letak bulatan b benar (50); letak bulatan d benar (50).
4|Jelaskan perbedaan posisi garis panjang pada huruf p dan q.|Garis panjang p berada di kiri bulatan, sedangkan pada q di kanan.|Penjelasan p tepat (50); penjelasan q tepat (50).
5|Jelaskan perbedaan bentuk m dan n pada huruf cetak yang dipelajari.|m memiliki dua lengkungan, sedangkan n memiliki satu lengkungan.|Dua lengkungan m (50); satu lengkungan n (50).
6|Bandingkan huruf pertama kata tas dan topi. Apa persamaannya?|Keduanya dimulai dengan huruf t.|Huruf t benar (50); menyatakan kedua kata memiliki awal yang sama (50).
7|Kata rumah dan ramah berbeda, tetapi huruf akhirnya sama. Jelaskan huruf akhir keduanya.|Rumah dan ramah sama-sama berakhir dengan h.|Menyebut h (50); menghubungkannya dengan kedua kata (50).
8|Jelaskan perubahan huruf dari kata pita menjadi peta.|Huruf i pada posisi kedua diganti e; huruf lainnya tetap.|Pergantian i ke e benar (60); posisi atau huruf lain tetap dijelaskan (40).
9|Perbaiki nama bima dan jelaskan bagian yang diubah.|Bima. Huruf pertama b menjadi B karena awal nama memakai kapital.|Penulisan Bima (50); alasan kapital di awal nama (50).
10|Mengapa kita perlu membaca sampai huruf terakhir ketika membandingkan ibu dan ikan?|Keduanya diawali i, tetapi huruf setelahnya berbeda sehingga katanya berbeda.|Persamaan huruf awal (30); perbedaan huruf berikutnya (40); kaitan dengan kata berbeda (30).
11|Jelaskan cara merangkai ba dan ju, lalu sebutkan kata hasilnya.|Baca ba lebih dahulu, lalu ju. Keduanya menjadi baju.|Urutan ba lalu ju (50); kata baju (50).
12|Bandingkan ma-ta dan ma-du. Bagian mana yang sama dan berbeda?|Bagian awal ma sama; bagian akhir ta dan du berbeda.|Persamaan ma (50); perbedaan ta dan du (50).
13|Jelaskan apa yang berubah ketika sa-pu menjadi su-su.|Bagian sa berubah menjadi su dan bagian pu berubah menjadi su.|Perubahan bagian pertama (50); perubahan bagian kedua (50).
14|Kaki dan kayu memiliki bagian awal yang sama. Sebutkan bagian itu dan bagian akhirnya.|Awalnya ka. Akhir kaki adalah ki, sedangkan akhir kayu adalah yu.|Awal ka (40); akhir ki (30); akhir yu (30).
15|Uraikan kata topi menjadi dua suku kata dan jelaskan urutannya.|To-pi. To dibaca lebih dahulu, kemudian pi.|Pemisahan to-pi (50); urutan benar (50).
16|Uraikan kata kamera menjadi suku kata. Berapa jumlah bagiannya?|Ka-me-ra, terdiri dari tiga suku kata.|Pemisahan benar (60); jumlah tiga (40).
17|Mengapa bagian kan dalam i-kan tidak boleh dibaca ka-na?|Kan berakhir n tanpa vokal tambahan; ka-na menambah a dan mengubah penggalan.|Konsonan akhir n (50); menjelaskan vokal tambahan mengubah bacaan (50).
18|Pada bunga dan pisang, di mana letak gabungan ng?|Pada bunga, ng ada di awal nga; pada pisang, ng ada di akhir sang.|Letak pada bunga (50); letak pada pisang (50).
19|Jelaskan mengapa ny pada nyala dibaca bersama, bukan diganti n.|Ny adalah gabungan huruf; menggantinya dengan n mengubah bunyi kata.|Menyebut gabungan ny (50); akibat penggantian dengan n (50).
20|Apa perbedaan susunan suku kata buku dan kubu?|Buku tersusun bu-ku, sedangkan kubu tersusun ku-bu.|Susunan buku (50); susunan kubu (50).
21|Pilih buku dan pensil. Jelaskan satu kegunaan masing-masing.|Buku untuk dibaca; pensil untuk menulis atau menggambar.|Kegunaan buku (50); kegunaan pensil (50).
22|Jelaskan perbedaan kegunaan mata dan telinga.|Mata untuk melihat; telinga untuk mendengar.|Kegunaan mata (50); kegunaan telinga (50).
23|Buat satu kalimat menggunakan kata menyapu. Sebutkan siapa yang melakukan kegiatan.|Rani menyapu lantai. Rani yang menyapu.|Kalimat memakai menyapu dengan tepat (60); pelaku jelas (40).
24|Jelaskan perbedaan makna besar dan kecil dengan dua benda yang kamu pilih.|Bola besar memiliki ukuran lebih besar daripada kelereng kecil.|Perbandingan ukuran tepat (60); dua contoh benda masuk akal (40).
25|Buat satu kalimat dengan pasangan kata terbuka dan tertutup.|Pintu depan terbuka, tetapi pintu belakang tertutup.|Terbuka digunakan tepat (50); tertutup digunakan tepat (50).
26|Baca: Ikan hidup di air dan bernapas dengan insang. Tuliskan dua informasi tentang ikan.|Ikan hidup di air. Ikan bernapas dengan insang.|Tempat hidup (50); alat pernapasan (50).
27|Daftar belanja berisi jeruk, pisang, dan apel. Ceritakan kembali urutannya.|Pertama jeruk, kedua pisang, ketiga apel.|Urutan lengkap dan tepat (70); kalimat dapat dipahami (30).
28|Buat petunjuk tempat menggunakan kata di bawah agar teman dapat menemukan tas.|Tas berada di bawah meja.|Tas sebagai benda yang dicari (30); posisi di bawah (40); benda acuan jelas (30).
29|Baca: Anak-anak mengantre untuk meminjam buku. Jelaskan arti mengantre pada kalimat itu.|Anak-anak menunggu giliran untuk meminjam buku.|Makna menunggu giliran (70); konteks meminjam buku (30).
30|Pilih kata untuk melengkapi: Ibu memotong kain dengan .... Jelaskan mengapa kamu memilih gunting, bukan bantal.|Gunting digunakan untuk memotong; bantal tidak digunakan untuk memotong kain.|Pilihan gunting (40); alasan fungsi alat (60).
31|Baca: Dita mencuci piring. Tuliskan siapa yang melakukan kegiatan dan benda yang dicuci.|Dita melakukan kegiatan. Yang dicuci adalah piring.|Pelaku Dita (50); objek piring (50).
32|Tulis dua kalimat berita tentang kegiatan pagi dan gunakan tanda titik.|Saya bangun pagi. Saya merapikan tempat tidur.|Dua kalimat bermakna (60); dua tanda titik pada akhir kalimat (40).
33|Buat satu pertanyaan untuk mengetahui tempat Rani menyimpan sepatu.|Di mana Rani menyimpan sepatu?|Menanyakan tempat (50); menyebut sepatu Rani (30); tanda tanya (20).
34|Baca: Ambil buku, lalu buka halaman pertama. Jelaskan urutan kegiatannya.|Mengambil buku dilakukan lebih dahulu, kemudian membuka halaman pertama.|Urutan benar (60); dua kegiatan lengkap (40).
35|Baca: Beni meletakkan tas di kursi dekat jendela. Jelaskan tempat tas berdasarkan bacaan.|Tas berada di kursi yang dekat jendela.|Kursi (60); dekat jendela (40).
36|Baca: Lala mengambil gelas, menuang air, lalu minum. Ceritakan kembali tiga kejadian itu berurutan.|Lala mengambil gelas, kemudian menuang air, dan terakhir minum.|Tiga kegiatan lengkap (50); urutan tepat (50).
37|Baca: Jalan licin karena hujan. Rudi berjalan pelan agar tidak jatuh. Jelaskan alasan Rudi berjalan pelan.|Jalan licin setelah hujan, sehingga Rudi berjalan pelan agar tidak jatuh.|Kondisi jalan licin (50); tujuan tidak jatuh (50).
38|Baca: Wina membawa ember. Ia mengambil air. Jelaskan siapa ia dan kegiatan yang dilakukan.|Ia adalah Wina. Wina mengambil air.|Rujukan Wina (50); kegiatan mengambil air (50).
39|Baca: Riko mengambil kain. Ia mengelap jendela hingga bersih. Ringkas kegiatan utama Riko dalam satu kalimat.|Riko membersihkan jendela.|Kegiatan membersihkan (50); objek jendela (50).
40|Baca: Di rak ada empat buku dan dua kotak. Seseorang menjawab ada enam buku. Jelaskan perbaikannya.|Ada empat buku; enam adalah jumlah buku dan kotak, bukan jumlah buku.|Jumlah empat buku (60); membedakan jumlah seluruh benda (40).
'''.strip().splitlines()

# material | target
ORAL = '''
1|a i u e o
2|A a M m S s
3|ba da buku dadu
4|pa pi pu payung
5|ma na mama nasi
6|tas meja roti
7|bus botol atap
8|pita peta bola
9|Sari Bima Lani
10|taman teman buku bukti
11|ba bi bu baju buku
12|ma mi mu mata madu
13|sa si su sapu siku
14|ka ki ku kaki kayu
15|ro-ti to-pi bo-la
16|se-pa-tu ka-me-ra ke-la-pa
17|lam-pu ker-tas i-kan
18|bu-nga pi-sang ta-ngan
19|nya-muk ba-nyak nya-la
20|bu-ku ku-bu bo-la
21|buku pensil penghapus
22|mata telinga tangan kaki
23|membaca menulis menyapu
24|halus kasar besar kecil
25|terbuka tertutup penuh kosong
26|ikan kucing ayam
27|pisang jeruk pepaya
28|di atas meja di bawah kursi
29|menunggu giliran merapikan buku
30|memotong kertas memakai gunting
31|Sari menyapu. Bima membaca.
32|Ini tas Nia. Tas Nia biru.
33|Di mana buku Raka? Buku itu ada di meja.
34|Ambil kain, lalu lap meja. Simpan kain setelah dipakai.
35|Dina duduk di teras. Di dekatnya ada pot bunga.
36|Beni mengambil apel. Ia mencuci apel, lalu memakannya.
37|Hujan turun sejak pagi. Rani memakai jas hujan agar bajunya tidak basah.
38|Tono membawa sapu. Ia membersihkan teras. Daun kering dikumpulkannya di satu tempat.
39|Mila menanam biji di pot. Setiap pagi ia menyiramnya. Beberapa hari kemudian, tunas kecil muncul.
40|Dua buku ada di rak atas. Satu kotak ada di rak bawah. Rika mengambil buku dan membacanya di kursi.
'''.strip().splitlines()

# material | statement | truth | explanation
TF = '''
1|Pada kata ibu terdapat vokal i dan u.|Benar|Ibu memuat i dan u; b adalah konsonan.
2|Huruf kecil dari D adalah b.|Salah|Huruf kecil dari D adalah d.
3|Kata dadu dimulai dengan d.|Benar|Huruf pertama dadu adalah d.
4|Pada huruf p, garis panjang berada di kanan bulatan.|Salah|Pada p, garis panjang berada di kiri bulatan.
5|Huruf cetak n memiliki satu lengkungan.|Benar|Satu lengkungan membedakan n dari m.
6|Huruf pertama kata sapu adalah u.|Salah|S adalah huruf pertama; u adalah huruf terakhir.
7|Kata atap berakhir dengan p.|Benar|Huruf paling kanan pada atap adalah p.
8|Kata pita dan peta memiliki vokal yang persis sama.|Salah|Pita memakai i, sedangkan peta memakai e.
9|Nama orang Sari ditulis dengan S kapital di awal.|Benar|Awal nama orang menggunakan huruf kapital.
10|Taman dan teman berbeda pada huruf terakhir.|Salah|Keduanya berakhir n; perbedaannya pada huruf kedua.
11|Bu dan ku dapat digabung menjadi buku.|Benar|Urutan bu-ku membentuk buku.
12|Ma-ta dan ma-du mempunyai suku kata akhir yang sama.|Salah|Bagian akhirnya ta dan du.
13|Suku kata pertama siku adalah si.|Benar|Siku dipenggal si-ku.
14|Ka dan yu jika digabung menjadi kaki.|Salah|Ka-yu menjadi kayu, bukan kaki.
15|Suku kata terakhir topi adalah pi.|Benar|Topi dipenggal to-pi.
16|Kamera terdiri dari dua suku kata.|Salah|Ka-me-ra terdiri dari tiga suku kata.
17|Bagian lam dalam lampu berakhir dengan m.|Benar|Lam berakhir dengan konsonan m.
18|Kata bunga tidak memiliki gabungan ng.|Salah|Bunga memiliki ng pada bagian nga.
19|Ny pada nyamuk adalah gabungan dua huruf.|Benar|Gabungan n dan y dibaca bersama dalam nyamuk.
20|Buku dan kubu memiliki urutan suku kata yang sama.|Salah|Buku adalah bu-ku; kubu adalah ku-bu.
21|Pensil dapat digunakan untuk menulis.|Benar|Menulis merupakan salah satu kegunaan pensil.
22|Telinga adalah nama bagian tubuh untuk melihat.|Salah|Mata membantu melihat; telinga membantu mendengar.
23|Pada kalimat Rani menulis, menulis menyatakan kegiatan.|Benar|Menulis adalah kegiatan yang dilakukan Rani.
24|Pada kain halus, kain adalah kata yang menjelaskan sifatnya.|Salah|Halus menjelaskan sifat kain.
25|Terbuka dan tertutup mempunyai makna berlawanan.|Benar|Keduanya menggambarkan keadaan yang berlawanan.
26|Bacaan Ikan hidup di air menyatakan ikan hidup di lemari.|Salah|Tempat hidup yang disebut adalah air.
27|Pada daftar apel, jeruk, melon, jeruk berada di urutan kedua.|Benar|Jeruk berada setelah apel dan sebelum melon.
28|Kalimat Bola di bawah kursi berarti bola berada di atas kursi.|Salah|Bawah dan atas menunjukkan posisi yang berbeda.
29|Mengantre berarti menunggu giliran.|Benar|Orang yang mengantre menunggu gilirannya.
30|Kata bantal tepat untuk melengkapi Memotong kertas dengan ....|Salah|Alat yang sesuai adalah gunting.
31|Dalam Lani menyiram bunga, Lani adalah pelakunya.|Benar|Lani melakukan kegiatan menyiram.
32|Tanda titik menunjukkan awal sebuah pertanyaan.|Salah|Titik menutup kalimat berita; tanda tanya menutup pertanyaan.
33|Kata tanya kapan digunakan untuk menanyakan waktu.|Benar|Kapan meminta informasi waktu.
34|Pada Cuci tangan lalu makan, makan dilakukan lebih dahulu.|Salah|Cuci tangan dilakukan sebelum makan.
35|Dini membaca di teras. Tempat Dini membaca adalah teras.|Benar|Tempat itu dinyatakan langsung dalam kalimat.
36|Pada Ambil gelas, tuang air, lalu minum, minum adalah kegiatan pertama.|Salah|Kegiatan pertama mengambil gelas.
37|Lantai basah karena air tumpah menyebut air tumpah sebagai penyebab.|Benar|Kata karena menghubungkan keadaan dengan penyebabnya.
38|Sari membawa sapu. Ia menyapu teras. Kata ia merujuk pada sapu.|Salah|Ia merujuk kepada Sari, bukan benda sapu.
39|Menanam biji dan menyiramnya termasuk kegiatan merawat tanaman.|Benar|Kedua kegiatan berhubungan dengan tanaman.
40|Dua buku dan satu kotak berarti ada tiga buku.|Salah|Jumlah bukunya dua; tiga adalah jumlah seluruh benda.
'''.strip().splitlines()

# material | instruction | left=right pairs (one-to-one)
MATCH = '''
1|Pasangkan kata dengan satu-satunya jenis vokal di dalamnya.|susu=u;toko=o;pipi=i
2|Pasangkan huruf kapital dengan bentuk kecilnya.|A=a;D=d;G=g;M=m
3|Pasangkan kata dengan huruf pertamanya.|buku=b;dadu=d;sapu=s
4|Pasangkan bentuk dengan letak garis panjangnya.|p=kiri bulatan;q=kanan bulatan
5|Pasangkan huruf dengan jumlah lengkungannya dalam cetak ini.|m=dua lengkungan;n=satu lengkungan
6|Pasangkan benda dengan huruf awal namanya.|tas=t;meja=m;roti=r
7|Pasangkan kata dengan huruf terakhirnya.|atap=p;botol=l;bus=s
8|Pasangkan kata dengan huruf keduanya.|pita=i;peta=e;putar=u
9|Pasangkan nama dengan huruf kapital awalnya.|Sari=S;Bima=B;Lani=L
10|Pasangkan kata dengan jumlah hurufnya.|ibu=3;buku=4;taman=5
11|Pasangkan penggalan dengan kata utuhnya.|ba-ju=baju;bu-ku=buku;bi-ru=biru
12|Pasangkan kata dengan suku kata akhirnya.|mata=ta;madu=du;meja=ja
13|Pasangkan kata dengan suku kata awalnya.|sapu=sa;siku=si;susu=su
14|Pasangkan penggalan dengan kata yang terbentuk.|ka-ki=kaki;ku-da=kuda;ko-ta=kota
15|Pasangkan kata dengan bagian akhirnya.|roti=ti;bola=la;topi=pi
16|Pasangkan kata tiga suku dengan bagian tengahnya.|kamera=me;sepatu=pa;kelapa=la
17|Pasangkan penggalan dengan konsonan akhirnya.|lam=m;kan=n;tas=s
18|Pasangkan kata dengan letak ng dalam bagian terakhir.|bunga=awal nga;pisang=akhir sang
19|Pasangkan penggalan ny dengan kata utuhnya.|nya-la=nyala;nya-muk=nyamuk;ba-nyak=banyak
20|Pasangkan susunan dengan kata hasilnya.|bu-ku=buku;ku-bu=kubu;bo-la=bola
21|Pasangkan alat belajar dengan kegunaannya.|pensil=menulis;penghapus=menghapus tulisan pensil;penggaris=mengukur panjang
22|Pasangkan anggota tubuh dengan kegunaannya.|mata=melihat;telinga=mendengar;hidung=mencium bau
23|Pasangkan kegiatan dengan bendanya pada kalimat berikut: Rani membaca buku. Beni menendang bola. Sita menyiram bunga.|membaca=buku;menendang=bola;menyiram=bunga
24|Pasangkan benda dengan sifat dalam frasa yang dipelajari.|es=dingin;kain=halus;batu=keras
25|Pasangkan kata dengan lawan maknanya.|penuh=kosong;bersih=kotor;panjang=pendek
26|Pasangkan hewan dengan ciri yang disebut.|ikan=bernapas dengan insang;kucing=mengeong;ayam=berkokok atau berkotek
27|Daftar buah: apel, pisang, melon. Pasangkan buah dengan urutannya.|apel=pertama;pisang=kedua;melon=ketiga
28|Buku di atas meja. Bola di bawah kursi. Tas di samping lemari. Pasangkan benda dengan posisinya.|buku=di atas meja;bola=di bawah kursi;tas=di samping lemari
29|Pasangkan kata kegiatan dengan artinya.|mengantre=menunggu giliran;merapikan=membuat teratur;mengumpulkan=menghimpun di satu tempat
30|Pasangkan kegiatan dengan alat yang sesuai.|memotong kertas=gunting;menyapu lantai=sapu;menulis di buku=pensil
31|Rina menyapu. Bimo membaca. Lala menggambar. Pasangkan nama dengan kegiatannya.|Rina=menyapu;Bimo=membaca;Lala=menggambar
32|Pasangkan tanda baca dengan kegunaannya.|titik=mengakhiri kalimat berita;tanda tanya=mengakhiri pertanyaan
33|Pasangkan kata tanya dengan informasi yang diminta.|siapa=orang;kapan=waktu;di mana=tempat
34|Basahi tangan, pakai sabun, lalu bilas. Pasangkan kegiatan dengan urutannya.|membasahi tangan=pertama;memakai sabun=kedua;membilas=ketiga
35|Nia di teras. Beni di taman. Sari di kelas. Pasangkan tokoh dengan tempatnya.|Nia=teras;Beni=taman;Sari=kelas
36|Ambil kertas, gambar rumah, lalu warnai. Pasangkan kegiatan dengan urutannya.|mengambil kertas=awal;menggambar rumah=tengah;mewarnai=akhir
37|Pasangkan kejadian dengan penyebab yang tertulis: Lantai basah karena air tumpah. Buku jatuh karena meja tersenggol.|lantai basah=air tumpah;buku jatuh=meja tersenggol
38|Pasangkan bacaan dengan orang yang dirujuk ia.|Rina membaca. Ia duduk.=Rina;Beni berlari. Ia lelah.=Beni
39|Pasangkan rangkaian kegiatan dengan inti kegiatannya.|mengisi pot dan menanam biji=menanam tanaman;mengambil kain dan mengelap jendela=membersihkan jendela
40|Baca: Ada dua buku merah dan tiga pensil biru. Pasangkan benda dengan keterangannya.|buku=dua, merah;pensil=tiga, biru
'''.strip().splitlines()

ARRANGE = '''
31|Ibu membaca buku.
31|Rani menyapu lantai.
31|Bima membawa tas biru.
31|Dina menyiram bunga.
31|Ayah mencuci piring kaca.
31|Nina memakai sepatu hitam.
31|Tono membuka pintu kamar.
31|Lala menggambar rumah besar.
31|Sita memegang pensil baru.
31|Raka menutup jendela.
35|Buku ada di meja belajar.
35|Bola ada di bawah kursi.
35|Sepatu ada di rak kayu.
35|Nia duduk di teras.
35|Kucing tidur di tikar.
35|Ibu memasak di dapur.
35|Rudi belajar di kelas baru.
35|Sari bermain di taman bunga.
35|Tas berada di samping lemari.
35|Ayah membaca di ruang tamu.
34|Cuci tangan sebelum makan.
34|Tutup keran setelah digunakan.
34|Simpan buku setelah membaca.
34|Buka payung sebelum keluar.
34|Ambil kain lalu lap meja kecil.
36|Rani mencuci apel lalu memakannya.
36|Beni mengambil buku kemudian membacanya.
36|Sita menggambar bunga lalu mewarnainya.
36|Nina memakai sepatu sebelum berangkat.
36|Tono merapikan meja setelah belajar.
37|Lantai basah karena air tumpah.
37|Rani membawa payung karena hujan.
37|Beni beristirahat karena merasa lelah.
37|Sari memakai jaket karena udara dingin.
37|Dina menutup jendela karena angin kencang.
38|Raka membaca buku lalu ia menyimpannya.
39|Mila menanam biji di pot kecil.
39|Danu membersihkan jendela dengan kain lembut.
40|Ada dua buku di rak atas.
40|Kotak merah berisi tiga kelereng biru.
'''.strip().splitlines()

def build(q,write):
    short=[]
    for i,line in enumerate(SHORT,1):
        mat,prompt,answers=line.split('|')
        short.append(q('jawaban_singkat',i,int(mat),prompt,penilaian={'jawaban':answers.split(';')}))
    # Both vowels repeat in mama; ask specifically for its consonant.
    short[4]['payload']['pertanyaan']='Tuliskan konsonan yang muncul dua kali pada kata mama.'
    short[4]['payload']['penilaian']['jawaban']=['m']
    write('short_answer',short)
    essay=[]
    for i,line in enumerate(ESSAY,1):
        mat,prompt,answer,criteria=line.split('|')
        essay.append(q('esai',i,int(mat),prompt,penilaian={'skor_maksimal':100,'contoh_jawaban':answer,'rubrik':criteria+' Beri skor hanya untuk unsur yang terpenuhi. Terima ungkapan setara; contoh jawaban bukan satu-satunya redaksi yang benar.'}))
    write('essay',essay)
    oral=[]
    for i,line in enumerate(ORAL,1):
        mat,target=line.split('|');oral.append(q('baca_lisan',i,int(mat),'Bacalah teks ini dengan suara jelas dan tempo nyaman: '+target,teks_target=target,petunjuk='Tanda hubung memisahkan suku kata; tidak perlu disebutkan. Kamu boleh mencoba kembali sebelum mengirim.',penilaian={'rubrik':'Guru menilai ketepatan bacaan dan kelancaran melalui evaluasi rekaman existing. Jangan mengurangi nilai hanya karena logat daerah.','skor_maksimal':100}))
    write('oral_reading',oral)
    tf=[]
    for i,line in enumerate(TF,1):
        mat,prompt,key,explanation=line.split('|');tf.append(q('benar_salah',i,int(mat),prompt,kunci_jawaban=key,umpan_balik=explanation))
    write('true_false',tf)
    matching=[]
    for i,line in enumerate(MATCH,1):
        mat,prompt,pairs=line.split('|');matching.append(q('menjodohkan',i,int(mat),prompt,penilaian={'pasangan':[dict(zip(['kiri','kanan'],p.split('='))) for p in pairs.split(';')]}))
    write('matching',matching)
    arrangements=[]
    for i,line in enumerate(ARRANGE,1):
        mat,answer=line.split('|');arrangements.append(q('susun_kata',i,int(mat),'Susun kata menjadi kalimat. Mulai dengan '+answer.split()[0]+' dan akhiri dengan '+answer.split()[-1],petunjuk='Pertahankan tanda baca pada kata. Baca kembali kalimat lengkapnya.',penilaian={'jawaban':[answer]}))
    write('word_arrangement',arrangements)
    from multiple_choice import entries
    choices=[]
    for i,line in enumerate(entries,1):
        mat,prompt,correct,*wrong=line.split('|');options=[correct,*wrong];shift=i%len(options);options=options[shift:]+options[:shift]
        choices.append(q('pilihan_ganda',i,int(mat),prompt,opsi_jawaban=options,kunci_jawaban=correct))
    write('multiple_choice',choices)
