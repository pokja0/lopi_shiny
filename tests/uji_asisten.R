# Uji fungsi tools asisten AI tanpa memanggil API LLM.
suppressPackageStartupMessages({
  library(data.table)
  library(shiny)
})
source("R/tema.R")
source("R/data.R")
source("R/mod_asisten.R")

model <- hitung(basis, 1250, 3, 3, 2031)
status <- new.env(parent = emptyenv())
status$w <- list(prov = "*", kab = "*", kode = "*")
status$param <- list(pus = 1250L, desa = 3L, tahun = 2031L)
status$lingkup <- 3L
status$model <- model
status$semua <- lapply(0:3, function(i) hitung(basis, 1250, 3, i, 2031))
status$lok <- saring(wilayah, status$w)
f <- buat_tools(status)

baca <- function(nama, args = list()) {
  jsonlite::fromJSON(do.call(f[[nama]], args), simplifyVector = FALSE)
}

k <- baca("konteks_dashboard")
stopifnot(k$filter_aktif$provinsi == "Seluruh Sulawesi",
          k$parameter_simulasi$pus_per_asn == 1250,
          k$ringkasan_wilayah$asn_tercatat == 3747,
          k$ringkasan_wilayah$kebutuhan_minimum == 4136,
          k$ringkasan_wilayah$kekurangan_awal == 1014,
          k$ringkasan_wilayah$formasi_kosong_karena_pensiun == 736,
          k$ringkasan_wilayah$diisi_oleh_asn_di_kecamatan_asal == 437,
          k$ringkasan_wilayah$diusulkan_ke_kecamatan_lain == 299,
          k$ringkasan_wilayah$diterima_dari_kecamatan_lain == 299,
          k$ringkasan_wilayah$sisa_kekurangan == 715,
          k$ringkasan_wilayah$kecamatan_masih_kurang == 301,
          k$parameter_simulasi$lingkup_penempatan == "Antarprovinsi")

s_utara <- baca("ringkasan_simulasi", list(prov = "SULAWESI UTARA"))
stopifnot(s_utara$ringkasan$sisa_kekurangan == 417,
          s_utara$ringkasan$asn_tercatat == 230)
s_kec <- baca("ringkasan_simulasi", list(kec = "Pagimana"))
stopifnot(s_kec$ringkasan$jumlah_kecamatan == 1,
          s_kec$ringkasan$kebutuhan_minimum == 11,
          s_kec$ringkasan$sisa_kekurangan == 9)
s_skenario <- baca("ringkasan_simulasi", list(pus = 1000, desa = 5))
stopifnot(s_skenario$ringkasan$kebutuhan_minimum == 3490,
          s_skenario$ringkasan$sisa_kekurangan == 245,
          s_skenario$ringkasan$kecamatan_masih_kurang == 134)

cari <- baca("cari_kecamatan", list(nama = "Pagimana"))
stopifnot(cari$jumlah_kecocokan == 1, cari$hasil[[1]]$kode == "72.01.07")
det <- baca("detail_kecamatan", list(kode_atau_nama = "Pagimana"))
stopifnot(det$kecamatan == "Pagimana", det$simulasi$sisa_kekurangan == 9,
          det$simulasi$diterima_dari_kecamatan_lain == 0,
          det$simulasi$diisi_oleh_asn_di_kecamatan_asal == 0,
          det$simulasi$diusulkan_ke_kecamatan_lain == 0)

banding <- baca("bandingkan_wilayah", list(tingkat = "kecamatan", mode = "sisa", n = 3))
stopifnot(length(banding$hasil) == 3,
          banding$hasil[[1]]$wilayah == "Pagimana - Banggai",
          banding$hasil[[1]]$sisa_kekurangan == 9)

layanan <- baca("layanan_kb")
stopifnot(layanan$jumlah_kecamatan == 1026,
          layanan$pus == 2788194,
          layanan$kb_baru == 426185,
          layanan$kb_pascapersalinan == 206544,
          layanan$peserta_kb_aktif == 1861357,
          layanan$mkjp == 562368,
          abs(layanan$indikator$peserta_kb_aktif_per_100_pus - 66.76) < 0.05,
          abs(layanan$indikator$mkjp_per_100_pus - 20.17) < 0.05)

# Peringkat layanan KB tingkat kecamatan, kabupaten/kota, dan provinsi.
unmet_pct <- baca("peringkat_layanan_kb", list(indikator = "unmet_need_persen", n = 3))
stopifnot(length(unmet_pct$hasil) == 3,
          unmet_pct$satuan == "persen",
          unmet_pct$hasil[[1]]$kode == "71.02.24",
          unmet_pct$hasil[[1]]$kecamatan == "Tombariri Timur",
          abs(unmet_pct$hasil[[1]]$nilai - 25.52) < 0.01,
          unmet_pct$hasil[[1]]$unmet_need == 317,
          unmet_pct$hasil[[1]]$pus == 1242)
unmet_jml <- baca("peringkat_layanan_kb", list(indikator = "unmet_need_jumlah", n = 2))
stopifnot(length(unmet_jml$hasil) == 2,
          unmet_jml$hasil[[1]]$kode == "76.02.01",
          unmet_jml$hasil[[1]]$kecamatan == "Mamuju",
          unmet_jml$hasil[[1]]$nilai == 1671)
prov_unmet <- baca("peringkat_layanan_kb", list(indikator = "unmet_need_persen", tingkat = "provinsi", n = 6))
nilai_prov_unmet <- vapply(prov_unmet$hasil, function(x) x$nilai, numeric(1))
stopifnot(length(prov_unmet$hasil) == 6, !is.unsorted(rev(nilai_prov_unmet)),
          prov_unmet$hasil[[1]]$wilayah == "Sulawesi Barat")
kab_terendah <- baca("peringkat_layanan_kb", list(indikator = "kb_modern_persen",
  tingkat = "kabupaten/kota", urutan = "terendah", n = 3))
nilai_kab <- vapply(kab_terendah$hasil, function(x) x$nilai, numeric(1))
stopifnot(length(kab_terendah$hasil) == 3, !is.unsorted(nilai_kab))
utara_unmet <- baca("peringkat_layanan_kb", list(indikator = "unmet_need_persen", n = 3,
  prov = "SULAWESI UTARA"))
stopifnot(all(vapply(utara_unmet$hasil, function(x) x$provinsi == "Sulawesi Utara", logical(1))),
          utara_unmet$hasil[[1]]$kecamatan == "Tombariri Timur")
kb_baru_top <- baca("peringkat_layanan_kb", list(indikator = "kb_baru_jumlah", n = 1))
stopifnot(kb_baru_top$satuan == "orang", kb_baru_top$hasil[[1]]$nilai > 0)
salah_indikator <- baca("peringkat_layanan_kb", list(indikator = "tidak_ada"))
stopifnot(grepl("Indikator tidak dikenal", salah_indikator$pesan, fixed = TRUE))

non <- baca("data_non_asn")
stopifnot(non$kecamatan_seimbang_tidak_disertakan == 80,
          length(non$perbandingan) == 2)

cpns <- baca("cpns_peta_jabatan")
stopifnot(unlist(cpns$total[[1]]$peta_selisih) == 2588,
          unlist(cpns$total[[1]]$cpns_pkb_plkb) == 98)

glos <- baca("glosarium", list(istilah = "sisa"))
stopifnot(glos$istilah[[1]] == "Sisa kekurangan")
glos_baru <- baca("glosarium", list(istilah = "diisi oleh asn"))
stopifnot(glos_baru$istilah[[1]] == "Diisi oleh ASN di kecamatan asal")
glos_tanpa <- baca("glosarium", list(istilah = "tanpa pengalihan"))
stopifnot(glos_tanpa$istilah[[1]] == "Tanpa pengalihan")

# Tanpa argumen wilayah, tools mengikuti filter aktif dashboard.
status$w <- list(prov = "SULAWESI UTARA", kab = "*", kode = "*")
status$lok <- saring(wilayah, status$w)
aktif <- baca("ringkasan_simulasi")
stopifnot(aktif$filter$provinsi == "Sulawesi Utara",
          aktif$ringkasan$asn_tercatat == 230)
layanan_aktif <- baca("layanan_kb")
stopifnot(layanan_aktif$wilayah$provinsi == "Sulawesi Utara",
          layanan_aktif$jumlah_kecamatan < 1026)
# Argumen wilayah eksplisit tetap menjangkau wilayah di luar filter aktif.
s_tengah <- baca("ringkasan_simulasi", list(prov = "SULAWESI TENGAH"))
stopifnot(s_tengah$filter$provinsi == "Sulawesi Tengah",
          s_tengah$ringkasan$asn_tercatat > 0)
k_banggai <- baca("layanan_kb", list(kab = "BANGGAI"))
stopifnot(k_banggai$wilayah$provinsi == "Sulawesi Tengah",
          k_banggai$jumlah_kecamatan > 0)
# String kosong diperlakukan seperti argumen tidak diisi.
layanan_kosong <- baca("layanan_kb", list(prov = "", kec = ""))
stopifnot(layanan_kosong$jumlah_kecamatan < 1026)
status$w <- list(prov = "*", kab = "*", kode = "*")
status$lok <- saring(wilayah, status$w)
layanan_semua <- baca("layanan_kb", list(prov = "", kec = ""))
stopifnot(layanan_semua$jumlah_kecamatan == 1026)

# Peringkat kelebihan ASN dan validasi argumen.
kelebihan <- baca("bandingkan_wilayah", list(tingkat = "provinsi", mode = "kelebihan", n = 6))
nilai <- vapply(kelebihan$hasil, function(x) x$kelebihan_asn, numeric(1))
stopifnot(kelebihan$urutan_menurut == "kelebihan_asn",
          length(nilai) == 6, !is.unsorted(rev(nilai)))
provinsi <- baca("bandingkan_wilayah", list(tingkat = "provinsi", mode = "sisa", n = 6))
nilai_prov <- vapply(provinsi$hasil, function(x) x$sisa_kekurangan, numeric(1))
stopifnot(!is.unsorted(rev(nilai_prov)))
salah <- baca("ringkasan_simulasi", list(pus = 1234))
stopifnot(!is.null(salah$pesan))
tanpa <- baca("ringkasan_simulasi", list(tahun = 2025))
stopifnot(!is.null(tanpa$pesan))
salah_lingkup <- baca("ringkasan_simulasi", list(lingkup = 9))
stopifnot(!is.null(salah_lingkup$pesan))
f_tool <- buat_tools_ellmer(status)
stopifnot(length(f_tool) == 10)

# UI: pemberitahuan saat kunci belum diatur, dan chat saat kunci tersedia.
kunci_lama <- Sys.getenv("OPENCODE_API_KEY", unset = NA_character_)
Sys.unsetenv("OPENCODE_API_KEY")
ui_tanpa <- as.character(asisten_ui("asisten"))
stopifnot(grepl("belum dikonfigurasi", ui_tanpa, fixed = TRUE))
Sys.setenv(OPENCODE_API_KEY = "kunci-uji")
ui_dengan <- as.character(asisten_ui("asisten"))
stopifnot(grepl("asisten-catatan", ui_dengan, fixed = TRUE),
          grepl("asisten-wadah", ui_dengan, fixed = TRUE))
konten_chat <- as.character(asisten_konten("asisten"))
stopifnot(grepl("shiny-chat-container", konten_chat, fixed = TRUE),
          grepl("asisten-chat", konten_chat, fixed = TRUE))
if (is.na(kunci_lama)) Sys.unsetenv("OPENCODE_API_KEY") else Sys.setenv(OPENCODE_API_KEY = kunci_lama)

cat("Lulus: 10 tool asisten AI, angka acuan, peringkat layanan KB, filter aktif, validasi argumen, glosarium, dan UI.\n")
