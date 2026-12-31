# LOPI PKB

**Langkah Optimalisasi Penataan Insan ASN PKB/PLKB**

Dasbor Penataan Formasi Kosong karena Pensiun PKB/PLKB

Aplikasi R Shiny ini membandingkan usulan lokasi formasi kosong karena pensiun ASN PKB/PLKB di enam provinsi Sulawesi. Formasi kosong karena pensiun adalah formasi yang terbuka saat ASN mencapai BUP, bukan tambahan formasi baru. Penempatan mengikuti kebutuhan kecamatan dan lingkup penempatan yang dipilih. Pegawai aktif tetap di tempat tugasnya.

Penjelasan lengkap seluruh grafik, tabel, sumber angka, dan cara membacanya disusun dalam dokumen `INTERPRETASI_DATA_DASHBOARD.pdf` di folder kerja proyek. Dokumen tersebut dan gambar `interpretasi-fig/` tidak disertakan di repositori ini agar repo berisi kode dan data dasbor saja.

## Menjalankan dasbor

Jalankan dari folder `dashboard-shiny/` (folder ini dapat menjadi akar repositori). Berkas agregat dan batas peta sudah tersedia untuk penggunaan luring setelah paket R terpasang.

```bash
Rscript --vanilla -e 'shiny::runApp(".", host="127.0.0.1", port=8787)'
```

Buka [dasbor lokal](http://127.0.0.1:8787). Jika aplikasi sudah berjalan di port 8787, buka alamat tersebut. Hentikan proses yang dijalankan di terminal dengan Ctrl+C. Jika pratinjau dijalankan sebagai layanan lokal sementara `dasbor-pkb-ide04.service`, hentikan dengan `systemctl --user stop dasbor-pkb-ide04.service`. Untuk RStudio, buka `app.R` dan pilih **Run App**.

Paket yang dibutuhkan dapat dipasang dari konsol R. Versi pengujian memakai R 4.6, Shiny 1.14, bslib 0.12, echarts4r 0.5, shinychat 0.4, dan ellmer 0.4.

```r
paket <- c("shiny","bslib","bsicons","data.table","echarts4r","htmlwidgets",
           "reactable","jsonlite","shinychat","ellmer")
kurang <- setdiff(paket, rownames(installed.packages()))
if (length(kurang)) install.packages(kurang, repos = "https://cloud.r-project.org")
```

Keenam menu memakai grafik echarts4r, tabel reactable/HTML, dan peta Leaflet luring dengan JS/CSS lokal di `www/leaflet/` serta GeoJSON di `data/geojson/` (tanpa paket R sf, leaflet, atau gt). Menu **Tanya Data** memakai `shinychat` dan `ellmer` untuk asisten AI; petunjuk kunci API ada di bagian [Tanya Data (asisten AI)](#tanya-data-asisten-ai).

Kartu indikator memakai warna semantik yang seragam: biru untuk data/fokus utama, emas untuk proses/aliran dan Non-ASN, hijau untuk capaian positif, serta jingga untuk hal yang perlu perhatian. Semua kartu memakai latar tint lembut, garis aksen atas, ikon berwarna, dan angka utama navy agar konsisten.

## Demonstrasi

1. **Ringkasan Formasi** menampilkan panel keputusan utama berisi sisa kekurangan beserta tiga indikator pendukung (kekurangan awal, diusulkan ke kecamatan lain, dan kekurangan yang teratasi), grafik lingkup penempatan dan perubahan tahunan, tabel kebutuhan menurut wilayah, rincian penempatan, grafik divergen kekurangan–kelebihan kecamatan, dan diagram Sankey asal dan tujuan formasi. Pada tabel **Kebutuhan minimum dan kekurangan menurut wilayah**, gunakan **Cari** untuk menyaring semua halaman dan klik judul kolom untuk mengurutkan. Pilih angka terbesar pada **Tampilkan** untuk melihat seluruh baris. Total di bawah tabel mengikuti filter wilayah di atas. Klik batang atau pilih lingkup penempatan. Saat dasbor dibuka, simulasi hingga 2031 memakai 1.250 pasangan usia subur (PUS) dan 3 desa/kelurahan per ASN. **Atur Simulasi** membuka rentang 700–2.000 PUS dan 1–10 desa/kelurahan per ASN. **Atur ulang** mengembalikan pilihan awal.
2. **Peta dan Rincian** menampilkan kekurangan awal dan sisa kekurangan. Pilih poligon atau cari kecamatan di filter. Rincian pada peta menampilkan perubahan kekurangan, kebutuhan minimum, ASN tercatat, dan formasi yang diterima dari kecamatan lain. Buka **Cara menghitung kebutuhan minimum** atau **Formasi kosong karena pensiun** untuk melihat perhitungan, batas kapasitas desa, atau rincian per tahun. Tabel menyediakan empat tampilan, yaitu **Rekap kabupaten/kota**, **Rincian kecamatan**, **Asal dan tujuan formasi**, dan **Perlu verifikasi**. **Unduh CSV** menyertakan seluruh baris yang sesuai pencarian pada tampilan tersebut.
3. **Desa dan Petugas** menampilkan desa yang memerlukan petugas pengganti untuk periode terbitan TAPIS, desa yang hanya dibina Non-ASN, pensiun menurut jenjang jabatan, pelatihan, perlengkapan, dan data yang perlu verifikasi. Semua panel mengikuti filter hingga kecamatan. Grafik desa mencakup 2027, 2027–2029 dan 2027–2031.
4. **Layanan dan Data** menampilkan layanan dan sebaran domisili menurut wilayah terpilih, ringkasan capaian KB dalam cakupan domisili hingga kecamatan, serta rincian CPNS dan Peta Jabatan menurut provinsi. Jika kabupaten/kota atau kecamatan dipilih, tabel formasi tetap menyebut provinsi sumbernya. Angka kekurangan Peta Jabatan belum memperhitungkan formasi CPNS 2026. Model hubungan domisili tersedia sebagai rujukan se-Sulawesi dalam bagian yang dapat dibuka. Model memakai 858 kecamatan dengan minimal dua ASN dan efek tetap kabupaten/kota. Sebaran domisili memakai kelas alamat terhadap wilayah tugas untuk 5.390 petugas di 1.007 kecamatan analisis K/0. CPNS 2026 dan Peta Jabatan belum direkonsiliasi ke stok simulasi. KB baru dan KB pascapersalinan dicatat menurut lokasi fasilitas kesehatan. Angka nol memerlukan penelusuran lebih lanjut.
5. **Non-ASN** membandingkan capaian layanan menurut komposisi petugas, usia, pendidikan, dan pelatihan. Tabel **Non-ASN menurut wilayah** menampilkan jumlah dan persentase Non-ASN, total petugas, desa yang hanya dibina Non-ASN, PUS di desa tersebut, serta kepemilikan sepeda motor dan Android yang tercatat. Pilih **Tingkat wilayah** untuk melihat provinsi, kabupaten/kota, atau kecamatan. Seluruh panel mengikuti filter wilayah. Rincian indikator tersedia di bagian **Cakupan Non-ASN**.
6. **Tanya Data** adalah asisten AI yang menjawab pertanyaan tentang angka, wilayah, istilah, layanan KB, Non-ASN, CPNS, dan Peta Jabatan memakai data agregat Non-PII di server. Asisten mengikuti filter wilayah, parameter simulasi, dan lingkup penempatan yang sedang aktif. Jawaban AI dapat keliru dan perlu diverifikasi pada tampilan dasbor.

Tiga menu pendukung (**Desa dan Petugas**, **Layanan dan Data**, **Non-ASN**) memakai data terbitan sesuai cakupannya. Pengaturan simulasi hanya muncul di dua menu pertama, sedangkan **Tanya Data** dapat menjawab untuk wilayah dan parameter yang sedang aktif.

### Istilah pada Ringkasan Formasi

| Istilah | Cara membaca |
|---|---|
| Kekurangan awal | Jumlah formasi yang diperlukan agar setiap kecamatan mencapai kebutuhan minimum sebelum simulasi. |
| Diisi oleh ASN di kecamatan asal | Formasi kosong karena pensiun yang tidak diusulkan ke kecamatan lain dan diisi oleh ASN di kecamatan asal. Dihitung di kecamatan asal. |
| Diusulkan ke kecamatan lain | Formasi kosong karena pensiun yang diusulkan ke kecamatan lain. Dihitung di kecamatan asal. |
| Diterima dari kecamatan lain | Formasi dari kecamatan lain yang dihitung di kecamatan tujuan. |
| Sisa kekurangan | Kekurangan awal dikurangi formasi yang diterima dari kecamatan lain. |
| Kekurangan yang teratasi | Persentase kekurangan awal yang dapat dipenuhi oleh formasi yang diterima dari kecamatan lain. Jika kekurangan awal nol, kartu menampilkan tanda —. |

Pada pengaturan awal, 299 dari 1.014 formasi dapat dipenuhi (29,5%). Di Sulawesi Barat, 38 formasi diusulkan ke kecamatan lain dan 11 formasi diterima dari kecamatan lain. Sebanyak 11 dari 11 formasi yang dibutuhkan dapat dipenuhi (100%).

### Hasil dengan pengaturan awal hingga 2031

| Lingkup penempatan | Diisi oleh ASN di kecamatan asal | Diusulkan ke kecamatan lain | Sisa kekurangan |
|---|---:|---:|---:|
| Tanpa pengalihan | 736 | 0 | 1.014 |
| Dalam kabupaten/kota | 627 | 109 | 905 |
| Dalam provinsi | 580 | 156 | 858 |
| Antarprovinsi | 437 | 299 | 715 |

Sebanyak 1.007 kecamatan dalam simulasi memiliki 3.747 ASN tercatat dan membutuhkan 4.136 ASN menurut pengaturan awal. Kekurangan awal 1.014 formasi dijumlahkan dari 472 kecamatan. Dengan lingkup penempatan antarprovinsi, tersisa kekurangan 715 formasi di 301 kecamatan. Dari 299 formasi yang diusulkan ke kecamatan lain, 75 terjadi dalam kabupaten/kota, 80 lintas kabupaten/kota dalam satu provinsi, dan 144 lintas provinsi.

Proposal dan pratinjau statis mendokumentasikan skenario pembanding 1.000 PUS dan 5 desa/kelurahan per ASN. Skenario itu tetap dapat dipilih melalui **Atur Simulasi**.

**Contoh penelusuran.** Buka **Peta dan Rincian**, lalu pilih Kecamatan Mamuju di Kabupaten Mamuju. Hitungan 9.043 PUS dibagi 1.250 menghasilkan 8 ASN setelah pembulatan. Hitungan 8 desa/kelurahan dibagi 3 menghasilkan 3 ASN. Kebutuhan minimum yang dipakai adalah 8 ASN, dengan 8 ASN tercatat. Contoh batas kapasitas: Kecamatan Biringkanaya memiliki 26.449 PUS (22 ASN jika dibagi 1.250) dan 11 desa/kelurahan; karena satu kelurahan maksimal dipegang satu PKB, kebutuhan minimumnya dibatasi menjadi 11 ASN dan kecamatan ini menjadi prioritas pengisian.

## Grafik kekurangan–kelebihan dan Sankey

Panel **Kekurangan dan kelebihan menurut wilayah** menampilkan delapan wilayah dengan kekurangan terbesar (batang merah ke kiri) dan delapan dengan kelebihan ASN terbesar (batang hijau ke kanan) pada wilayah filter aktif. Pilihan **Tingkat wilayah** menyediakan **Provinsi**, **Kabupaten/kota**, atau **Kecamatan** (bawaan Kecamatan). Pilihan **Tampilan** menyediakan **Grafik** atau **Tabel lengkap**; tabel lengkap memuat semua wilayah pada tingkat dan filter aktif dengan kolom Wilayah, Kekurangan awal (Sebelum) atau Sisa kekurangan (Sesudah), Kelebihan ASN, Kebutuhan minimum, ASN tercatat, dan ASN setelah simulasi (pada mode Sesudah), serta pencarian, pengurutan, dan paginasi. Pilihan **Sebelum** memakai data K/0: kekurangan `max(0, kebutuhan - ASN)` dan kelebihan `max(0, ASN - kebutuhan)`. Pilihan **Sesudah** memakai hasil simulasi: kekurangan `sisa` dan kelebihan `max(0, ASN setelah simulasi - kebutuhan)`. Pada pengaturan bawaan 1.250/3 untuk tingkat kecamatan, total kekurangan turun dari 1.014 menjadi 715 formasi, sedangkan kelebihan turun dari 625 menjadi 326 ASN; pada tingkat provinsi, sisa kekurangan tersebar di 4 provinsi dan kelebihan di 5 provinsi; pada tingkat kabupaten/kota, 36 kabupaten/kota masih kurang dan 48 masih berlebih. Arahkan kursor ke batang untuk melihat kebutuhan dan ASN.

Panel **Asal dan tujuan formasi** menunjukkan asal dan tujuan formasi yang diusulkan ke kecamatan lain. Pilihan **Tampilan** menyediakan diagram **Sankey** atau **Tabel lengkap** (bawaan Sankey). Pilihan **Tingkat wilayah** menyediakan agregasi provinsi, kabupaten/kota, atau kecamatan; node diurutkan menurut hierarki provinsi → kabupaten/kota → kecamatan agar mudah dipindai. Pada pengaturan bawaan, 299 formasi diusulkan ke kecamatan lain (437 formasi yang diisi oleh ASN di kecamatan asal tidak digambarkan). Diagram mengikuti filter wilayah: aliran yang ditampilkan adalah yang berasal dari atau menuju wilayah terpilih. Diagram digambar penuh pada kanvas gulir vertikal untuk semua tingkat wilayah, termasuk tingkat kecamatan seluruh Sulawesi (272 aliran); Tabel lengkap tetap memuat seluruh aliran. Tabel lengkap berisi seluruh aliran pada tingkat dan filter aktif dengan kolom Asal, Tujuan, dan Formasi, dilengkapi pencarian, pengurutan, dan paginasi. Arahkan kursor ke pita untuk melihat jumlah formasi pada tiap aliran.

## Aturan perhitungan

- Kebutuhan minimum setiap kecamatan adalah nilai terbesar dari satu, pembulatan ke atas PUS dibagi ambang PUS, dan pembulatan ke atas jumlah desa dibagi ambang desa, lalu dibatasi jumlah desa/kelurahan karena satu kelurahan/desa maksimal dipegang satu PKB. Ambang merupakan asumsi perencanaan. Kecamatan mendapat prioritas pengisian jika kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan.
- Perhitungan mengadaptasi `fungsi_kursi.R` di ide 03 varian Claude dengan batas kapasitas desa/kelurahan dan prioritas pengisian, per tahun mulai 2027. Batas usia pensiun (BUP) mengikuti jenjang, 60 tahun untuk Ahli Madya, 65 tahun untuk Ahli Utama dan 58 tahun untuk jenjang lainnya. Gelombang pertama memuat 146 catatan BUP hingga 2026. Label PNS pada K/0 mencakup PPPK dengan asumsi perpanjangan kontrak hingga BUP. Verifikasi ke SIASN tetap diperlukan.
- **Diisi oleh ASN di kecamatan asal** menjaga kebutuhan asal atau mengembalikan formasi yang tidak memperoleh tujuan. **Diusulkan ke kecamatan lain** hanya memakai kelebihan ASN di atas kebutuhan minimum kecamatan asal, sehingga usulan tidak menambah kekurangan di daerah asal. Usulan ke kecamatan lain mengutamakan kecamatan kurang dalam kabupaten/kota, lalu provinsi yang sama dan terakhir antarprovinsi. Di dalam lingkup yang sama, simulasi mendahulukan kecamatan yang mendapat prioritas pengisian (kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan), lalu memilih kecamatan tujuan yang **paling dekat dari kecamatan asal** berdasarkan centroid wilayah; bila jarak sama, mengikuti rasio kebutuhan terhadap stok dengan penyebut minimum 0,5, kemudian PUS terbesar dan urutan data sumber. **Sisa kekurangan** menjadi dasar usulan penambahan formasi.
- Simulasi selalu mencakup enam provinsi. Filter wilayah menyaring hasil sehingga jumlah formasi yang diusulkan ke kecamatan lain dan yang diterima dari kecamatan lain dapat berbeda di wilayah terpilih.
- **Perlu verifikasi** mencakup empat formasi dari total 740 hingga 2031 yang belum dapat dialokasikan. Peta menampilkan 19 kecamatan berwarna abu-abu. Enam di antaranya belum mempunyai catatan petugas di K/0 dan 13 terkait penugasan lintas kecamatan. Ketiadaan catatan tidak menyatakan ketiadaan petugas. Toili Jaya dan Sombori Kepulauan belum masuk dalam K/0.
- Status dan kelayakan penempatan merupakan hasil simulasi. Sebelum pelaksanaan, periksa kecocokan jenjang, rencana serah terima untuk desa yang memerlukan petugas pengganti dan persetujuan sesuai kewenangan.

## Cakupan Desa dan Petugas

- Wilayah mengikuti penugasan di desa binaan. Tujuh petugas lintas kecamatan dihitung di setiap kecamatan yang dibina dan sekali di kabupaten, provinsi serta Sulawesi. Empat formasi yang perlu verifikasi termasuk dalam 740 formasi kosong karena pensiun hingga 2031.
- Grafik pensiun memisahkan 146 catatan hingga 2026 dan 594 pada 2027–2031. Tabel perlengkapan menghitung persentase dari jumlah petugas di wilayah terpilih sesuai kelompoknya. Jika penyebut nol, persentase tampil sebagai tanda —.
- Grafik desa memakai 9.951 dari 10.580 kode desa yang tertaut pasti. Sebanyak 623 nama desa belum tertaut dan enam kode lainnya memiliki nama ambigu. Desa masuk hitungan bila semua petugas yang tertaut mencapai BUP dalam periode yang dipilih. Jumlah PUS menggunakan November 2026.
- Indikator desa yang hanya dibina Non-ASN memakai data Juni 2026 untuk 821 kecamatan terukur. Di luar cakupan tersebut, kartu menampilkan tanda — dan keterangan. Enam kecamatan tanpa catatan petugas K/0 mendapat penjelasan tersendiri.
- Untuk menguji filter, pilih Provinsi Gorontalo, Kabupaten Gorontalo, lalu Kecamatan Tabongo. Total formasi kosong karena pensiun hingga 2031 berturut-turut 26, 7 dan 2.

## Cakupan Non-ASN

- Menu **Non-ASN** memakai K/0 23 Desember 2026. Total 5.430 petugas terdiri dari 3.773 ASN, 1.645 Non-ASN, dan 12 tanpa status; pembanding ASN memakai 3.773 ASN, sedangkan persentase Non-ASN pada kartu terhadap seluruh 5.430 petugas K/0.
- Usia dihitung per 23 Desember 2026. Usia di bawah 20 tahun dan tanggal lahir pengganti tahun 2007 yang berulang dikecualikan: 63 dari 1.645 Non-ASN dan 9 dari 3.773 ASN. Median usia bersih 34,1 tahun (Non-ASN) dan 43,6 tahun (ASN). Aplikasi hanya menyimpan sebaran usia teragregasi per wilayah dan status; tanggal lahir tidak disimpan di `konteks.rds`.
- Data pendidikan dan pelatihan berasal dari K/0. Pendidikan D3 ke atas mencakup D3, D4/S1, dan S2: 995 Non-ASN (60,5%) dan 2.816 ASN (74,6%). Program studi kesehatan (Bidan, Perawat, Kesehatan Masyarakat): 285 Non-ASN (17,3%) dan 878 ASN (23,3%). KIP/Konseling: 154 Non-ASN (9,4%) dan 1.499 ASN (39,7%). Pelatihan fungsional: 370 (22,5%) dan 2.806 (74,4%); KIE: 302 (18,4%) dan 1.842 (48,8%). Rata-rata desa binaan 1,3 vs 2,5.
- Panel capaian memakai 1.026 kecamatan dari olahan AGV. Kecamatan dikelompokkan menurut FTE Non-ASN lebih besar (163), FTE ASN lebih besar (783), atau seimbang (80; tidak disertakan). FTE Non-ASN olahan AGV berjumlah 1.657, termasuk 12 PLKB tanpa label status. Nilai berbobot PUS: KB pascapersalinan per 1.000 PUS (75,3 vs 73,4), KB baru per 1.000 PUS (137,3 vs 155,9), peserta KB aktif per 100 PUS (65,0 vs 67,1), penggunaan KB modern (64,8% vs 66,7%), MKJP per 100 PUS (17,7 vs 20,6), dan kebutuhan KB yang belum terpenuhi (5,6% vs 5,4%). Capaian layanan berada pada tingkat fasilitas kesehatan/kecamatan dan dicatat menurut lokasi fasilitas kesehatan; perbandingan ini deskriptif, bukan kinerja per petugas dan bukan sebab-akibat.
- Data desa yang hanya dibina Non-ASN berasal dari TAPIS Juni 2026 untuk 821 kecamatan terukur. Sebanyak 107 kecamatan memiliki 364 desa seperti itu dengan total 76.591 PUS; PUS dihitung sekali per desa. Wilayah di luar 821 kecamatan terukur ditandai —.
- Tabel tingkat kecamatan memuat 1.020 kecamatan K/0. Petugas lintas kecamatan dapat tercatat di lebih dari satu kecamatan binaan, sedangkan tingkat kabupaten dan provinsi memakai baris rekap K/0.
- Data ini menjadi bahan usulan prioritas PPPK. Non-ASN bukan bagian dari formasi ASN dan tidak mengubah perhitungan formasi, prioritas pengisian, maupun angka simulasi.

## Grafik beban petugas dan KB baru

Dalam menu **Layanan dan Data**, grafik **KB baru menurut beban petugas** menampilkan tujuh kelompok desa/kelurahan per FTE sesuai filter wilayah. Satu FTE setara dengan satu petugas penuh waktu. Angka tiap kelompok adalah jumlah peserta KB baru Januari–November 2026 dibagi jumlah PUS November 2026, dikali 1.000. Kelompok **Belum ada catatan petugas di K/0** ditampilkan terpisah karena beban per FTE tidak dapat dihitung. Di wilayah yang kekurangan petugas, tambahan 1 FTE per 1.000 PUS berkaitan dengan kenaikan KB baru sebesar 27,9 dan penggunaan metode kontrasepsi jangka panjang (MKJP) sebesar 2,1 poin (p=0,037). Analisis AGV untuk Sulawesi menyarankan batas 3 desa dan 667–800 PUS per petugas serta tidak menambah formasi di 106 kecamatan yang sudah kelebihan petugas.

Di Sulawesi, jumlah peserta KB baru per 1.000 PUS pada kelompok dengan beban lebih dari 6 desa per FTE lebih rendah 39,5% daripada kelompok dengan beban lebih dari 2 hingga 3 desa per FTE (102,5 dibanding 169,4). Perbandingan ini tetap mengacu pada seluruh Sulawesi saat filter berubah. Kelompok gabungan di atas 3 desa mencatat 116,4 peserta per 1.000 PUS. Ini perbandingan deskriptif. Titik patah model AGV dan ambang yang dipakai dalam simulasi memiliki fungsi berbeda. Skrip 08 mencocokkan grafik dengan dua tabel 08 dari olahan AGV sebelum menyimpan agregat aplikasi.

## Tanya Data (asisten AI)

Menu **Tanya Data** memakai `shinychat` 0.4 (`chat_mod_ui()` dan `chat_mod_server()`) serta `ellmer` 0.4 dengan penyedia OpenCode Go. Model bawaan `deepseek-v4.1-flash`; model lain dapat dipilih melalui `CHAT_MODEL`, misalnya `deepseek-v4-pro`.

- **Kunci API** dibaca dari environment variable `OPENCODE_API_KEY` dan tidak disimpan di repositori. Di Posit Connect Cloud, tambahkan kunci sebagai environment variable/secret pada konten. Untuk lokal, isi `OPENCODE_API_KEY=...` di `.Renviron` (sudah diabaikan `.gitignore`), lalu mulai ulang sesi R. Variabel opsional: `CHAT_MODEL` (bawaan `deepseek-v4.1-flash`) dan `OPENCODE_GO_BASE_URL` (bawaan `https://opencode.ai/inference/go/openai/v1`).
- Bila `OPENCODE_API_KEY` belum diatur, menu **Tanya Data** menampilkan pemberitahuan konfigurasi dan kelima menu lain tetap berfungsi normal.
- Setiap sesi pengguna membuat satu klien `ellmer` dengan header `x-opencode-session` yang stabil per percakapan dan `User-Agent: lopi-pkb/1.0`. Kunci dikirim sebagai bearer token. Percakapan tidak disimpan di server.
- Sepuluh tool baca-saja tersedia di `R/mod_asisten.R`: `konteks_dashboard`, `ringkasan_simulasi`, `cari_kecamatan`, `detail_kecamatan`, `bandingkan_wilayah`, `layanan_kb`, `peringkat_layanan_kb`, `data_non_asn`, `cpns_peta_jabatan`, dan `glosarium`. Tool hanya membaca `data/kecamatan.rds` dan `data/konteks.rds` (agregat Non-PII) serta memakai mesin simulasi `R/data.R`. Tanpa argumen wilayah, tool mengikuti filter aktif; argumen wilayah eksplisit menjangkau seluruh Sulawesi.
- `peringkat_layanan_kb` memeringkat provinsi, kabupaten/kota, atau kecamatan menurut unmet need, KB pascapersalinan, KB baru, KB modern (mCPR), peserta KB aktif, dan MKJP, baik dalam persen/angka per PUS maupun jumlah. Data layanan Januari–November 2026 mencakup 1.026 kecamatan (termasuk 19 kecamatan verifikasi) dan masih sementara. Jika pertanyaan "tertinggi/terendah" ambigu antara jumlah dan persentase, asisten menampilkan kedua ukuran.
- Perintah sistem menegaskan istilah resmi, larangan mengarang angka, larangan menampilkan data pribadi, serta kewajiban menyebut filter dan parameter. Jawaban AI tetap perlu diverifikasi pada tampilan dasbor.
- Uji `tests/uji_asisten.R` tidak memanggil API LLM: ia memeriksa angka acuan, filter aktif, validasi argumen, glosarium, pendaftaran tool, dan tampilan UI. Panggilan streaming ke OpenCode Go hanya terjadi saat pengguna mengirim pesan.

## Sumber dan privasi

SIGA K/0 tanggal 23 Desember 2026 merupakan sumber komposisi. Data layanan Januari–November 2026 mencakup 1.026 kecamatan. Peta menggunakan [batas wilayah dengan lisensi MIT](data/sumber/SUMBER_BATAS_WILAYAH.md). Data [pengadaan CPNS 2026](data/sumber/CPNS_2026.md) berasal dari SSCASN per 28 Desember. Peta Jabatan 2026 merujuk pada 203/KEP/B2/2026.

Hanya agregat wilayah dimuat. Dasbor lokal menampilkan jumlah ASN dan BUP sesuai K/0 untuk 1.026 kecamatan, termasuk wilayah dengan 1–2 ASN. Wilayah yang perlu verifikasi menampilkan jumlah tercatat dengan keterangan verifikasi dan tanda — pada hasil simulasi. Tampilan arus dan rekap tetap pada tingkat kabupaten/kota termasuk saat satu kecamatan dipilih. Simpan berkas `data/` di sisi server. Jangan menyalin data antara ke `www/` atau menyebarkan berkas internal.

## Data dalam folder ini

Folder ini mandiri untuk dijalankan maupun dipublikasikan. Semua data yang dibaca aplikasi ada di `data/`:

- `data/kecamatan.rds`, `data/konteks.rds`, `data/batas.rds` — berkas runtime aplikasi (agregat Non-PII).
- `data/csv/` — ekspor CSV agregat untuk transparansi (15 berkas).
- `data/geojson/` — ekspor poligon kecamatan dan provinsi.
- `data/sumber/` — dokumen sumber batas wilayah, CPNS 2026, dan pemetaan kode wilayah.
- `data/README.md` — kamus data, jumlah baris, sumber, dan cara memperbarui.

Data mentah SIGA/K/0 yang memuat data pribadi tidak disertakan dan tidak boleh ditambahkan ke repositori.

## Pemeliharaan dan uji

Jalankan dari folder `dashboard-shiny/` (folder ini dapat menjadi akar repositori):

```bash
Rscript --vanilla tests/uji_simulasi.R
Rscript --vanilla tests/uji_asisten.R
Rscript --vanilla tests/uji_shiny.R
Rscript --vanilla tools/ekspor_csv.R
```

Uji pertama memeriksa perhitungan dan tabel acuan. Uji kedua memeriksa sepuluh tool asisten AI, angka acuan, peringkat layanan KB, filter aktif, validasi argumen, glosarium, dan UI tanpa memanggil API. Uji ketiga menggunakan `shiny::testServer()` untuk memeriksa perubahan pada keenam menu, termasuk pencarian, wilayah yang perlu verifikasi dan rincian kecamatan dengan 1–2 ASN. Paket `testthat` diperlukan untuk pengujian reaktivitas.

`app.R` mengatur navigasi dan filter. `R/data.R` berisi mesin simulasi, pengelompokan BUP per tahun, dan fungsi title-case cepat untuk nama wilayah. Enam berkas `R/mod_*.R` memisahkan menu; `R/mod_asisten.R` mengatur menu **Tanya Data**, prompt sistem, dan sepuluh tool baca-saja. `R/tema.R` dan `www/app.css` mengatur tampilan; `www/tema-visual.css` dimuat setelahnya dan berisi warna, tipografi, kartu, bilah navigasi LOPI PKB, serta gaya panel chat. `www/tampilan.js` menyesuaikan jarak label grafik dengan lebar layar agar tidak terpotong. Logo aplikasi berada di `www/logo/lopi.svg`. Font Rubik disertakan beserta lisensi SIL OFL. `www/app.js` mengatur penutupan panel ambang, navigasi ponsel, perpindahan ke tabel, dan pengisian pilihan wilayah dari `www/wilayah-filter.js`. `www/peta.js` memuat aset Leaflet secara luring saat menu **Peta dan Rincian** pertama kali dibuka.

Aplikasi dapat berjalan dari folder ini dengan berkas RDS yang sudah disiapkan. Pembentukan ulang RDS dari data mentah dilakukan di proyek induk dengan `skrip/08_siapkan_data_shiny.R`; skrip itu tidak disertakan karena membutuhkan data pribadi. Setelah RDS diperbarui, jalankan ulang `tools/ekspor_csv.R` agar salinan CSV/GeoJSON dan `www/wilayah-filter.js` ikut sinkron. Pembaruan berlaku setelah aplikasi dimulai ulang.

**Kinerja pemuatan.** `judul()` memakai title-case vektor cepat, bukan `tools::toTitleCase()` per panggilan. Data pilihan filter ada di berkas statis `www/wilayah-filter.js` (tidak lagi ditanam di HTML). Payload peta baru dihitung saat menu **Peta dan Rincian** aktif, aset Leaflet dan UI/JS `shinychat` dimuat saat menunya pertama kali dibuka, dan hasil simulasi memakai cache aplikasi berbatas 64 MB (`cachem::cache_mem`) agar sesi berikutnya tidak menghitung ulang parameter yang sama.

## Deploy dan GitHub

Folder `dashboard-shiny/` dirancang mandiri: `app.R`, `R/`, `www/`, `data/`, `tools/`, `tests/`, dan dokumen berada di dalamnya. Tidak ada berkas di luar folder ini yang dibutuhkan saat aplikasi berjalan.

**Hanya folder ini yang diunggah ke GitHub** (jadikan folder `dashboard-shiny/` sebagai akar repositori):

```bash
git init
git add .
git commit -m "Dasbor LOPI PKB"
git branch -M main
git remote add origin https://github.com/<akun>/<repo>.git
git push -u origin main
```

`.gitignore` mencegah berkas lokal R/RStudio, log, dan kredensial deploy (`rsconnect/`) ikut ter-commit, serta mengecualikan dokumen interpretasi lokal (`INTERPRETASI_DATA_DASHBOARD.*` dan `interpretasi-fig/`). Jangan menambahkan token/`.Renviron` atau data mentah ke repositori.

**Deploy aplikasi Shiny** (shinyapps.io, Posit Connect, atau Posit Connect Cloud):

- `manifest.json` di akar folder ini mencatat 32 berkas runtime (`app.R`, sembilan berkas `R/`, `www/`, tiga RDS `data/`, dan dua GeoJSON `data/geojson/`) dan 75 paket R untuk Posit Connect Cloud, termasuk `shinychat` dan `ellmer`. Berkas ini dibuat dengan `rsconnect::writeManifest()` hanya untuk berkas runtime; perbarui bila dependensi atau berkas runtime berubah. Paket berat seperti `sf`, `leaflet`, `raster`, `terra`, dan `gt` sudah dikeluarkan dari dependensi aplikasi; peta tetap memakai Leaflet JS luring dari aset `www/leaflet/` agar bisa diperbesar dan digeser tanpa kompilasi paket berat.
- Untuk mengganti manifest: jalankan dari folder ini `Rscript --vanilla tools/buat_manifest.R` lalu periksa kembali jumlah berkas dan paketnya. Skrip itu hanya menyertakan `app.R`, `R/*.R`, `www/`, `data/*.rds`, dan `data/geojson/*.geojson`, sehingga dokumen interpretasi, CSV, sumber, dan tes tidak ikut masuk manifest. Jangan memakai `writeManifest(appDir='.', appMode='shiny')` tanpa `appFiles` karena seluruh berkas di folder akan ikut tercatat.
- Di Posit Connect Cloud, atur `OPENCODE_API_KEY` sebagai environment variable/secret konten agar menu **Tanya Data** aktif; `CHAT_MODEL` dan `OPENCODE_GO_BASE_URL` bersifat opsional. Jangan menaruh kunci di repositori atau di kode klien.
- Deploy langsung dari folder: `rsconnect::deployApp(appDir = ".", appName = "lopi-pkb")` (perlu login shinyapps.io/Posit Connect).
- Di Posit Connect Cloud: pilih **New content** → hubungkan repositori GitHub publik ini → pilih `app.R` sebagai primary file → deploy. `manifest.json` sudah tersedia sehingga tidak ada peringatan manifest/renv.lock.

Paket R yang dibutuhkan sama dengan daftar di bagian **Menjalankan dasbor**. Data runtime di `data/*.rds` ikut ter-deploy; CSV dan GeoJSON tidak diperlukan aplikasi saat berjalan, tetapi aman disertakan di repositori.
