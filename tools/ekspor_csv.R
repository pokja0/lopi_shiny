# Ekspor agregat Non-PII dari data RDS ke CSV/GeoJSON untuk transparansi repo.
# Aplikasi tetap membaca data/*.rds; berkas CSV/GeoJSON hanya salinan yang dapat dibaca manusia.
# Jalankan dari folder dashboard-shiny:
#   Rscript --vanilla tools/ekspor_csv.R
suppressPackageStartupMessages({
  library(data.table)
})

dir.create("data/csv", recursive = TRUE, showWarnings = FALSE)

kec <- readRDS("data/kecamatan.rds")
setDT(kec)
fwrite(kec, "data/csv/kecamatan_1026.csv")
# Pilihan filter wilayah untuk www/ (dipisah dari HTML agar halaman awal ringan).
judul_cepat <- function(x) {
  x <- as.character(x)
  gsub("(^|[\\(\\)[:space:]-])([[:alpha:]])", "\\1\\U\\2", tolower(x), perl = TRUE)
}
wf <- kec[order(kec, kab), .(kode, prov, kab, kec = judul_cepat(kec), nama_kab = judul_cepat(kab))]
dir.create("www", showWarnings = FALSE)
writeLines(paste0("window.LOPI_WILAYAH=", jsonlite::toJSON(wf, auto_unbox = TRUE), ";"),
           "www/wilayah-filter.js", useBytes = TRUE)

konteks <- readRDS("data/konteks.rds")
peta_csv <- c(
  rawan = "rawan_desa.csv",
  non = "desa_non_asn.csv",
  profil = "profil_petugas.csv",
  pensiun = "pensiun_jenjang.csv",
  mutu = "mutu_desa.csv",
  sdm = "sdm.csv",
  sdm_usia = "sdm_usia.csv",
  capaian_kec = "capaian_kecamatan.csv",
  domisili = "domisili.csv",
  capaian = "capaian_domisili.csv",
  model = "model_domisili.csv",
  cpns = "cpns_2026.csv",
  wilayah = "peta_jabatan_provinsi.csv"
)
for (nama in names(peta_csv)) {
  fwrite(as.data.table(konteks[[nama]]), file.path("data/csv", peta_csv[[nama]]))
}
fwrite(data.table(jabatan = konteks$jenjang), "data/csv/jenjang_jabatan.csv")

cat("Ekspor selesai:", length(list.files("data/csv")), "CSV.\n")
