# Data dasbor LOPI PKB

Folder ini berisi seluruh data yang dibaca aplikasi R Shiny `dashboard-shiny/`. Semua berkas adalah **agregat wilayah Non-PII**: tidak ada nama, NIP, NIK, tanggal lahir, nomor register, atau data pribadi lain. Data mentah SIGA/K/0 tidak disertakan dan tidak boleh disalin ke repositori ini.

Aplikasi hanya membaca tiga berkas RDS di folder ini. CSV, GeoJSON, dan dokumen sumber disertakan sebagai salinan yang dapat dibaca manusia untuk transparansi dan reproduksi ringan.

## Berkas runtime aplikasi

| Berkas | Isi | Baris/objek | Dibaca oleh |
|---|---|---:|---|
| `kecamatan.rds` | Tabel dasar 1.026 kecamatan: `prov`, `kab`, `kec`, `kode`, `desa`, `pus`, `asn`, `non`, `k26`-`k31`, `faskes`, `rs`, `baru`, `kbpp`, `modern`, `unmet`, `verifikasi`, `lon`, `lat` (centroid untuk preferensi jarak) | 1.026 | `R/data.R`, seluruh menu |
| `konteks.rds` | Daftar 15 objek agregat pendukung: `rawan`, `non`, `jenjang`, `profil`, `pensiun`, `mutu`, `sdm`, `sdm_usia`, `capaian_kec`, `domisili`, `capaian`, `beban_kb`, `model`, `cpns`, `wilayah` | lihat tabel ekspor | `R/data.R`, `R/mod_*.R` |
| `batas.rds` | Ringkasan batas wilayah: `kec` (`kode`, `path` SVG; 1.026 wilayah) dan `prov` (`PROVINSI`, `path` SVG; 6 provinsi) untuk validasi; peta runtime memakai GeoJSON di `data/geojson/` | 1.026 + 6 | `R/data.R` |

Ukuran ketiganya sekitar 0,58 MB. Jangan mengganti nama atau struktur kolom tanpa memperbarui `R/data.R` dan pengujian `tests/`.

## Ekspor CSV (agregat Non-PII)

Dihasilkan ulang dari RDS dengan `Rscript --vanilla tools/ekspor_csv.R` (dari folder `dashboard-shiny/`). Semua kolom numerik berstatus agregat.

| Berkas | Asal | Baris | Isi pokok |
|---|---|---:|---|
| `csv/kecamatan_1026.csv` | `kecamatan.rds` | 1.026 | Tabel dasar kecamatan; `k26`-`k31` = jumlah ASN mencapai BUP pada 2026-2031; `lon`, `lat` = centroid; `verifikasi` tidak kosong untuk 19 kecamatan yang ditahan dari simulasi |
| `csv/rawan_desa.csv` | `konteks$rawan` | 3.060 | `kode`, `tahun`, `rawan` (desa yang memerlukan petugas pengganti), `pus`, `prov`, `kab` |
| `csv/desa_non_asn.csv` | `konteks$non` | 821 | `desa_non` (desa hanya dibina Non-ASN), `mandiri` (PUS), per kecamatan; cakupan 821 kecamatan Juni 2026 |
| `csv/profil_petugas.csv` | `konteks$profil` | 1.101 | Rekap petugas per wilayah: `total`, `non`, `tanpa_kip`, `kosong`, `motor_non`, `android_non`, `motor`, `android`, `lintas`, `periksa` |
| `csv/pensiun_jenjang.csv` | `konteks$pensiun` | 867 | `awal` (BUP hingga 2026), `lanjut` (2027–2031), `jabatan`, per wilayah |
| `csv/mutu_desa.csv` | `konteks$mutu` | 1.026 | Kualitas pencocokan desa: `tersambung`, `belum`, `parsial` per `kode` |
| `csv/sdm.csv` | `konteks$sdm` | 1.581 | Agregat SDM per wilayah dan `status`: jumlah, usia valid/anomali, pendidikan, prodi, pelatihan, perlengkapan, desa binaan |
| `csv/sdm_usia.csv` | `konteks$sdm_usia` | 9.663 | Sebaran usia teragregasi per wilayah, status, dan `usia` (tahun); tanpa tanggal lahir |
| `csv/capaian_kecamatan.csv` | `konteks$capaian_kec` | 1.026 | Agregat layanan kecamatan: `pus`, `pa`, `pa_modern`, `kbpp`, `kb_baru`, `unmet`, `mkjp`, `fte_asn`, `fte_nonpns` |
| `csv/domisili.csv` | `konteks$domisili` | 2.270 | Jumlah petugas per wilayah dan `kelas` jarak alamat–wilayah tugas |
| `csv/capaian_domisili.csv` | `konteks$capaian` | 1.007 | Agregat kecamatan untuk model domisili: `asn`, `local_asn`, `pus`, `kb`, `mc`, `un`, `ppn` |
| `csv/model_domisili.csv` | `konteks$model` | 5 | Ringkasan model hubungan domisili dan capaian KB (koefisien, interval, p) |
| `csv/cpns_2026.csv` | `konteks$cpns` | 15 | Formasi CPNS 2026 per `prov`, `kelompok`, `kategori`, `jumlah` |
| `csv/peta_jabatan_provinsi.csv` | `konteks$wilayah` | 6 | Konteks Peta Jabatan 2026: `peta_B` (terisi), `peta_K` (kebutuhan), `peta_selisih`, `cpns_pkbplkb` |
| `csv/jenjang_jabatan.csv` | `konteks$jenjang` | 7 | Urutan nama jenjang jabatan untuk grafik pensiun |

## GeoJSON peta

Berkas ini **dipakai saat aplikasi berjalan** oleh peta Leaflet luring di `www/peta.js` (disajikan melalui resource path `geodata`); tidak memerlukan paket R `sf`/`leaflet`. `tools/ekspor_csv.R` hanya mengekspor ulang CSV dari RDS.

- `geojson/batas_kecamatan.geojson` — 1.026 poligon kecamatan, atribut `kode`.
- `geojson/batas_provinsi.geojson` — 6 poligon provinsi, atribut `PROVINSI`.

## Dokumen dan data sumber

- `sumber/SUMBER_BATAS_WILAYAH.md` — sumber, lisensi MIT, tanggal unduh, dan pencocokan batas wilayah (`cahyadsn/wilayah_boundaries` dan `ardian28/GeoJson-Indonesia-38-Provinsi`).
- `sumber/CPNS_2026.md` — sumber dan batas data pengadaan CPNS 2026 Kemendukbangga/BKKBN.
- `sumber/spf_kemendukbangga_2026.csv` — ekstrak publik formasi CPNS 2026 (173 baris; Non-PII) sebagai dasar tabel CPNS.
- `sumber/kec_code_map.csv` — pemetaan 1.026 kecamatan K/0 ke kode wilayah untuk peta.

## Sumber dan batas data

- Komposisi dan penugasan petugas: SIGA K/0 23 Desember 2026 (agregat Non-PII).
- Layanan KB: SIGA Januari–November 2026, 1.026 kecamatan; KBPP dan KB baru mengikuti lokasi fasilitas kesehatan.
- Peta Jabatan 2026: dokumen 203/KEP/B2/2026 (konteks, belum direkonsiliasi dengan K/0).
- CPNS 2026: SSCASN per 28 Desember 2026.
- Batas wilayah: MIT, lihat `sumber/SUMBER_BATAS_WILAYAH.md`.
- Ambang simulasi dan definisi indikator ada di `../README.md` dan `../INTERPRETASI_DATA_DASHBOARD.md`.

## Memperbarui data

1. Aplikasi tidak membutuhkan data lain di luar folder ini. Jika memperbarui RDS, jalankan ulang dari folder `dashboard-shiny/`:
   ```bash
   Rscript --vanilla tests/uji_simulasi.R
   Rscript --vanilla tests/uji_shiny.R
   Rscript --vanilla tools/ekspor_csv.R
   ```
2. Pembentukan ulang RDS dari data mentah SIGA dilakukan di proyek induk dengan `skrip/08_siapkan_data_shiny.R` (tidak disertakan di folder dasbor ini karena membutuhkan berkas mentah yang memuat data pribadi).
3. Jangan menaruh berkas mentah, `.env`, kredensial, atau data pribadi di folder `data/` ini.
