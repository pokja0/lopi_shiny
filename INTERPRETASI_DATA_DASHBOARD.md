# Interpretasi Data Dasbor: Penataan Formasi Kosong karena Pensiun PKB/PLKB

Dokumen ini menjelaskan seluruh data, angka, grafik, tabel, dan pesan yang ditampilkan pada dasbor R Shiny `dashboard-shiny/` untuk enam provinsi Sulawesi. Angka contoh memakai pengaturan bawaan: seluruh Sulawesi, batas tahun pensiun 2031, 1.250 PUS dan 3 desa/kelurahan per ASN, serta lingkup penempatan Antarprovinsi. Jika filter atau penggeser diubah, nilai mengikuti aturan yang sama.

> Sumber utama: SIGA K/0 23 Desember 2026, data layanan Januari–November 2026, TAPIS PKB, olahan AGV, SSCASN per 28 Desember 2026, Peta Jabatan 2026 (203/KEP/B2/2026), dan batas wilayah berlisensi MIT. Semua tampilan adalah agregat wilayah; nama, NIP, NIK, dan tanggal lahir tidak pernah ditampilkan.

## 1. Kerangka dasbor dan aturan perhitungan

### 1.1 Pembagian menu

Dasbor memiliki lima menu utama di bilah navigasi putih:

- **Ringkasan Formasi**: panel keputusan utama berisi sisa kekurangan beserta tiga kartu pendukung (kekurangan awal, formasi dialihkan, dan kekurangan yang teratasi), grafik lingkup penempatan, tren tahunan, tabel kebutuhan menurut wilayah, rincian usulan penempatan, grafik divergen kekurangan–kelebihan kecamatan, dan diagram Sankey asal dan tujuan formasi.
- **Peta dan Rincian**: peta kekurangan per kecamatan, panel rincian kecamatan, dan Lembar Keputusan dengan empat tampilan tabel.
- **Desa dan Petugas**: desa yang memerlukan petugas pengganti menurut TAPIS, pensiun menurut jenjang, pelatihan dan perlengkapan, serta antrean data yang perlu verifikasi.
- **Layanan dan Data**: empat kartu layanan, Peta Jabatan dan CPNS 2026, domisili, kategori CPNS, capaian KB menurut domisili, dan grafik KB baru menurut beban petugas.
- **Non-ASN** membandingkan capaian layanan, usia, pendidikan, dan pelatihan Non-ASN dan ASN. Data ini mendukung usulan prioritas PPPK dan tidak mengubah perhitungan formasi.

Tombol **Panduan** membuka ringkasan cara membaca simulasi. Tombol **Atur ulang** mengembalikan filter, tahun, lingkup, dan ambang ke bawaan. Bilah atas selalu menampilkan judul menu, cakupan wilayah yang sedang dipilih, dan jumlah kecamatan yang sesuai konteks menu.

![Gambar 1. Bilah atas, lima menu utama, tombol Atur ulang, Panduan, serta filter global dasbor.](interpretasi-fig/00-header.png)

### 1.2 Kontrol global

| Kontrol | Pilihan / rentang | Bawaan | Yang dihitung |
|---|---|---:|---|
| Provinsi | Seluruh Sulawesi atau salah satu dari 6 provinsi | Seluruh Sulawesi | Menyaring tampilan, bukan mengubah simulasi enam provinsi |
| Kabupaten/kota | Semua kabupaten/kota atau 81 kabupaten/kota | Semua kabupaten/kota | Menyaring tampilan; pilihan berjenjang setelah provinsi |
| Kecamatan | Semua kecamatan atau salah satu dari 1.026 kecamatan | Semua kecamatan | Menyaring tampilan; kode kecamatan menjadi penentu utama |
| Batas tahun pensiun | Hingga 2027, 2028, 2029, 2030, atau 2031 | Hingga 2031 | Tahun terakhir dalam simulasi. Tahun 2027 mencakup catatan BUP hingga 2026. |
| Lingkup penempatan | Tetap di asal; Dalam kabupaten/kota; Dalam provinsi; Antarprovinsi | Antarprovinsi | Menentukan batas tujuan pengalihan formasi |
| PUS per ASN | 700–2.000, langkah 50 | 1.250 | Ambang PUS untuk kebutuhan minimum per kecamatan |
| Desa/kelurahan per ASN | 1–10, langkah 1 | 3 | Ambang desa untuk kebutuhan minimum per kecamatan |
| Atur ulang | Tombol | — | Mengembalikan semua kontrol ke nilai bawaan |

Kontrol **Atur Simulasi**, **Batas tahun pensiun**, dan **Lingkup penempatan** hanya tampil pada kedua menu simulasi, yaitu **Ringkasan Formasi** dan **Peta dan Rincian**. Tiga menu pendukung hanya menampilkan filter **Provinsi**, **Kabupaten/kota**, dan **Kecamatan**.

Di bilah atas, menu **Ringkasan Formasi** dan **Peta dan Rincian** menampilkan `6 provinsi · 1.007 kecamatan dalam simulasi · 1.250 PUS dan 3 desa/kelurahan per ASN`. Menu **Desa dan Petugas** dan **Layanan dan Data** menampilkan `6 provinsi · 1.026 kecamatan terpilih · Periode tercantum di tiap bagian`. Menu **Non-ASN** menampilkan `6 provinsi · 1.026 kecamatan terpilih · K/0 23 Desember 2026`. Perbedaan 1.007 dan 1.026 berasal dari 19 kecamatan yang perlu verifikasi dan tidak disimulasikan.

![Gambar 2. Panel Beban per ASN yang dibuka tombol Atur Simulasi berisi penggeser PUS per ASN (700–2.000) dan Desa/kelurahan per ASN (1–10) beserta penjelasan asumsinya.](interpretasi-fig/00-atur-beban.png){width=40%}

![Gambar 3. Jendela Panduan berisi ringkasan penempatan formasi kosong karena pensiun, cara membandingkan skenario, aturan pengalihan, dan catatan data termasuk menu Non-ASN.](interpretasi-fig/00-panduan.png){width=86%}

### 1.3 Rumus dasar

Untuk setiap kecamatan, kebutuhan minimum ASN dihitung dengan:

`kebutuhan = min(desa, max(1, ceil(PUS / ambang_PUS), ceil(desa / ambang_desa)))`

- `PUS` adalah jumlah pasangan usia subur di kecamatan.
- `desa` adalah jumlah desa/kelurahan di kecamatan.
- `ceil` berarti pembulatan ke atas ke bilangan bulat berikutnya.
- `max(1, ...)` memastikan setiap kecamatan membutuhkan minimal satu ASN.
- `min(desa, ...)` membatasi kebutuhan minimum hingga satu ASN per desa/kelurahan. Kecamatan mendapat **prioritas pengisian** jika kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan.

Kekurangan awal adalah `max(0, kebutuhan - ASN tercatat)` per kecamatan, lalu dijumlahkan. Karena dihitung per kecamatan, angka 1.014 bukan sekadar `4.136 - 3.747 = 389`; selisih total menyembunyikan kelebihan di sebagian kecamatan dan kekurangan di kecamatan lain. Kelebihan ASN di satu kecamatan tidak otomatis menutup kekurangan kecamatan lain kecuali melalui pengalihan formasi.

Formasi kosong karena pensiun adalah formasi yang terbuka saat ASN mencapai batas usia pensiun (BUP) sampai tahun yang dipilih; ini bukan tambahan formasi baru. Untuk tiap tahun, sejumlah formasi yang “bebas” dapat dialihkan hanya jika kecamatan asal tetap memenuhi kebutuhan minimumnya setelah ASN pensiun:

`bebas = min(pensiun tahun itu, max(0, stok ASN - kebutuhan))`

Setelah kebutuhan minimum di kecamatan asal terpenuhi, simulasi mencari tujuan di kabupaten/kota yang sama, lalu di provinsi yang sama, lalu di provinsi lain sesuai lingkup penempatan. Di dalam lingkup yang sama, simulasi mendahulukan kecamatan yang mendapat prioritas pengisian; setelah itu dipilih kecamatan yang masih kurang dengan rasio `kebutuhan / max(stok, 0.5)` tertinggi, lalu PUS terbesar dan urutan data sumber. Sisa formasi yang tidak mendapat tujuan dikembalikan ke asal. Formasi yang tidak dialihkan disebut **formasi tetap di asal**; formasi yang diterima suatu kecamatan disebut **formasi masuk**.

### 1.4 Contoh penelusuran

- **Kecamatan Mamuju** (Kabupaten Mamuju, Sulawesi Barat): PUS 9.043 dibagi 1.250 menghasilkan 8 ASN setelah pembulatan ke atas; 8 desa dibagi 3 menghasilkan 3 ASN. Kebutuhan minimum 8 ASN, ASN tercatat 8, sehingga kekurangan awal 0.
- **Kecamatan Pagimana** (Kabupaten Banggai, Sulawesi Tengah): PUS 3.359 ÷ 1.250 → 3 ASN; 33 desa ÷ 3 → 11 ASN. Kebutuhan minimum 11 ASN; ASN tercatat 2; kekurangan awal 9. Setelah menerima 2 formasi masuk, sisa kekurangan 7.
- **Kecamatan Kalumpang** (Kabupaten Mamuju): ASN tercatat 3, kebutuhan 5, kekurangan awal 2. Dua formasi dialihkan ke Kalumpang: satu dari Kecamatan Simboro (Kabupaten Mamuju) dan satu dari Kecamatan Binuang (Kabupaten Polewali Mandar), keduanya masih memiliki kelebihan ASN di atas kebutuhan minimum. Setelah pengalihan, Kalumpang tidak lagi kurang dan kedua kecamatan asal tetap memenuhi kebutuhan minimumnya.
- **Kecamatan Biringkanaya** (Kota Makassar, Sulawesi Selatan): PUS 26.449 ÷ 1.250 → 22 ASN; desa/kelurahan 11 ÷ 3 → 4 ASN. Karena satu kelurahan maksimal dipegang satu PKB, kebutuhan minimum dibatasi menjadi 11 ASN (bukan 22). Dengan ASN tercatat 10, kekurangan awal 1; sebagai kecamatan yang mendapat prioritas pengisian, Biringkanaya menerima 1 formasi masuk pada simulasi antarprovinsi.

> Pengalihan tidak menambah kekurangan di daerah asal karena hanya memakai kelebihan ASN di atas kebutuhan minimum kecamatan asal. **Sisa kekurangan** menjadi dasar usulan formasi baru.

### 1.5 Skenario bawaan dan skenario pembanding

Dasbor dibuka dengan 1.250 PUS dan 3 desa/kelurahan per ASN. Proposal juga memakai skenario pembanding 1.000 PUS dan 5 desa/kelurahan per ASN. Tabel berikut merangkum hasil hingga 2031 untuk enam provinsi.

| Lingkup penempatan | Sisa kekurangan 1.250/3 | Formasi dialihkan 1.250/3 | Sisa kekurangan 1.000/5 | Formasi dialihkan 1.000/5 |
|---|---:|---:|---:|---:|
| Tetap di asal | 1.014 | 0 | 593 | 0 |
| Dalam kabupaten/kota | 905 | 109 | 497 | 96 |
| Dalam provinsi | 858 | 156 | 380 | 213 |
| Antarprovinsi | 715 | 299 | 245 | 348 |

Pada skenario 1.000/5, kebutuhan minimum turun menjadi 3.490 ASN, kekurangan awal 593 di 341 kecamatan, formasi kosong karena pensiun tetap 736, dan sisa kekurangan antarprovinsi 245 di 204 kecamatan. Pada skenario 1.250/3, kebutuhan minimum 4.136 ASN, kekurangan awal 1.014 di 472 kecamatan, sisa kekurangan antarprovinsi 715 di 388 kecamatan, dan 299 formasi berhasil dialihkan.

## 2. Menu Ringkasan Formasi

### 2.1 Panel keputusan utama dan indikator

Panel keputusan utama menampilkan **Sisa kekurangan** sebagai angka terbesar, dilengkapi alur kekurangan awal → formasi masuk → sisa kekurangan, bilah capaian, serta tiga kartu pendukung: Kekurangan awal, Formasi dialihkan, dan Kekurangan yang teratasi.

![Gambar 4. Ringkasan Formasi pada pengaturan awal menampilkan Sisa kekurangan sebagai panel keputusan utama beserta Kekurangan awal, Formasi dialihkan, dan Kekurangan yang teratasi.](interpretasi-fig/01-ikhtisar-angka.png)

| Kartu | Nilai bawaan | Satuan / subjudul | Cara membaca dan sumber |
|---|---:|---|---|
| Kekurangan awal | 1.014 | 472 kecamatan | Jumlah formasi yang diperlukan agar setiap kecamatan mencapai kebutuhan minimum sebelum simulasi. |
| Formasi dialihkan | 299 | dari 736 formasi kosong karena pensiun | Formasi yang dialihkan dari kecamatan asal ke kecamatan lain. Dihitung di kecamatan asal. |
| Sisa kekurangan | 715 | 388 kecamatan | Kekurangan awal dikurangi formasi masuk. Angka ini menjadi dasar usulan formasi baru. |
| Kekurangan yang teratasi | 29,5% | 299 dari 1.014 formasi | Persentase kekurangan awal yang dapat dipenuhi oleh formasi masuk. Jika kekurangan awal nol, kartu menampilkan tanda —. |

Pada pengaturan awal, 1.014 − 715 = 299 formasi. Persentase kekurangan yang teratasi adalah 299 ÷ 1.014 × 100% = **29,5%**. Perhitungan ini memakai kekurangan awal sebagai pembagi.

> **Contoh filter Sulawesi Barat.** Sebanyak 38 formasi dialihkan dari kecamatan di Sulawesi Barat. Kecamatan di provinsi itu menerima 11 formasi masuk. Jumlah ini memenuhi seluruh kekurangan awal di Sulawesi Barat, yaitu 11 dari 11 formasi (100%). Filter wilayah menyaring hasil simulasi enam provinsi.

### 2.2 Grafik Sisa kekurangan menurut lingkup penempatan

![Gambar 5. Grafik batang sisa kekurangan untuk empat lingkup penempatan. Batang biru menunjukkan lingkup penempatan yang dipilih.](interpretasi-fig/01-ikhtisar-lingkup.png)

Setiap batang menunjukkan sisa kekurangan pada satu lingkup penempatan. Seluruh batang mengikuti filter wilayah, batas tahun pensiun, dan beban per ASN. Tabel berikut menampilkan hasil pada pengaturan awal.

| Lingkup penempatan | Sisa kekurangan | Formasi tetap di asal | Formasi dialihkan |
|---|---:|---:|---:|
| Tetap di asal | 1.014 | 736 | 0 |
| Dalam kabupaten/kota | 905 | 627 | 109 |
| Dalam provinsi | 858 | 580 | 156 |
| Antarprovinsi | 715 | 437 | 299 |

Batang yang lebih pendek menunjukkan sisa kekurangan lebih kecil. Mengklik batang atau memilih opsi di kontrol `Lingkup penempatan` mengubah skenario aktif untuk seluruh dasbor. Sumber nilai adalah `hitung()` untuk tiap `lingkup` 0–3 pada `R/data.R`. Jika filter wilayah aktif, nilai tiap batang adalah sisa kekurangan wilayah itu, bukan hanya arus di dalam wilayah.

### 2.3 Grafik Sisa kekurangan per tahun

![Gambar 6. Grafik garis sisa kekurangan 2026–2031. Garis putus-putus adalah pembanding tetap di asal; garis biru adalah lingkup penempatan terpilih.](interpretasi-fig/01-ikhtisar-tren.png)

Grafik garis membandingkan sisa kekurangan kumulatif dari 2026 sampai batas tahun yang dipilih. Garis putus-putus biru muda adalah pembanding “Tetap di asal”; garis biru adalah lingkup penempatan terpilih. Nilai bawaan (skenario antarprovinsi, batas 2031):

| Tahun | 2026 | 2027 | 2028 | 2029 | 2030 | 2031 |
|---|---:|---:|---:|---:|---:|---:|
| Tetap di asal (garis putus-putus) | 1.014 | 1.014 | 1.014 | 1.014 | 1.014 | 1.014 |
| Lingkup penempatan terpilih (garis biru) | 1.014 | 874 | 834 | 798 | 750 | 715 |

Cara membaca: tahun 2026 menunjukkan kekurangan awal. Setiap tahun, formasi kosong karena pensiun yang tidak dibutuhkan di asal dapat mengisi kekurangan di kecamatan lain sehingga garis biru turun. Tahun 2027 memuat 146 catatan BUP hingga 2026; karena itu penurunan terbesar biasanya terjadi di 2027. Garis putus-putus tetap datar karena semua formasi tetap di asal. Bila batas tahun diubah, sumbu x berhenti di tahun tersebut. Sumber: matriks `kurang` dari `hitung()`, dihitung dari kolom `k26`–`k31` pada `kecamatan.rds`.

### 2.4 Tabel Kebutuhan minimum dan kekurangan menurut wilayah

![Gambar 7. Tabel kebutuhan minimum dan kekurangan menurut wilayah pada filter seluruh Sulawesi, dengan enam baris provinsi dan baris total di bawah tabel.](interpretasi-fig/01-ikhtisar-tabel.png)

Tabel menampilkan agregat wilayah sesuai filter. Bila provinsi masih “Seluruh Sulawesi”, baris adalah 6 provinsi; bila provinsi dipilih, baris adalah kabupaten/kota; bila kabupaten/kota dipilih, baris adalah kecamatan. Kolom yang ditampilkan: `Provinsi`, `Kekurangan awal`, `Formasi masuk`, `Sisa kekurangan`, `ASN tercatat`, `Kebutuhan minimum`. Kolom `Sisa kekurangan` berwarna jingga bila lebih dari nol. Tabel dapat dicari dengan kotak **Cari**, diurutkan dengan klik judul kolom, dan diatur jumlah barisnya.

Nilai bawaan per provinsi hingga 2031 (skenario antarprovinsi):

| Provinsi | Kekurangan awal | Formasi masuk | Sisa kekurangan | ASN tercatat | Kebutuhan minimum |
|---|---:|---:|---:|---:|---:|
| Sulawesi Utara | 417 | 104 | 313 | 230 | 647 |
| Sulawesi Tengah | 241 | 50 | 191 | 572 | 772 |
| Sulawesi Tenggara | 176 | 49 | 127 | 788 | 838 |
| Gorontalo | 94 | 10 | 84 | 186 | 278 |
| Sulawesi Selatan | 75 | 75 | 0 | 1.565 | 1.323 |
| Sulawesi Barat | 11 | 11 | 0 | 406 | 278 |
| **Total** | **1.014** | **299** | **715** | **3.747** | **4.136** |

Baris total di bawah tabel berbunyi `Kebutuhan minimum 4.136 ASN · 3.747 ASN tercatat`. Kolom `Formasi masuk` adalah formasi yang diterima wilayah dari kecamatan lain; kolom `Sisa kekurangan` adalah kekurangan setelah pengalihan. Karena itu `Kekurangan awal - Sisa kekurangan = Formasi masuk` berlaku pada tiap baris agregat. Tombol **Buka peta** memindahkan pengguna ke menu Peta dan Rincian. Sumber: `ringkas()` atas hasil `hitung()` dengan pengelompokan `prov`, `kab`, atau `kec` sesuai filter.

### 2.5 Panel Penempatan formasi kosong karena pensiun

![Gambar 8. Panel penempatan formasi kosong karena pensiun: total formasi kosong karena pensiun, komposisi tetap dan dialihkan, tujuan pengalihan menurut jalur, serta catatan kelebihan ASN asal.](interpretasi-fig/01-ikhtisar-penempatan.png){width=72%}

Panel ini merinci 736 formasi kosong karena pensiun pada 1.007 kecamatan analisis:

- **Formasi kosong karena pensiun di wilayah asal**: 736 formasi.
- **Formasi tetap di asal**: 437 formasi (736 − 299).
- **Formasi dialihkan**: 299 formasi.
- **Formasi dialihkan menurut jalur**: Satu kabupaten/kota 84; Lintas kabupaten/kota 72; Lintas provinsi 143. Total ketiganya 299.
- **Formasi masuk** berjumlah 299 untuk seluruh Sulawesi.

Setiap jalur menampilkan ikon informasi tentang pihak yang perlu berkoordinasi: Pemda dan OPD untuk satu kabupaten/kota; Perwakilan BKKBN provinsi dan Pemda untuk lintas kabupaten/kota dalam provinsi; Dua eselon II, koordinasi BKN dan KemenPANRB untuk lintas provinsi.

> Formasi dialihkan dihitung di kecamatan asal. Formasi masuk dihitung di kecamatan tujuan. Keduanya mencakup pengalihan antarkecamatan dalam wilayah yang sama. Pengalihan hanya memakai kelebihan ASN di atas kebutuhan minimum sehingga tidak menambah kekurangan di kecamatan asal.

### 2.6 Kekurangan dan kelebihan menurut wilayah

![Gambar 9. Grafik divergen kekurangan dan kelebihan menurut kecamatan pada mode Sesudah: delapan kecamatan dengan sisa kekurangan terbesar di kiri dan delapan dengan kelebihan ASN terbesar di kanan, beserta total kekurangan dan kelebihan.](interpretasi-fig/01-ikhtisar-divergen.png)

Pilih **Tingkat wilayah** untuk membandingkan provinsi, kabupaten/kota, atau kecamatan. **Grafik** menunjukkan wilayah dengan kekurangan dan kelebihan ASN terbesar. **Tabel lengkap** mencakup seluruh wilayah sesuai filter, dengan pencarian, pengurutan, dan pilihan halaman. Tabel memuat Wilayah, Kekurangan awal (Sebelum) atau Sisa kekurangan (Sesudah), Kelebihan ASN, Kebutuhan minimum, dan ASN tercatat. Mode **Sesudah** juga memuat ASN setelah simulasi.

Pada pengaturan awal, tabel mencakup 6 provinsi, 81 kabupaten/kota, atau 1.007 kecamatan. Sisa kekurangan berjumlah 715 formasi di 4 provinsi dan 44 kabupaten/kota. Kelebihan ASN berjumlah 326 orang di 5 provinsi dan 48 kabupaten/kota.

- **Sesudah** (bawaan) memakai hasil simulasi: Sisa kekurangan = Kekurangan awal − Formasi masuk. Kelebihan ASN = `max(0, ASN setelah simulasi - kebutuhan minimum)`. Pada pengaturan bawaan 1.250/3: total kekurangan 715 formasi di 388 kecamatan; kelebihan ASN berjumlah 326 orang di 181 kecamatan. Kekurangan terbesar: Pagimana (Banggai) 7; Bungku Selatan (Morowali), Bunta (Banggai), Toili (Banggai), dan Tabukan Utara (Kepulauan Sangihe) masing-masing 5; Belang (Minahasa Tenggara), Likupang Barat (Minahasa Utara), dan Pipikoro (Sigi) masing-masing 4. Kelebihan ASN terbesar: Pamboang (Majene) 7, Sendana (Majene) 7, Malangke (Luwu Utara) 6, Wangi-Wangi (Wakatobi) 6, Topoyo (Mamuju Tengah) 6, dan Maginti (Muna Barat) 6.
- **Sebelum** memakai data K/0: Kekurangan awal = `max(0, kebutuhan minimum - ASN tercatat)` dan Kelebihan ASN = `max(0, ASN tercatat - kebutuhan minimum)`. Pada pengaturan bawaan: total kekurangan 1.014 formasi di 472 kecamatan; kelebihan ASN berjumlah 625 orang di 314 kecamatan. Kekurangan terbesar adalah Pagimana (Banggai) 9; Bungku Selatan (Morowali), Bunta (Banggai), dan Toili (Banggai) masing-masing 7; Bokan Kepulauan (Banggai Laut), Pipikoro (Sigi), Tabukan Utara (Kepulauan Sangihe), dan Tamako (Kepulauan Sangihe) masing-masing 6. Kelebihan ASN terbesar Pamboang 10 dan Malangke 9. Kecamatan Biringkanaya, yang sebelumnya tampak paling kurang karena kebutuhan ASN berdasarkan PUS mencapai 22, kini memiliki kebutuhan minimum 11 (batas kapasitas desa/kelurahan) dan kekurangan awal 1.

Cara membaca: batang ke kiri dari garis nol adalah kekurangan formasi (merah); batang ke kanan adalah kelebihan ASN di atas kebutuhan minimum (hijau). Sumbu x memakai nilai absolut dengan skala simetris kiri–kanan, sehingga panjang batang langsung dapat dibandingkan. Arahkan kursor ke batang untuk melihat nama kecamatan, kabupaten/kota, provinsi, kebutuhan minimum, ASN tercatat, dan ASN setelah simulasi (pada mode Sesudah). Kecamatan yang seimbang (kekurangan dan kelebihan nol) tidak digambar. Bila filter berupa kecamatan yang perlu verifikasi atau tidak ada kekurangan/kelebihan, panel menampilkan pesan kosong yang sesuai. Sumber: `hasil()` dari `hitung()` pada `R/data.R`, dengan `akhir` sebagai ASN setelah simulasi.

### 2.7 Asal dan tujuan formasi (Sankey)

![Gambar 10. Diagram Sankey asal dan tujuan formasi dengan pilihan Tingkat wilayah Provinsi pada pengaturan bawaan: 299 formasi dialihkan, node asal di kiri dan node tujuan di kanan, dengan total formasi pada tiap node.](interpretasi-fig/01-ikhtisar-sankey.png)

Sankey menggambarkan bagaimana 299 formasi yang dialihkan bergerak dari provinsi asal (kiri) ke provinsi tujuan (kanan). Pilihan **Tampilan** menyediakan mode **Sankey** atau **Tabel lengkap** (bawaan Sankey). Pada mode Tabel lengkap, seluruh aliran ditampilkan sebagai tabel Asal/Tujuan/Formasi dengan pencarian, pengurutan, dan paginasi. Node Sankey diurutkan menurut hierarki wilayah (provinsi → kabupaten/kota → kecamatan) dan abjad agar mudah dipindai; pada tingkat provinsi urutannya Gorontalo, Sulawesi Barat, Sulawesi Selatan, Sulawesi Tengah, Sulawesi Tenggara, Sulawesi Utara. Pilihan **Tingkat wilayah** dapat diubah ke kabupaten/kota atau kecamatan. Semua tingkat wilayah digambar penuh pada kanvas gulir vertikal, misalnya tingkat kabupaten/kota di seluruh Sulawesi (186 aliran, 75 wilayah) dan tingkat kecamatan di seluruh Sulawesi (294 aliran, 428 wilayah), tanpa disederhanakan atau diagregasi. Tabel lengkap juga memuat seluruh aliran pada tingkat pilihan. Contoh, dengan filter Kabupaten Mamuju pada tingkat Kecamatan, Sankey menampilkan 9 aliran, termasuk Simboro → Kalumpang 1 formasi dan Binuang → Kalumpang 1 formasi. Formasi yang **tetap di asal** (437 formasi pada pengaturan bawaan) tidak digambarkan. Teks di bawah grafik menyebutkan jumlah formasi yang dialihkan dan total formasi tetap di asal yang tidak digambar. Nilai pada node adalah jumlah formasi yang keluar dari provinsi asal atau masuk ke provinsi tujuan; lebar pita sebanding dengan jumlah formasi pada aliran itu. Arahkan kursor ke node atau pita untuk membaca angkanya.

Pada pengaturan bawaan 1.250/3 dan 2031, aliran utamanya meliputi Sulawesi Selatan → Sulawesi Utara 82 formasi, Sulawesi Selatan → Sulawesi Selatan 75, Sulawesi Tenggara → Sulawesi Tenggara 49, Sulawesi Selatan → Sulawesi Tengah 26, Sulawesi Barat → Sulawesi Utara 22, Sulawesi Tengah → Sulawesi Tengah 21, Sulawesi Barat → Sulawesi Barat 11, Sulawesi Selatan → Gorontalo 8, Sulawesi Barat → Sulawesi Tengah 3, dan Sulawesi Barat → Gorontalo 2. Node tujuan Sulawesi Utara menerima 104 formasi; Sulawesi Selatan 75; Sulawesi Tengah 50; Sulawesi Tenggara 49; Sulawesi Barat 11; Gorontalo 10. Node asal Sulawesi Selatan mengeluarkan 191 formasi; Sulawesi Tenggara 49; Sulawesi Barat 38; Sulawesi Tengah 21.

Diagram ini juga mengikuti filter wilayah: aliran yang ditampilkan adalah aliran yang berasal dari atau menuju wilayah terpilih. Contoh, dengan filter Provinsi Sulawesi Barat, Sankey menampilkan 38 dari 299 formasi yang melibatkan Sulawesi Barat. Diagram mengikuti lingkup penempatan dan batas tahun aktif. Sumber: `model()$arus` yang dibentuk `hitung()`; agregasi provinsi asal dan tujuan dilakukan langsung di server.

## 3. Menu Peta dan Rincian

Menu ini menampilkan peta kekurangan, rincian kecamatan, dan **Lembar Keputusan**. Cakupan atas menampilkan `6 provinsi · 1.007 kecamatan dalam simulasi · 1.250 PUS dan 3 desa/kelurahan per ASN` pada pengaturan bawaan.

### 3.1 Peta Kekurangan per kecamatan

![Gambar 11. Peta kekurangan per kecamatan mode Sesudah, lengkap dengan legenda enam kelas warna dan pilihan Sebelum/Sesudah.](interpretasi-fig/02-peta-kekurangan.png)

Peta memakai poligon batas kecamatan Sulawesi tanpa basemap internet. Warna poligon mengikuti jumlah formasi yang masih kurang menurut mode yang dipilih. Legenda berisi enam kelas:

| Warna / label | Arti |
|---|---|
| `0` (biru muda) | Tidak ada kekurangan |
| `1` (kuning muda) | Kurang 1 formasi |
| `2` (oranye muda) | Kurang 2 formasi |
| `3` (oranye tua) | Kurang 3 formasi |
| `≥4` (merah tua) | Kurang 4 formasi atau lebih |
| `Perlu verifikasi` (abu-abu) | Kecamatan belum disimulasikan karena data K/0 atau penugasan perlu verifikasi |

Radio **Sebelum / Sesudah** mengganti peta antara kekurangan awal (`Sebelum`) dan sisa kekurangan (`Sesudah`, bawaan). Sebaran jumlah kecamatan pada pengaturan bawaan:

| Kelas kekurangan | Sebelum simulasi | Sesudah simulasi |
|---|---:|---:|
| 0 | 535 | 619 |
| 1 | 189 | 166 |
| 2 | 124 | 143 |
| 3 | 100 | 60 |
| ≥4 | 59 | 19 |
| Perlu verifikasi | 19 | 19 |
| **Total** | **1.026** | **1.026** |

Label poligon saat disorot menampilkan `Kecamatan · Kabupaten — X formasi` atau `Perlu verifikasi`. Mengklik poligon memilih kecamatan itu untuk ditampilkan di panel **Rincian kecamatan**. Peta mengikuti filter wilayah: bila provinsi/kabupaten/kecamatan dipilih, poligon yang ditampilkan dan batas tampilan mengikuti pilihan itu. Sumber geometri: `peta/sulawesi_kec_ringkas.geojson` dan `peta/sulawesi_prov.geojson`, berasal dari `cahyadsn/wilayah_boundaries` dan `ardian28/GeoJson-Indonesia-38-Provinsi` (MIT). Catatan peta menyebut Toili Jaya dan Sombori Kepulauan belum tercakup di K/0.

> Warna abu-abu bukan berarti tidak ada PKB. Warna itu menandai 19 kecamatan yang belum masuk simulasi karena enam kecamatan belum memiliki catatan petugas di K/0 dan 13 kecamatan memiliki petugas yang tercatat di lebih dari satu kecamatan. Data tercatatnya tetap ditampilkan, tetapi hasil simulasinya ditandai `—`.

### 3.2 Panel Rincian kecamatan

![Gambar 12. Panel Rincian kecamatan untuk Pagimana, Kabupaten Banggai, dengan kekurangan awal dan sisa kekurangan, kebutuhan, ASN, formasi masuk, cara hitung, dan formasi kosong karena pensiun per tahun.](interpretasi-fig/02-peta-rincian.png){width=78%}

Panel kanan menampilkan kecamatan dengan sisa kekurangan terbesar (atau kecamatan yang dipilih lewat peta). Pada pengaturan bawaan, panel menampilkan **Pagimana, Kabupaten Banggai, Sulawesi Tengah**:

- Kekurangan awal → Sisa kekurangan **9 → 7**.
- Kebutuhan minimum: **11** ASN.
- ASN tercatat: **2**.
- Formasi masuk: **2**.
- Bagian **Cara menghitung kebutuhan minimum**: PUS 3.359 ÷ 1.250 → 3 ASN; Desa/kelurahan 33 ÷ 3 → 11 ASN; ambil angka terbesar setelah pembulatan ke atas, minimum 1 ASN, lalu batasi dengan jumlah desa/kelurahan (33). Untuk Pagimana batas ini tidak mengikat, sehingga kebutuhan minimum tetap 11 ASN.
- Bagian **Formasi kosong karena pensiun**: total 0 formasi untuk Pagimana, dirinci per tahun 2027–2031; di situ juga ditampilkan `Formasi tetap di asal` dan `Formasi dialihkan`.

Contoh batas kapasitas: untuk **Biringkanaya** (Kota Makassar), panel menampilkan PUS 26.449 ÷ 1.250 → 22 ASN dan desa/kelurahan 11 ÷ 3 → 4 ASN; karena batas kapasitas 11 desa/kelurahan, kebutuhan minimum yang dipakai 11 ASN. Panel juga menampilkan keterangan bahwa kebutuhan ASN berdasarkan PUS melebihi kapasitas desa/kelurahan dan kecamatan ini menjadi prioritas pengisian.

Tombol **Tampilkan di tabel** memindahkan tampilan Lembar Keputusan ke Rincian kecamatan dan mencari nama kecamatan tersebut. Untuk kecamatan yang perlu verifikasi, panel menampilkan label `Perlu verifikasi · [keterangan verifikasi]`, jumlah ASN tercatat, bagian Data wilayah (PUS dan desa), formasi kosong karena pensiun, serta tombol yang sama; angka kebutuhan, kekurangan, dan hasil simulasi tidak ditampilkan karena `—`. Sumber: `kecamatan.rds` dan hasil `hitung()`.

### 3.3 Lembar Keputusan: kontrol umum

Di bawah peta dan rincian terdapat panel **Lembar Keputusan** dengan:

- **Tampilan**: empat pilihan, yaitu `Rekap kabupaten/kota`, `Rincian kecamatan`, `Asal dan tujuan formasi`, dan `Perlu verifikasi`.
- **Cari wilayah**: pencarian teks tidak peka huruf besar/kecil pada nama provinsi, kabupaten/kota, kecamatan, atau nama asal/tujuan sesuai tampilan.
- **Halaman**: tombol sebelumnya/berikutnya, teks `X baris`, dan indikator halaman. Setiap halaman menampilkan 10 baris tabel; unduhan CSV memuat seluruh baris tersaring, bukan hanya halaman yang terlihat.
- **Unduh CSV**: mengunduh berkas `formasi_[tampilan]_[tahun]_[pus]_[desa]_lingkup[lingkup].csv` dengan pemisah koma, BOM UTF-8, dan nilai kosong ditulis `—`. Kolom tambahan di akhir CSV: `Tahun_akhir`, `Ambang_PUS`, `Ambang_desa`, dan `Lingkup`.
- **Catatan** mengikuti tampilan yang dipilih. Empat formasi yang perlu verifikasi merupakan jumlah untuk seluruh Sulawesi hingga 2031.

### 3.4 Tampilan Rekap kabupaten/kota

![Gambar 13. Tampilan Rekap kabupaten/kota pada Lembar Keputusan: kontrol Tampilan, Cari wilayah, paginasi 81 baris, tombol Unduh CSV, dan tabel sepuluh kolom.](interpretasi-fig/02-lembar-kab.png)

Menampilkan 81 baris kabupaten/kota pada filter seluruh Sulawesi. Kolom berurutan: `Provinsi`, `Kabupaten/kota`, `ASN tercatat`, `Kebutuhan minimum`, `Formasi kosong karena pensiun`, `Formasi tetap di asal`, `Formasi dialihkan`, `Formasi masuk`, `Kekurangan awal`, `Sisa kekurangan`. Semua angka berasal dari `ringkas()` hasil simulasi pada kabupaten/kota; urutan bawaan dari sisa kekurangan terbesar lalu kekurangan awal terbesar.

Sepuluh kabupaten/kota dengan sisa kekurangan terbesar pada pengaturan bawaan:

| Provinsi | Kabupaten/kota | Kekurangan awal | Formasi masuk | Sisa kekurangan | Kebutuhan minimum |
|---|---|---:|---:|---:|---:|
| Sulawesi Tengah | Banggai | 67 | 10 | 57 | 115 |
| Sulawesi Utara | Minahasa | 71 | 25 | 46 | 94 |
| Sulawesi Tenggara | Konawe | 46 | 8 | 38 | 124 |
| Sulawesi Utara | Bolaang Mongondow | 50 | 14 | 36 | 73 |
| Sulawesi Utara | Minahasa Selatan | 41 | 9 | 32 | 66 |
| Sulawesi Utara | Kepulauan Sangihe | 36 | 8 | 28 | 55 |
| Sulawesi Utara | Kepulauan Talaud | 33 | 5 | 28 | 53 |
| Sulawesi Utara | Minahasa Tenggara | 41 | 13 | 28 | 53 |
| Sulawesi Tengah | Parigi Moutong | 28 | 1 | 27 | 103 |
| Gorontalo | Bone Bolango | 26 | 3 | 23 | 60 |

Cara membaca: `Kebutuhan minimum` adalah jumlah kebutuhan minimum seluruh kecamatan dalam kabupaten/kota; `ASN tercatat` adalah jumlah ASN di K/0; `Kekurangan awal` adalah jumlah kekurangan per kecamatan sebelum pengalihan; `Formasi kosong karena pensiun` adalah formasi yang terbuka saat ASN mencapai BUP; `Formasi tetap di asal` dan `Formasi dialihkan` membagi formasi itu; `Formasi masuk` adalah jumlah formasi yang diterima kecamatan di kabupaten/kota tersebut, termasuk dari kecamatan lain di kabupaten/kota yang sama; `Sisa kekurangan` adalah kekurangan awal dikurangi formasi masuk. Rekap ini bekerja pada tingkat kabupaten/kota: bila filter provinsi dipilih, semua kabupaten/kota di provinsi itu tampil; bila filter kabupaten dipilih, tampil satu baris kabupaten itu; filter kecamatan tidak mempersempit rekap ini.

### 3.5 Tampilan Rincian kecamatan

![Gambar 14. Tampilan Rincian kecamatan pada Lembar Keputusan: 1.026 baris, termasuk kolom Verifikasi dan nilai — untuk wilayah yang perlu verifikasi.](interpretasi-fig/02-lembar-kec.png)

Menampilkan seluruh kecamatan pada wilayah terpilih; pada filter seluruh Sulawesi ada 1.026 baris (1.007 kecamatan analisis + 19 kecamatan yang perlu verifikasi). Kolom: `Provinsi`, `Kabupaten/kota`, `Kecamatan`, `ASN tercatat`, `Kebutuhan minimum`, `Formasi kosong karena pensiun`, `Formasi tetap di asal`, `Formasi dialihkan`, `Formasi masuk`, `Kekurangan awal`, `Sisa kekurangan`, dan `Verifikasi` bila ada. Untuk 19 kecamatan yang perlu verifikasi, kolom simulasi ditampilkan `—`; `ASN tercatat` dan `Formasi kosong karena pensiun` tetap mengikuti data K/0 yang tersedia. Urutan bawaan: sisa kekurangan terbesar, lalu kekurangan awal terbesar, lalu nama kecamatan.

Sepuluh kecamatan dengan sisa kekurangan terbesar pada pengaturan bawaan:

| Kabupaten/kota | Kecamatan | Kekurangan awal | Formasi masuk | Sisa kekurangan | Kebutuhan minimum |
|---|---|---:|---:|---:|---:|
| Banggai | Pagimana | 9 | 2 | 7 | 11 |
| Banggai | Bunta | 7 | 2 | 5 | 8 |
| Banggai | Toili | 7 | 2 | 5 | 9 |
| Morowali | Bungku Selatan | 7 | 2 | 5 | 9 |
| Kepulauan Sangihe | Tabukan Utara | 6 | 1 | 5 | 8 |
| Banggai | Nuhon | 4 | 0 | 4 | 7 |
| Banggai Kepulauan | Bulagi Selatan | 5 | 1 | 4 | 7 |
| Donggala | Banawa Selatan | 4 | 0 | 4 | 7 |
| Parigi Moutong | Tinombo Selatan | 4 | 0 | 4 | 7 |
| Sigi | Palolo | 4 | 0 | 4 | 8 |

Cara membaca: baris dengan `Verifikasi` terisi tidak memiliki simulasi. Baris analisis memakai rumus yang sama dengan panel Rincian kecamatan. Ketika filter kecamatan dipilih, tabel hanya memuat kecamatan itu (satu baris) bila kecamatan termasuk 1.026 wilayah yang cocok.

### 3.6 Tampilan Asal dan tujuan formasi

![Gambar 15. Tampilan Asal dan tujuan formasi pada Lembar Keputusan: 223 baris pengalihan formasi menurut kabupaten/kota asal dan tujuan dengan kolom Tahun, asal, tujuan, Formasi, Jalur, dan Koordinasi.](interpretasi-fig/02-lembar-arus.png)

Tampilan ini merangkum pengalihan formasi antarkecamatan menurut tahun, provinsi asal, kabupaten/kota asal, provinsi tujuan, kabupaten/kota tujuan, jalur, dan koordinasi. Kolom: `Tahun`, `Provinsi asal`, `Asal`, `Provinsi tujuan`, `Tujuan`, `Formasi`, `Jalur`, `Koordinasi`. Pada pengaturan bawaan ada 223 baris agregat dengan total 299 formasi. Nilai `Jalur` mengikuti `tahap`: `Satu kabupaten/kota`, `Lintas kabupaten/kota`, atau `Lintas provinsi`; nilai `Koordinasi` mengikuti `pihak` pada tiap tahap: `Pemda dan OPD`, `Perwakilan BKKBN provinsi dan Pemda`, atau `Dua eselon II, koordinasi BKN dan KemenPANRB`.

Ringkasan arus pengalihan bawaan menurut tahun dan jalur:

| Tahun | Satu kabupaten/kota | Lintas kabupaten/kota | Lintas provinsi | Total |
|---|---:|---:|---:|---:|
| 2027 | 61 | 56 | 23 | 140 |
| 2028 | 1 | 6 | 33 | 40 |
| 2029 | 3 | 5 | 28 | 36 |
| 2030 | 10 | 0 | 38 | 48 |
| 2031 | 9 | 5 | 21 | 35 |
| **Total** | **84** | **72** | **143** | **299** |

Cara membaca: satu baris adalah seluruh formasi yang dialihkan dari kabupaten/kota asal ke kabupaten/kota tujuan pada tahun dan jalur tersebut. Bila filter provinsi/kabupaten/kota aktif, daftar mencakup formasi dari atau menuju wilayah terpilih. Tahun 2027 juga memuat catatan BUP hingga 2026. Pengalihan hanya berasal dari kelebihan ASN di atas kebutuhan minimum kecamatan asal; karena itu pengalihan tidak menambah kekurangan di kecamatan asal. Tampilan ini tidak memperlihatkan identitas individu.

### 3.7 Tampilan Perlu verifikasi

![Gambar 16. Tampilan Perlu verifikasi pada Lembar Keputusan: 19 baris kecamatan dengan kolom Keterangan, dipaginasi 10 baris per halaman.](interpretasi-fig/02-lembar-verifikasi.png)

Menampilkan 19 kecamatan yang tidak disimulasikan dengan kolom `Provinsi`, `Kabupaten/kota`, `Kecamatan`, `Keterangan`. Dua kategori: `Belum ada catatan petugas di K/0` (6 kecamatan: Kepulauan Marore, Tatoareng, Essang Selatan, Mandolang, Tompaso, Likupang Timur) dan `Petugas tercatat di >1 kecamatan` (13 kecamatan; daftar lengkap di Lampiran A). Keterangan ini berasal dari kolom `verifikasi` pada `kecamatan.rds`.

> Catatan penting: ketiadaan catatan petugas di K/0 bukan bukti tidak ada PKB atau tidak ada layanan. Semua desa/kelurahan diyakini memiliki PKB; yang belum ada adalah record ber-NIP valid di ekstrak K/0. Tiga belas kecamatan lain yang tercatat lintas kecamatan tetap memiliki petugas, tetapi penugasannya perlu dikonfirmasi sebelum dihitung dalam satu kecamatan.

Empat formasi kosong karena pensiun yang perlu verifikasi berada di luar simulasi. Angka ini berasal dari `profil$periksa` pada data K/0. Menu Desa dan Petugas mencatat 740 formasi kosong karena pensiun hingga 2031, terdiri atas 736 formasi dalam simulasi dan 4 yang perlu verifikasi.

## 4. Menu Desa dan Petugas

Menu ini berfokus pada desa dan petugas, mengikuti filter wilayah hingga kecamatan.

![Gambar 17. Empat kartu indikator Desa dan Petugas: desa yang hanya dibina Non-ASN, kecamatan dengan data penugasan desa, kecamatan yang perlu verifikasi, dan formasi yang perlu verifikasi.](interpretasi-fig/03-pengaman-angka.png)

Empat kartu di bagian atas adalah:

| Kartu | Nilai bawaan | Subjudul | Cara membaca / sumber |
|---|---:|---|---|
| Desa yang hanya dibina Non-ASN | 364 | 76.591 PUS · Juni 2026 · 821 kecamatan | Jumlah desa yang seluruh pembinanya Non-ASN pada kecamatan dengan data penugasan terukur Juni 2026. Sumber TAPIS `38_cakupan_821.csv`. |
| Kecamatan dengan data penugasan desa | 821 | dari 1.026 kecamatan terpilih | Jumlah kecamatan yang memiliki data penugasan desa Juni 2026. |
| Kecamatan yang perlu verifikasi | 19 | Di luar simulasi · K/0 | Kecamatan yang data K/0 atau penugasannya perlu verifikasi. |
| Formasi yang perlu verifikasi | 4 | dari 740 formasi kosong karena pensiun · hingga 2031 | Formasi kosong karena pensiun yang terkait kecamatan yang perlu verifikasi dan dikeluarkan dari simulasi. |

### 4.1 Grafik dan tabel Desa yang memerlukan petugas pengganti

![Gambar 18. Grafik Desa yang memerlukan petugas pengganti untuk periode 2027, 2027–2029, dan 2027–2031, beserta tabel Hingga/Desa/PUS dan keterangan cakupan desa tertaut.](interpretasi-fig/03-pengaman-desa.png)

Grafik batang horizontal menampilkan jumlah desa yang seluruh petugasnya yang tertaut mencapai BUP dalam periode tertentu. Data berasal dari TAPIS PKB (`04_kabupaten.csv`, mode jenjang, pct 90, arah TAPIS, kebijakan lintas, cakupan semua). Nilai bawaan:

| Periode tampilan | Tahun acuan | Desa | PUS |
|---|---:|---:|---:|
| 2027 | 2027 | 225 | 94.712 |
| 2027–2029 | 2029 | 715 | 270.333 |
| 2027–2031 | 2031 | 1.163 | 423.699 |

Cara membaca: batang makin panjang berarti makin banyak desa yang memerlukan petugas pengganti pada periode itu. Sebuah desa dihitung bila semua petugas yang tertaut memiliki BUP pada 2027–2031 dan BUP terakhirnya paling lambat tahun acuan; desa dengan petugas yang BUP di luar rentang tersebut tidak masuk hitungan. Tabel di bawah grafik memuat kolom `Hingga`, `Desa`, `PUS`. Keterangan cakupan menyebut `9.951 dari 10.580 desa tertaut pasti · PUS November 2026`: 623 desa belum tertaut ke catatan pembinaan dan 6 kode desa bernama ambigu; ini antrean verifikasi, bukan bukti tidak ada petugas. Grafik mengikuti filter wilayah.

### 4.2 Grafik Pensiun menurut jenjang jabatan

![Gambar 19. Grafik batang bertumpuk pensiun menurut tujuh jenjang jabatan, memisahkan BUP hingga 2026 dan 2027–2031 beserta total 740 formasi.](interpretasi-fig/03-pengaman-jenjang.png)

Grafik batang bertumpuk menampilkan jumlah formasi kosong karena pensiun hingga 2031 menurut tujuh jenjang jabatan. Warna abu-abu adalah BUP hingga 2026 (146 formasi) dan warna biru adalah 2027–2031 (594 formasi); total keduanya 740 formasi. Nilai bawaan:

| Jenjang | Hingga 2026 | 2027–2031 | Total |
|---|---:|---:|---:|
| PLKB (PNS) | 35 | 153 | 188 |
| PKB Terampil | 23 | 121 | 144 |
| PKB Madya | 31 | 111 | 142 |
| PKB Pertama | 10 | 88 | 98 |
| PKB Muda | 14 | 55 | 69 |
| PKB Penyelia | 25 | 32 | 57 |
| PKB Mahir | 8 | 34 | 42 |
| **Total** | **146** | **594** | **740** |

Cara membaca: batang yang lebih panjang menunjukkan jumlah formasi lebih banyak; bagian abu-abu menunjukkan BUP yang sudah lewat atau terjadi hingga 2026 dan perlu konfirmasi. BUP mengikuti jenjang: Ahli Madya 60 tahun, Ahli Utama 65 tahun, dan jenjang lainnya 58 tahun. Total 740 mencakup 4 formasi yang perlu verifikasi; simulasi memakai 736 formasi dari 1.007 kecamatan analisis. Di bawah grafik, legenda menampilkan total `Hingga 2026 · 146` dan `2027–2031 · 594`, serta keterangan `[wilayah] · 740 formasi kosong karena pensiun hingga 2031`. Bila satu kecamatan dipilih dan memiliki petugas lintas kecamatan, muncul catatan bahwa rekap kabupaten menghitung setiap petugas satu kali.

### 4.3 Panel Pelatihan dan perlengkapan petugas

![Gambar 20. Tabel Pelatihan dan perlengkapan petugas: enam indikator tentang KIP/Konseling, kolom pelatihan kosong, sepeda motor, dan Android dengan Jumlah, Total petugas, serta Persentase.](interpretasi-fig/03-pengaman-alat.png)

Tabel memuat enam indikator dari kolom pelatihan dan perlengkapan pada K/0 23 Desember 2026. Nilai bawaan seluruh Sulawesi (5.430 petugas, 1.645 Non-ASN):

| Indikator | Jumlah | Total petugas | Persentase |
|---|---:|---:|---:|
| KIP/Konseling belum tercatat | 3.772 | 5.430 | 69,5% |
| Kolom pelatihan kosong | 1.315 | 5.430 | 24,2% |
| Sepeda motor · Non-ASN | 157 | 1.645 | 9,5% |
| Android · Non-ASN | 45 | 1.645 | 2,7% |
| Sepeda motor · seluruh petugas | 2.110 | 5.430 | 38,9% |
| Android · seluruh petugas | 1.275 | 5.430 | 23,5% |

Cara membaca: `Persentase` adalah `Jumlah / Total petugas × 100%`. `KIP/Konseling belum tercatat` berarti kolom Pelatihan Teknis tidak memuat KIP/Konseling; ini tidak membuktikan petugas belum pernah mengikuti pelatihan karena kolom bisa kosong atau ditulis dengan istilah lain. `Kolom pelatihan kosong` menghitung kolom yang benar-benar kosong. Baris sepeda motor dan Android untuk Non-ASN memakai penyebut 1.645; baris seluruh petugas memakai 5.430. Bila wilayah terpilih tidak memiliki Non-ASN, persentase Non-ASN ditampilkan `—` dengan catatan penyebut nol. Sumber: `profil` pada `konteks.rds` yang dibentuk dari `basis.rds` dan kolom `Android` pada berkas K/0.

### 4.4 Panel Data yang perlu verifikasi

![Gambar 21. Tabel Data yang perlu verifikasi: lima temuan verifikasi kualitas data beserta jumlah dan satuannya.](interpretasi-fig/03-pengaman-cek.png)

Tabel ini merangkum antrean verifikasi kualitas data:

| Temuan | Jumlah | Satuan |
|---|---:|---|
| BUP hingga 2026 | 146 | ASN |
| Penugasan lintas kecamatan | 7 | petugas |
| Belum ada catatan petugas di K/0 | 6 | kecamatan |
| Desa yang belum terhubung ke catatan pembinaan | 623 | desa |
| Data penugasan desa belum lengkap | 197 | kecamatan |

Cara membaca: satu kasus dapat masuk lebih dari satu kategori, jadi jumlah kolom tidak selalu saling eksklusif. `BUP hingga 2026` adalah 146 formasi yang perlu dikonfirmasi karena sudah melewati atau mencapai BUP pada gelombang pertama. `Penugasan lintas kecamatan` adalah 7 petugas yang tercatat di lebih dari satu kecamatan. `Belum ada catatan petugas di K/0` adalah 6 kecamatan tanpa record petugas; `Desa yang belum terhubung` adalah 623 nama desa yang belum tertaut ke catatan pembinaan; `Data penugasan desa belum lengkap` adalah 197 kecamatan yang memiliki desa belum tertaut atau nama ambigu. Catatan sumber: `Sulawesi · SIGA K/0 · 23 Desember 2026`; verifikasi status ASN, kontrak PPPK, dan BUP dilakukan melalui SIASN.

## 5. Menu Layanan dan Data

Menu ini menggabungkan empat kartu layanan, Peta Jabatan dan CPNS, domisili, kategori CPNS, capaian KB menurut domisili, dan grafik KB baru menurut beban petugas. Sebagian data mengikuti filter hingga kecamatan; beberapa tabel hanya tersedia sampai provinsi karena sumbernya memang tingkat provinsi.

### 5.1 Empat kartu layanan

![Gambar 22. Empat kartu layanan Layanan dan Data: pasangan usia subur, penggunaan KB modern, KB baru, dan KB pascapersalinan.](interpretasi-fig/04-analisis-angka.png)

| Kartu | Nilai bawaan | Subjudul | Arti dan sumber |
|---|---:|---|---|
| Pasangan usia subur (PUS) | 2.788.194 | 1.026 kecamatan · Nov 2026 | Jumlah PUS seluruh kecamatan. Sumber `kecamatan.rds` kolom `pus`. |
| Penggunaan KB modern | 66,45% | dari PUS · Nov 2026 | `sum(modern) / sum(pus) × 100`; 1.852.754 modern dari 2.788.194 PUS. Sumber kolom `modern`. |
| KB baru | 426.185 | fasilitas kesehatan · Jan–Nov 2026 | Jumlah peserta KB baru menurut lokasi fasilitas kesehatan. Nilai nol tidak membuktikan tidak ada layanan. Sumber kolom `baru`. |
| KB pascapersalinan | 206.544 | fasilitas kesehatan · Jan–Nov 2026 | Jumlah KB pascapersalinan menurut lokasi fasilitas kesehatan. Rujukan rumah sakit dapat melintasi wilayah asal peserta. Sumber kolom `kbpp`. |

### 5.2 Tabel Peta Jabatan dan CPNS 2026

![Gambar 23. Tabel Peta Jabatan dan CPNS 2026 per provinsi dengan baris Total Sulawesi serta catatan bahwa CPNS belum diperhitungkan sebagai pengurang.](interpretasi-fig/04-analisis-formasi.png)

Tabel membandingkan formasi terisi dan kebutuhan menurut Peta Jabatan 2026 dengan formasi CPNS 2026 untuk jabatan PKB/PLKB. Nilai bawaan:

| Provinsi | Terisi | Kebutuhan | Kekurangan menurut Peta Jabatan | CPNS PKB/PLKB |
|---|---:|---:|---:|---:|
| Gorontalo | 185 | 422 | 237 | 14 |
| Sulawesi Barat | 411 | 648 | 237 | 0 |
| Sulawesi Selatan | 1.364 | 2.190 | 826 | 0 |
| Sulawesi Tengah | 496 | 1.163 | 667 | 14 |
| Sulawesi Tenggara | 666 | 909 | 243 | 0 |
| Sulawesi Utara | 220 | 598 | 378 | 70 |
| **Total Sulawesi** | **3.342** | **5.930** | **2.588** | **98** |

Cara membaca: `Terisi` adalah jabatan terisi menurut Peta Jabatan 2026 (203/KEP/B2/2026); `Kebutuhan` adalah kebutuhan jabatan; `Kekurangan menurut Peta Jabatan` adalah `Kebutuhan - Terisi`; `CPNS PKB/PLKB` adalah formasi CPNS 2026 yang termasuk jabatan PKB/PLKB menurut lokasi provinsi/unit kerja pada SSCASN per 28 Desember 2026. Sumber: `tabel/cpns2026_sulawesi.csv` dan `data_olah/cpns2026/spf_kemendukbangga_2026.csv`. Tabel menampilkan baris total bila lebih dari satu provinsi. Catatan penting: angka Peta Jabatan belum direkonsiliasi dengan 3.773 ASN pada K/0, dan formasi CPNS 2026 belum diperhitungkan sebagai pengurang kekurangan Peta Jabatan. Karena itu angka 2.588 tidak sama dengan sisa kekurangan simulasi 715; keduanya memiliki sumber dan definisi berbeda.

### 5.3 Grafik Domisili dan wilayah tugas

![Gambar 24. Grafik Domisili dan wilayah tugas: lima kelas kesesuaian alamat K/0 dengan wilayah tugas dan persentasenya, disertai keterangan cakupan 5.390 petugas.](interpretasi-fig/04-analisis-domisili.png)

Grafik batang horizontal menampilkan persentase petugas menurut kesesuaian alamat K/0 dengan wilayah tugasnya. Lima kelas dan nilai bawaan (5.390 petugas di 1.007 kecamatan analisis):

| Kelas | Jumlah petugas | Persentase |
|---|---:|---:|
| Desa binaan (alamat di desa binaan) | 1.714 | 31,8% |
| Beda desa, satu kecamatan | 1.553 | 28,8% |
| Beda kecamatan, satu kabupaten/kota | 1.646 | 30,5% |
| Beda kabupaten/kota | 456 | 8,5% |
| Beda provinsi | 21 | 0,4% |
| **Total** | **5.390** | **100,0%** |

Cara membaca: makin ke kanan batangnya, makin tinggi persentase petugas pada kelas itu. 60,6% petugas bekerja di kecamatan yang sama dengan alamatnya (desa binaan + beda desa satu kecamatan), 91,1% di kabupaten/kota yang sama, dan 99,6% di provinsi yang sama. Keterangan di bawah grafik berbunyi `Sulawesi · 5.390 petugas · 1.007 kecamatan · K/0 Desember 2026` pada bawaan; bila filter dipilih, angka mengikuti wilayah dan bila wilayah tidak tercakup muncul keterangan `Wilayah tidak tercakup dalam analisis domisili K/0 Desember 2026`. Sumber: `tabel/domisili_kelas_kecamatan.csv` dan `domisili_sebaran.csv` yang dibuat `skrip/03_domisili.R` dari alamat K/0 dan wilayah binaan. Alamat adalah proksi domisili, bukan bukti perjalanan harian.

### 5.4 Tabel Formasi CPNS menurut kategori

![Gambar 25. Tabel Formasi CPNS menurut kategori: jabatan PKB/PLKB dan jabatan lain dengan kolom Umum, Disabilitas, Lulusan terbaik, Papua, serta Total.](interpretasi-fig/04-analisis-cpns.png)

Tabel ini merinci 121 formasi CPNS 2026 di Sulawesi menurut jabatan dan jenis formasi. Nilai bawaan:

| Jabatan | Umum | Disabilitas | Lulusan terbaik | Papua | Total |
|---|---:|---:|---:|---:|---:|
| PKB Ahli Pertama | 46 | 0 | 5 | 0 | 51 |
| PLKB Terampil | 47 | 0 | 0 | 0 | 47 |
| **Total PKB/PLKB** | **93** | **0** | **5** | **0** | **98** |
| Jabatan lain (non-PKB/PLKB) | 22 | 1 | 0 | 0 | 23 |
| **Total CPNS 2026** | **115** | **1** | **5** | **0** | **121** |

Cara membaca: setiap sel adalah jumlah formasi; baris `Total PKB/PLKB` menjumlahkan dua jabatan utama; baris `Total CPNS 2026` mencakup jabatan lain. Sumber: SSCASN Kemendukbangga/BKKBN per 28 Desember 2026 di `data_olah/cpns2026/spf_kemendukbangga_2026.csv`; pengelompokan dilakukan `skrip/08_siapkan_data_shiny.R`. Lokasi SSCASN baru tersedia hingga provinsi/unit kerja, sehingga bila filter kabupaten/kota atau kecamatan dipilih, tabel tetap menampilkan cakupan provinsi dan memberi catatan bahwa rincian kabupaten/kota dan kecamatan belum tersedia. Angka 98 formasi PKB/PLKB Sulawesi juga tampil di tabel Peta Jabatan.

### 5.5 Panel Domisili dan capaian KB

![Gambar 26. Panel Domisili dan capaian KB dengan tabel ringkasan wilayah dan bagian Model hubungan domisili dan capaian KB yang sudah dibuka.](interpretasi-fig/04-analisis-capaian.png){width=86%}

Bagian pertama panel adalah ringkasan wilayah untuk kecamatan yang tercakup analisis domisili (1.007 dari 1.026 kecamatan pada bawaan). Nilai bawaan dihitung dari rata-rata terboboti PUS:

| Indikator | Nilai | Rumus / sumber |
|---|---:|---|
| ASN beralamat di kecamatan tugas | 55,78% | `sum(local_asn × asn) / sum(asn) × 100` dari 1.007 kecamatan |
| KB baru per 1.000 PUS | 153,44 | `weighted.mean(kb, pus)`; `kb` = 1.000 × KB baru / PUS per kecamatan |
| Penggunaan KB modern | 66,47% | `weighted.mean(mc, pus)`; `mc` = 100 × modern / PUS |
| Kebutuhan KB yang belum terpenuhi | 5,41% | `weighted.mean(un, pus)`; `un` = 100 × unmet / PUS |
| KB pascapersalinan di luar rumah sakit per 1.000 PUS | 64,39 | `weighted.mean(ppn, pus)`; `ppn` = 1.000 × (KB pascapersalinan − KB pascapersalinan RS) / PUS |

Perbedaan kecil dengan kartu atas wajar: kartu atas memakai seluruh 1.026 kecamatan, sedangkan ringkasan ini memakai 1.007 kecamatan yang masuk analisis domisili. Keterangan batas: `Cakupan ringkasan wilayah · 1.007 dari 1.026 kecamatan terpilih dengan analisis domisili.` Bila wilayah tidak masuk cakupan, panel menampilkan pesan bahwa wilayah tidak tercakup.

Bagian yang dapat dibuka **Model hubungan domisili dan capaian KB · Sulawesi** berisi tabel regresi OLS dengan efek tetap kabupaten/kota dan galat baku klaster kabupaten/kota (858 kecamatan dengan minimal dua ASN; 80 klaster kabupaten/kota). Koefisien menunjukkan perubahan capaian untuk kenaikan 10 poin persentase ASN yang beralamat di kecamatan tugas:

| Indikator | Koefisien per +10 poin | IK 95% |
|---|---:|---|
| KB baru per 1.000 PUS | −1,85 | −3,31 s.d. −0,39 |
| Penggunaan KB modern | −0,07 | −0,19 s.d. 0,04 |
| Kebutuhan KB yang belum terpenuhi | 0,03 | −0,02 s.d. 0,08 |
| KB pascapersalinan di luar rumah sakit per 1.000 PUS | −0,37 | −1,34 s.d. 0,60 |

Cara membaca: untuk KB baru, koefisien negatif signifikan secara statistik (p=0,013 pada model sumber): kecamatan dengan persentase ASN yang beralamat di kecamatan tugas lebih tinggi cenderung memiliki KB baru lebih rendah 1,85 per 1.000 PUS per kenaikan 10 poin persentase. Untuk tiga indikator lain, interval kepercayaan mencakup nol sehingga hubungannya tidak dapat disimpulkan dari model ini. Ini adalah asosiasi antarkecamatan, bukan sebab-akibat, dan tidak dipakai untuk alokasi formasi. Sumber: `tabel/domisili_model.csv` dan `skrip/03_domisili.R`; variabel kontrol mencakup PUS, desa, fasilitas kesehatan, RS, persentase Non-ASN, beban ASN, serta nilai Januari untuk penggunaan KB modern/unmet.

### 5.6 Grafik KB baru menurut beban petugas

![Gambar 27. KB baru menurut beban petugas. Tujuh batang menunjukkan jumlah peserta KB baru per 1.000 PUS menurut jumlah desa/kelurahan per FTE.](interpretasi-fig/04-analisis-beban.png)

Panel berjudul **KB baru menurut beban petugas** menampilkan tujuh kelompok desa/kelurahan per FTE dari olahan AGV. FTE berarti satu petugas penuh waktu; petugas yang membagi waktu di beberapa desa dihitung sesuai porsi tugasnya. Nilai bawaan (1.026 kecamatan):

| Kelompok desa per FTE | Jumlah kecamatan | KB baru Jan–Nov 2026 | PUS Nov 2026 | KB baru per 1.000 PUS | Zona |
|---|---:|---:|---:|---:|---|
| Belum ada catatan petugas di K/0 | 6 | 557 | 7.099 | 78,5 | Kritis (merah) |
| ≤1 desa | 168 | 84.554 | 554.503 | 152,5 | Jenuh (abu-abu) |
| 1–2 desa | 340 | 176.788 | 1.067.293 | 165,6 | Optimal (hijau) |
| 2–3 desa | 214 | 93.756 | 553.375 | 169,4 | Optimal (hijau) |
| 3–4 desa | 100 | 29.195 | 222.136 | 131,4 | Kritis (merah) |
| 4–6 desa | 76 | 17.618 | 152.325 | 115,7 | Kritis (merah) |
| >6 desa | 122 | 23.717 | 231.463 | 102,5 | Kritis (merah) |
| **Total** | **1.026** | **426.185** | **2.788.194** | **152,9** | — |

Semakin panjang batang, semakin banyak peserta KB baru per 1.000 PUS. Zona Optimal berwarna hijau, Jenuh abu-abu, dan Kritis merah. Label 1–2 desa berarti lebih dari 1 hingga 2 desa per FTE. Kelompok **Belum ada catatan petugas di K/0** berarti catatan petugas tidak tersedia dalam data yang digunakan. Keberadaan petugas di wilayah itu perlu verifikasi.

Di seluruh Sulawesi, kelompok dengan beban lebih dari 6 desa per FTE mencatat 102,5 peserta KB baru per 1.000 PUS. Kelompok dengan beban lebih dari 2 hingga 3 desa per FTE mencatat 169,4. Angka kelompok pertama lebih rendah **39,5%**, dihitung dengan `(169,4 − 102,5) ÷ 169,4 × 100%`. Grafik mengikuti filter wilayah. Perbandingan 39,5% tetap mengacu pada seluruh Sulawesi.

Analisis AGV menilai batas beban ketika penambahan petugas tidak lagi meningkatkan layanan. Di wilayah yang kekurangan petugas, tambahan 1 FTE per 1.000 PUS berkaitan dengan kenaikan KB baru sebesar 27,9 dan penggunaan metode kontrasepsi jangka panjang (MKJP) sebesar 2,1 poin (p=0,037). Untuk Sulawesi, analisis AGV menyarankan batas 3 desa dan 667–800 PUS per petugas serta tidak menambah formasi di 106 kecamatan yang sudah kelebihan petugas. Sumber data terdapat di `ide-03-komposisi-pkb (AGV)/output/tabel/11_master_kecamatan_analisis_nonpii.csv` dan `08_ambang_beban_desa_per_petugas_kecamatan.csv`, direkonsiliasi di `skrip/08_siapkan_data_shiny.R`. Angka layanan mengikuti lokasi fasilitas kesehatan.

## 6. Menu Non-ASN

Menu **Non-ASN** membandingkan capaian layanan menurut komposisi petugas, usia, pendidikan, dan pelatihan. Tabel wilayah juga menunjukkan desa yang hanya dibina Non-ASN. Data ini mendukung usulan prioritas PPPK dan tidak mengurangi kebutuhan formasi ASN.

### 6.1 Kartu indikator dan catatan

![Gambar 28. Empat kartu indikator menu Non-ASN: jumlah Non-ASN, median usia, pendidikan D3 ke atas, dan KIP/Konseling beserta pembanding ASN.](interpretasi-fig/05-nonasn-angka.png)

Empat kartu indikator pada pengaturan bawaan seluruh Sulawesi:

| Indikator | Non-ASN | Pembanding ASN |
|---|---:|---|
| Jumlah | 1.645 | 3.773 ASN (serta 12 petugas tanpa status) |
| Median usia Non-ASN | 34,1 tahun (n=1.582) | 43,6 tahun (n=3.764) |
| Pendidikan D3 ke atas | 60,5% (995 orang) | 74,6% (2.816 orang) |
| KIP/Konseling | 9,4% (154 orang) | 39,7% (1.499 orang) |

Cara membaca: kartu mengikuti filter wilayah. Total 5.430 petugas K/0 mencakup 3.773 ASN, 1.645 Non-ASN, dan 12 catatan tanpa status; persentase Non-ASN dihitung terhadap seluruh 5.430 petugas. Usia dihitung pada 23 Desember 2026; usia di bawah 20 tahun dan tanggal lahir pengganti tahun 2007 yang berulang dikecualikan (63 Non-ASN dan 9 ASN). Aplikasi hanya menyimpan sebaran usia teragregasi; tanggal lahir tidak disimpan pada `konteks.rds`. Pendidikan D3 ke atas mencakup D3, D4/S1, dan S2; 995 dari 1.645 Non-ASN (60,5%) berada pada kelompok ini. KIP/Konseling adalah catatan pelatihan teknis pada K/0. Bila wilayah tidak memiliki catatan Non-ASN, kartu menampilkan `—` dengan keterangan.

Kotak catatan di bawah kartu menyatakan: **Non-ASN sebagai kandidat prioritas PPPK**, yaitu 30,3% dari 5.430 petugas K/0 (1.645 orang), median usia 34,1 tahun, 60,5% berpendidikan D3 ke atas (995 orang), tetapi baru 9,4% yang tercatat KIP/Konseling. Bila cakupan TAPIS tersedia, kotak menyebutkan 364 desa yang hanya dibina Non-ASN (76.591 PUS pada Juni 2026). Kotak itu menegaskan bahwa **angka ini bukan pengurang kebutuhan formasi ASN**; data ditampilkan sebagai dasar usulan prioritas PPPK.

### 6.2 Capaian layanan menurut komposisi petugas

![Gambar 29. Panel Capaian layanan menurut komposisi petugas: perbandingan Non-ASN dominan dan ASN dominan untuk KB pascapersalinan, KB baru, peserta KB aktif, penggunaan KB modern, MKJP, dan kebutuhan KB yang belum terpenuhi.](interpretasi-fig/05-nonasn-capaian.png)

Panel **Capaian layanan menurut komposisi petugas** membandingkan kecamatan berdasarkan komposisi FTE pada olahan AGV (1.026 kecamatan). Kecamatan dikelompokkan menjadi **Non-ASN dominan** bila FTE Non-ASN lebih besar daripada FTE ASN, **ASN dominan** bila FTE ASN lebih besar, dan **seimbang** bila sama besar; kelompok seimbang tidak disertakan dalam batang. Pada pengaturan bawaan terdapat 163 kecamatan Non-ASN dominan (FTE Non-ASN 1.096; FTE ASN 517,5), 783 kecamatan ASN dominan (FTE ASN 3.045,5; FTE Non-ASN 351), dan 80 kecamatan seimbang. FTE Non-ASN olahan AGV berjumlah 1.657 karena mencakup 12 PLKB tanpa label status.

| Indikator | Non-ASN dominan | ASN dominan |
|---|---:|---:|
| KB pascapersalinan per 1.000 PUS | 75,3 | 73,4 |
| KB baru per 1.000 PUS | 137,3 | 155,9 |
| Peserta KB aktif per 100 PUS | 65,0 | 67,1 |
| Penggunaan KB modern | 64,8% | 66,7% |
| MKJP per 100 PUS | 17,7 | 20,6 |
| Kebutuhan KB yang belum terpenuhi | 5,6% | 5,4% |

Cara membaca: semua indikator berbobot PUS dan dihitung dari jumlah pada wilayah filter:
`KB pascapersalinan per 1.000 PUS = 1.000 × ΣKB pascapersalinan / ΣPUS`; `KB baru per 1.000 PUS = 1.000 × ΣKB baru / ΣPUS`; `Peserta KB aktif per 100 PUS = 100 × ΣPA / ΣPUS`; `penggunaan KB modern = 100 × ΣPA Modern / ΣPUS`; `MKJP per 100 PUS = 100 × ΣMKJP / ΣPUS`; `Kebutuhan KB yang belum terpenuhi = 100 × ΣUnmet / ΣPUS`. Panjang batang setiap indikator diskalakan terhadap nilai terbesar pasangannya, sehingga perbandingan antarbaris tidak memakai satu sumbu absolut. Nilai bawaan seluruh Sulawesi menunjukkan perbedaan kecil: KB pascapersalinan sedikit lebih tinggi pada kecamatan Non-ASN dominan, sedangkan KB baru, peserta KB aktif, penggunaan KB modern, dan MKJP lebih rendah serta kebutuhan KB yang belum terpenuhi sedikit lebih tinggi. Capaian layanan dicatat menurut lokasi fasilitas kesehatan dan merupakan agregat kecamatan/fasilitas kesehatan, **bukan kinerja per petugas dan tidak menunjukkan sebab-akibat**; perbedaan juga dapat dipengaruhi fasilitas, beban kerja, dan provinsi. Regresi AGV pada 1.007 kecamatan tidak menemukan hubungan signifikan proporsi FTE Non-ASN dengan penggunaan KB modern (p=0,434), KB pascapersalinan (p=0,564), maupun kebutuhan KB yang belum terpenuhi (p=0,678), tetapi menemukan asosiasi negatif dengan perubahan penggunaan KB modern Januari–November (p=0,013) dan KB baru (p=0,060). Sumber: `11_master_kecamatan_analisis_nonpii.csv` yang diringkas menjadi `capaian_kec` pada `konteks.rds`.

### 6.3 Usia petugas Non-ASN dan ASN

![Gambar 30. Panel Usia petugas: sebaran persentase lima kelompok usia Non-ASN dan ASN.](interpretasi-fig/05-nonasn-usia.png)

Panel **Usia petugas Non-ASN dan ASN** menampilkan persentase petugas dalam lima kelompok usia pada filter wilayah. Nilai bawaan seluruh Sulawesi:

| Kelompok usia | Non-ASN | ASN |
|---|---:|---:|
| <25 tahun | 5,9% (93) | 0,3% (10) |
| 25–34 tahun | 48,7% (771) | 20,3% (763) |
| 35–44 tahun | 32,6% (515) | 35,3% (1.329) |
| 45–54 tahun | 10,5% (166) | 30,2% (1.135) |
| 55 tahun ke atas | 2,3% (37) | 14,0% (527) |

Cara membaca: usia dihitung per 23 Desember 2026 dari tanggal lahir K/0. Usia di bawah 20 tahun dan tanggal lahir pengganti tahun 2007 yang berulang dikecualikan (63 Non-ASN dan 9 ASN), sehingga dasar persentase adalah 1.582 Non-ASN dan 3.764 ASN. Median usia Non-ASN 34,1 tahun (kuartil 29,6–39,6) dibanding ASN 43,6 tahun (36,2–51,1); persentase petugas di bawah 35 tahun 54,6% berbanding 20,5%. Usia disimpan sebagai sebaran teragregasi per wilayah dan status pada `sdm_usia`; tanggal lahir tidak disimpan.

### 6.4 Pendidikan dan pelatihan Non-ASN dan ASN

![Gambar 31. Panel Pendidikan dan pelatihan Non-ASN dan ASN: perbandingan pendidikan D3 ke atas, program studi kesehatan, KIP/Konseling, pelatihan fungsional, dan KIE.](interpretasi-fig/05-nonasn-keahlian.png)

Panel **Pendidikan dan pelatihan Non-ASN dan ASN** membandingkan lima indikator pendidikan dan pelatihan sebagai persentase terhadap seluruh Non-ASN atau ASN pada filter wilayah. Nilai bawaan seluruh Sulawesi:

| Indikator | Non-ASN | ASN |
|---|---:|---:|
| Pendidikan D3 ke atas | 60,5% (995) | 74,6% (2.816) |
| Program studi kesehatan | 17,3% (285) | 23,3% (878) |
| KIP/Konseling | 9,4% (154) | 39,7% (1.499) |
| Pelatihan fungsional | 22,5% (370) | 74,4% (2.806) |
| KIE | 18,4% (302) | 48,8% (1.842) |

Cara membaca: pendidikan D3 ke atas mencakup D3, D4/S1, dan S2. Program studi kesehatan mencakup Bidan, Perawat, dan Kesehatan Masyarakat. Pelatihan fungsional berarti kolom Pelatihan Fungsional K/0 terisi; KIP/Konseling dan KIE berasal dari kolom Pelatihan Teknis. Rata-rata desa binaan Non-ASN 1,3 berbanding 2,5 pada ASN. Non-ASN lebih muda dan sebagian besar berpendidikan D3 ke atas, tetapi pangsa pelatihan teknis, pelatihan fungsional, dan program studi kesehatan lebih rendah daripada ASN; ini menjadi dasar kebutuhan pelatihan dan seleksi PPPK, bukan pengurang formasi ASN. Sumber: `sdm` dan `sdm_usia` pada `konteks.rds` yang dibentuk dari K/0.

### 6.5 Non-ASN menurut wilayah

![Gambar 32. Tabel Non-ASN menurut wilayah tingkat provinsi: kolom Wilayah, Non-ASN, Total petugas, Persentase Non-ASN, Desa yang hanya dibina Non-ASN, PUS di desa tersebut, Sepeda motor Non-ASN, dan Android Non-ASN, dengan kotak Cari.](interpretasi-fig/05-nonasn-tabel.png)

Panel **Non-ASN menurut wilayah** memiliki pilihan **Tingkat wilayah** di kanan atas panel: **Provinsi** (bawaan), **Kabupaten/kota**, dan **Kecamatan**. Kolom yang ditampilkan: `Wilayah`, `Non-ASN`, `Total petugas`, `Persentase Non-ASN`, `Desa yang hanya dibina Non-ASN`, `PUS di desa tersebut`, `Sepeda motor Non-ASN`, dan `Android Non-ASN`. Baris diurutkan dari Non-ASN terbanyak; tabel dapat dicari, diurutkan dengan klik judul kolom, dan dipaginasi bila lebih dari 10 baris. Nilai bawaan tingkat provinsi:

| Wilayah | Non-ASN | Total petugas | Persentase Non-ASN | Desa yang hanya dibina Non-ASN | PUS di desa tersebut | Sepeda motor Non-ASN | Android Non-ASN |
|---|---:|---:|---:|---:|---:|---:|---:|
| Sulawesi Tenggara | 839 | 1.646 | 51,0% | 119 | 21.352 | 61 | 8 |
| Sulawesi Selatan | 371 | 1.939 | 19,1% | 36 | 15.420 | 53 | 27 |
| Sulawesi Tengah | 334 | 913 | 36,6% | 162 | 32.135 | 32 | 7 |
| Sulawesi Utara | 85 | 324 | 26,2% | 41 | 5.173 | 11 | 3 |
| Gorontalo | 15 | 201 | 7,5% | 4 | 1.111 | 0 | 0 |
| Sulawesi Barat | 1 | 407 | 0,2% | 2 | 1.400 | 0 | 0 |
| **Total** | **1.645** | **5.430** | **30,3%** | **364** | **76.591** | **157** | **45** |

Cara membaca: kolom Non-ASN, total petugas, sepeda motor, dan Android berasal dari K/0 23 Desember 2026; kolom desa yang hanya dibina Non-ASN dan PUS berasal dari cakupan 821 kecamatan Juni 2026. Tanda `—` berarti data penugasan desa belum tersedia untuk wilayah itu; sel 0 berarti wilayah tercakup data tetapi tidak memiliki desa atau petugas dengan kondisi tersebut. Tabel mengikuti filter wilayah dan Tingkat wilayah. Tabel tingkat kecamatan memuat 1.020 kecamatan K/0; petugas lintas kecamatan dapat dihitung pada lebih dari satu kecamatan binaan. Kartu dan grafik usia/pendidikan dan pelatihan memakai baris rekap kabupaten/provinsi tanpa penggandaan.

> Batas tafsir: menu Non-ASN adalah data agregat wilayah untuk membandingkan capaian, usia, pendidikan, dan pelatihan serta dasar usulan prioritas PPPK. Perbandingan capaian bersifat deskriptif tingkat kecamatan dan bukan kinerja per petugas. Menu ini tidak menetapkan prioritas individu, tidak mengubah perhitungan formasi, dan bukan pengurang kebutuhan formasi ASN. Penetapan prioritas PPPK tetap memerlukan verifikasi status, masa kerja, kinerja, dan ketentuan pengadaan PPPK.

## 7. Sumber data, transformasi, dan reproduksi

### 7.1 Sumber utama

| Sumber | Berkas / periode | Dipakai untuk |
|---|---|---|
| SIGA K/0 | File K/0 23 Desember 2026; 5.430 catatan petugas: 3.773 ASN, 1.645 Non-ASN, 12 tanpa status | Komposisi, ASN, Non-ASN, BUP, penugasan desa, pelatihan, perlengkapan, verifikasi |
| Data layanan KB | Januari–November 2026; 1.026 kecamatan | PUS, KB modern, KB baru, KB pascapersalinan, unmet, fasilitas kesehatan |
| TAPIS PKB | `04_kabupaten.csv`, `38_cakupan_821.csv` | Desa yang memerlukan petugas pengganti, cakupan pembinaan Non-ASN |
| Olahan AGV | `11_master_kecamatan_analisis_nonpii.csv`, `08_ambang_beban_desa_per_petugas_kecamatan.csv` | Grafik KB baru menurut beban petugas, kotak kebijakan, dan capaian Non-ASN vs ASN |
| SSCASN 2026 | `data_olah/cpns2026/spf_kemendukbangga_2026.csv`, 28 Desember 2026 | Formasi CPNS per kategori dan provinsi |
| Peta Jabatan 2026 | 203/KEP/B2/2026 | Terisi, kebutuhan, kekurangan menurut Peta Jabatan |
| Batas wilayah | `peta/sulawesi_kec_ringkas.geojson`, `sulawesi_prov.geojson` dari cahyadsn/wilayah_boundaries dan ardian28/GeoJson-Indonesia-38-Provinsi (MIT) | Poligon peta luring |

Data demografi dan kepegawaian mentah tetap di sisi server pada folder `data/`; dasbor hanya memuat agregat dan tidak menampilkan nama, NIP, NIK, atau tanggal lahir. Ekstrak PKB berasal dari SIGA; 18.028 record ber-NIP valid berasal dari 26.401 baris sumber, 18.030 ber-NIP terisi, 2 NIP tidak valid dikeluarkan, dan 8.371 baris tanpa NIP tidak ada di ekstrak. Karena itu ketiadaan record harus dibaca sebagai antrean verifikasi, bukan ketiadaan petugas.

### 7.2 Corak data yang dibaca dasbor

- **1.026 kecamatan** cocok dengan peta; **1.007 kecamatan analisis** memiliki data lengkap; **19 kecamatan yang perlu verifikasi** terdiri dari 6 tanpa catatan K/0 dan 13 dengan catatan lintas kecamatan.
- **3.747 ASN** berada dalam 1.007 kecamatan analisis; 21 ASN tercatat pada 19 kecamatan yang perlu verifikasi sehingga total pada tabel kecamatan 3.768, sedangkan K/0 mencatat 3.773 ASN (selisih 5 berada di luar pencocokan wilayah).
- **5.430 petugas** pada K/0 terdiri dari 3.773 ASN, 1.645 Non-ASN, dan 12 tanpa status; **740 formasi kosong karena pensiun** hingga 2031 mencakup 146 BUP hingga 2026 dan 594 BUP 2027–2031; **736** di antaranya berada dalam simulasi 1.007 kecamatan, dan **4** berstatus Perlu verifikasi.
- **Profil Non-ASN** pada `konteks.rds` memuat 81 baris rekap kabupaten/kota dan 1.020 baris kecamatan (1.007 kecamatan analisis dan 13 kecamatan yang perlu verifikasi). Jumlah Non-ASN pada baris rekap provinsi dan kabupaten/kota adalah 1.645, dengan 157 sepeda motor dan 45 Android. Jumlah baris kecamatan dapat sedikit melebihi 1.645 karena petugas lintas kecamatan dihitung pada tiap kecamatan binaan. Data TAPIS Juni 2026 untuk 821 kecamatan mencatat 364 desa yang hanya dibina Non-ASN dengan 76.591 PUS pada 107 kecamatan.
- **Usia, pendidikan, dan pelatihan Non-ASN** pada `konteks.rds`: `sdm` menyimpan hitungan pendidikan, program studi, pelatihan, pelatihan fungsional, sarana, dan rata-rata desa binaan menurut wilayah dan status (Non-ASN, ASN, Tanpa status); `sdm_usia` menyimpan sebaran usia bersih per 0,1 tahun. Tanggal lahir tidak disimpan. Jumlah valid usia 1.582 Non-ASN dan 3.764 ASN setelah 63 dan 9 catatan usia berusia di bawah 20 tahun/placeholder dikecualikan.
- **Capaian Non-ASN vs ASN** pada `capaian_kec` memuat 1.026 kecamatan dengan PUS, PA, PA Modern, KB pascapersalinan, KB baru, unmet, MKJP, FTE ASN, dan FTE Non-ASN dari olahan AGV. Jumlah FTE Non-ASN 1.657 mencakup 12 PLKB tanpa label status; 163 kecamatan FTE Non-ASN dominan, 783 FTE ASN dominan, dan 80 seimbang. Indikator berbobot PUS dan hanya menggambarkan agregat kecamatan/fasilitas kesehatan.
- **Batas kapasitas desa/kelurahan**: pada 1.250/3 ada 14 dari 1.007 kecamatan dengan kebutuhan ASN berdasarkan PUS yang melebihi jumlah desa/kelurahan (24 kecamatan pada 1.000/5); kebutuhan minimumnya dibatasi jumlah desa dan kecamatan tersebut menjadi prioritas pengisian. Contoh Biringkanaya: kebutuhan ASN berdasarkan PUS 22, kapasitas 11, kebutuhan minimum 11, kekurangan awal 1 (sebelumnya 12 tanpa batas kapasitas).
- **146 formasi** pada 2027 berasal dari BUP hingga 2026; ini sebabnya 2027 memuat penurunan terbesar pada grafik tahunan.
- **19 kecamatan abu-abu** tetap ditampilkan jumlah ASN dan BUP-nya, tetapi kolom hasil simulasi bernilai `—`. Dua kecamatan baru pada batas wilayah, Toili Jaya dan Sombori Kepulauan, belum tercakup di K/0.
- **9.951 dari 10.580 kode desa** tertaut pasti ke catatan pembinaan; 623 desa belum tertaut dan 6 kode bernama ambigu; 197 kecamatan memiliki penugasan desa belum lengkap.

### 7.3 Alur pembuatan data dasbor

Skrip `skrip/08_siapkan_data_shiny.R` dijalankan dari folder `ide-04-komposisi pkb (final)` dan menulis tiga berkas RDS ke `dashboard-shiny/data/`:

- `kecamatan.rds`: 1.026 baris data wilayah, termasuk `desa`, `pus`, `asn`, `k0`–`k31`, layanan, dan `verifikasi`.
- `batas.rds`: geometri kecamatan dan provinsi untuk peta.
- `konteks.rds`: data Desa dan Petugas, profil petugas K/0, profil usia, pendidikan, dan pelatihan (`sdm`, `sdm_usia`), capaian kecamatan (`capaian_kec`), desa yang hanya dibina Non-ASN, domisili, capaian, model, CPNS, kotak beban KB, dan ringkasan Peta Jabatan.
- Skrip memverifikasi jumlah baris, total ASN, total PUS, total KB baru, total KB pascapersalinan, total BUP, kecocokan kategori beban dengan tabel AGV, kecocokan agregat desa yang memerlukan petugas pengganti dengan tabel TAPIS, jumlah usia valid/anomali, serta total capaian kecamatan sebelum menyimpan.

Pemeriksaan otomatis ada di `tests/uji_simulasi.R` (angka acuan, empat lingkup, lima tahun, variasi ambang, jalur, peta, BUP, konteks, dan lembar keputusan per formasi) dan `tests/uji_shiny.R` (reaktivitas lima menu, filter, pencarian, verifikasi, dan jumlah ASN/BUP). Perintah pembaruan data dan uji ada di `dashboard-shiny/README.md`.

## 8. Batas tafsir dan istilah

### 8.1 Batas tafsir

- **Bukan data pribadi**: semua tampilan adalah agregat wilayah; CSV hanya berisi agregat. Jangan menyalin data mentah ke folder `www/` atau membagikannya.
- **K/0 bukan bukti ketiadaan PKB**: semua desa/kelurahan diyakini memiliki PKB; catatan kosong berarti tidak ada record ber-NIP valid di ekstrak. Verifikasi lapangan dan SIASN tetap diperlukan.
- **Gelombang 2027**: 146 catatan BUP hingga 2026 perlu dikonfirmasi karena sudah melewati atau mencapai BUP pada awal horizon. Label PNS pada K/0 mencakup PPPK dengan asumsi kontrak diperpanjang sampai BUP.
- **Ambang adalah asumsi perencanaan**: 1.250 PUS dan 3 desa/kelurahan per ASN adalah pengaturan awal, bukan norma resmi. Rentang 700–2.000 PUS dan 1–10 desa/kelurahan per ASN dapat diubah.
- **Waktu data berbeda**: K/0 adalah potret 23 Desember 2026; layanan adalah Januari–November 2026 dan masih sementara sampai tutup buku 10 Januari 2027. Penugasan Desember tidak membuktikan keadaan Januari–November; hubungan tidak boleh dibaca sebab-akibat.
- **KB baru dan KB pascapersalinan menurut fasilitas kesehatan**: keduanya dicatat menurut lokasi fasilitas kesehatan, bukan domisili peserta. Nilai nol atau tanpa baris bukan bukti tidak ada layanan. Rujukan rumah sakit dapat melintasi wilayah asal.
- **Batas kapasitas dan prioritas**: kebutuhan minimum mengasumsikan satu kelurahan/desa maksimal dipegang satu PKB, sehingga dibatasi jumlah desa/kelurahan. Sebanyak 14 kecamatan pada 1.250/3 (24 pada 1.000/5) memiliki kebutuhan ASN berdasarkan PUS di atas kapasitas desa dan diprioritaskan dalam pengisian. Kebutuhan PUS yang melebihi kapasitas tidak dapat ditutup hanya dengan menambah formasi; diperlukan pengecualian penugasan atau penataan wilayah. Terdapat 3 kecamatan dengan ASN > jumlah desa di K/0 (Uluere 7 ASN/6 desa, Wolio 9/7, Maginti 9/8) yang perlu diverifikasi bila aturan ini diterapkan ketat.
- **Peta Jabatan dan CPNS belum direkonsiliasi**: Peta Jabatan 2026 B 3.342 dan K 5.930 belum dicocokkan dengan K/0 3.773; CPNS 2026 belum dikurangkan dari kekurangan. CPNS 2026 memiliki 1.049 formasi nasional, 938 PKB/PLKB, dan 98 PKB/PLKB di Sulawesi; lokasi SSCASN baru tingkat provinsi/unit.
- **Model domisili adalah asosiasi**: regresi efek tetap kabupaten/kota dengan 858 kecamatan ber-ASN minimal dua; koefisien bukan sebab-akibat, alamat K/0 bisa sudah berubah, dan tidak mengukur jarak atau waktu tempuh. Model tidak dipakai untuk alokasi formasi.
- **Kotak kebijakan grafik KB baru**: angka +27,9; +2,1; p=0,037; 667–800; dan 106 kecamatan berasal dari laporan AGV untuk cakupan Sulawesi; grafik dasbor menampilkan tujuh kelompok desa per FTE dan mengikuti filter wilayah, sehingga bila difilter angka grafik dapat berbeda dari klaim Sulawesi.
- **Non-ASN bukan pengurang formasi**: menu Non-ASN menampilkan data agregat untuk bahan usulan prioritas PPPK, bukan menambah atau mengurangi kebutuhan formasi ASN. Perbandingan capaian bersifat deskriptif tingkat kecamatan dan bukan kinerja per petugas atau sebab-akibat. Data desa hanya tersedia pada 821 kecamatan terukur Juni 2026; pada tingkat kecamatan, petugas lintas kecamatan dapat dihitung lebih dari sekali. Menu ini tidak memuat daftar prioritas individu.

### 8.2 Istilah

| Istilah | Arti |
|---|---|
| PKB/PLKB | Penyuluh Keluarga Berencana dan Petugas Lapangan Keluarga Berencana; jabatan di lingkungan Kemendukbangga/BKKBN |
| ASN / Non-ASN | Aparatur Sipil Negara (termasuk PNS dan PPPK) / petugas Non-ASN pada catatan K/0 |
| PUS | Pasangan usia subur |
| FTE | Full-time equivalent; satu petugas penuh waktu. Petugas yang membagi waktu di beberapa desa dihitung sesuai porsi tugasnya |
| BUP | Batas usia pensiun; Ahli Madya 60 tahun, Ahli Utama 65 tahun, jenjang lain 58 tahun |
| K/0 | Data dasar kepegawaian PKB/PLKB per 23 Desember 2026 |
| KB baru | Jumlah peserta KB baru menurut periode Januari–November 2026 dan lokasi fasilitas kesehatan |
| KB pascapersalinan | Pelayanan keluarga berencana setelah persalinan, dicatat menurut lokasi fasilitas kesehatan |
| MKJP | Metode kontrasepsi jangka panjang |
| Kebutuhan minimum | `min(desa, max(1, ceil(PUS/ambang PUS), ceil(desa/ambang desa)))` per kecamatan |
| Prioritas pengisian | Kecamatan yang didahulukan dalam pengisian formasi karena kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan |
| Kekurangan awal | Jumlah `max(0, kebutuhan - ASN)` per kecamatan sebelum pengalihan |
| Formasi kosong karena pensiun | Formasi yang terbuka saat ASN mencapai BUP; bukan tambahan formasi baru |
| Formasi dialihkan | Formasi kosong karena pensiun yang dialihkan ke kecamatan lain, dihitung di kecamatan asal |
| Formasi masuk | Formasi dari kecamatan lain, dihitung di kecamatan tujuan |
| Formasi tetap di asal | Formasi kosong karena pensiun yang tidak dialihkan |
| Sisa kekurangan | Kekurangan awal dikurangi formasi masuk. Menjadi dasar usulan formasi baru |
| Kekurangan yang teratasi | Persentase kekurangan awal yang dapat dipenuhi oleh formasi masuk. Tanda — muncul jika kekurangan awal nol |
| Perlu verifikasi | Data K/0 atau penugasan yang perlu dikonfirmasi. Sebanyak 19 kecamatan dan 4 formasi kosong karena pensiun hingga 2031 berada di luar simulasi. |

## Lampiran A. Daftar 19 kecamatan yang perlu verifikasi

| Provinsi | Kabupaten/kota | Kecamatan | Keterangan |
|---|---|---|---|
| Sulawesi Tengah | Banggai | Luwuk Utara | Petugas tercatat di >1 kecamatan |
| Sulawesi Tengah | Banggai | Nambo | Petugas tercatat di >1 kecamatan |
| Sulawesi Tenggara | Kolaka Timur | Lambandia | Petugas tercatat di >1 kecamatan |
| Sulawesi Tenggara | Kolaka Timur | Loea | Petugas tercatat di >1 kecamatan |
| Sulawesi Tenggara | Kolaka Timur | Uluiwoi | Petugas tercatat di >1 kecamatan |
| Sulawesi Tenggara | Konawe Utara | Lasolo Kepulauan | Petugas tercatat di >1 kecamatan |
| Sulawesi Tenggara | Konawe Utara | Sawa | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Bolaang Mongondow Timur | Kotabunan | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Bolaang Mongondow Timur | Motongkad | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Kepulauan Sangihe | Kepulauan Marore | Belum ada catatan petugas di K/0 |
| Sulawesi Utara | Kepulauan Sangihe | Tatoareng | Belum ada catatan petugas di K/0 |
| Sulawesi Utara | Kepulauan Talaud | Essang Selatan | Belum ada catatan petugas di K/0 |
| Sulawesi Utara | Kota Bitung | Lembeh Utara | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Kota Bitung | Ranowulu | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Minahasa | Mandolang | Belum ada catatan petugas di K/0 |
| Sulawesi Utara | Minahasa | Tompaso | Belum ada catatan petugas di K/0 |
| Sulawesi Utara | Minahasa Utara | Kalawat | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Minahasa Utara | Kema | Petugas tercatat di >1 kecamatan |
| Sulawesi Utara | Minahasa Utara | Likupang Timur | Belum ada catatan petugas di K/0 |

## Lampiran B. Ringkasan angka bawaan untuk pemeriksaan cepat

| Komponen | Angka bawaan |
|---|---|
| Wilayah | 6 provinsi, 81 kabupaten/kota, 1.026 kecamatan, 1.007 kecamatan analisis, 19 verifikasi |
| Periode | K/0 23 Desember 2026; layanan Januari–November 2026; CPNS 28 Desember 2026 |
| Pengaturan simulasi | 2031; 1.250 PUS dan 3 desa/kelurahan per ASN; antarprovinsi |
| Kebutuhan dan ASN | Kebutuhan 4.136; ASN tercatat 3.747; kekurangan awal 1.014; sisa kekurangan 715; prioritas pengisian 14 kecamatan |
| Formasi | Formasi kosong karena pensiun: 736 (simulasi) / 740 (termasuk 4 yang perlu verifikasi); tetap 437; dialihkan 299 (84/72/143) |
| Desa dan petugas | 5.430 petugas; 1.645 Non-ASN; 740 formasi kosong karena pensiun; 146 BUP hingga 2026; 594 BUP 2027–2031 |
| Desa | 9.951 dari 10.580 desa tertaut; 623 belum tertaut; 364 desa yang hanya dibina Non-ASN; 821 kecamatan terukur |
| Non-ASN | 1.645 vs 3.773 ASN (12 tanpa status); median usia 34,1 vs 43,6 tahun; D3+ 60,5% vs 74,6%; KIP/Konseling 9,4% vs 39,7%; rata-rata desa binaan 1,3 vs 2,5 |
| Capaian Non-ASN | FTE Non-ASN dominan (163 kecamatan) vs ASN dominan (783): KB pascapersalinan 75,3 vs 73,4 per 1.000 PUS; KB baru 137,3 vs 155,9; peserta KB aktif 65,0 vs 67,1 per 100 PUS; penggunaan KB modern 64,8% vs 66,7%; MKJP 17,7 vs 20,6; unmet 5,6% vs 5,4% |
| Layanan | PUS 2.788.194; KB modern 66,45%; KB baru 426.185; KB pascapersalinan 206.544 |
| Domisili | 5.390 petugas; 31,8% / 28,8% / 30,5% / 8,5% / 0,4% |
| Peta Jabatan dan CPNS | B 3.342; K 5.930; selisih 2.588; CPNS 98 PKB/PLKB; 121 seluruh jabatan |
