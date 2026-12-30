# Ekspor agregat Non-PII dari data RDS ke CSV/GeoJSON untuk transparansi repo.
# Aplikasi tetap membaca data/*.rds; berkas CSV/GeoJSON hanya salinan yang dapat dibaca manusia.
# Jalankan dari folder dashboard-shiny:
#   Rscript --vanilla tools/ekspor_csv.R
suppressPackageStartupMessages({
  library(data.table)
  library(sf)
})

dir.create("data/csv", recursive = TRUE, showWarnings = FALSE)
dir.create("data/geojson", recursive = TRUE, showWarnings = FALSE)

kec <- readRDS("data/kecamatan.rds")
setDT(kec)
fwrite(kec, "data/csv/kecamatan_1026.csv")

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

batas <- readRDS("data/batas.rds")
st_write(batas$kec, "data/geojson/batas_kecamatan.geojson",
         driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE)
st_write(batas$prov, "data/geojson/batas_provinsi.geojson",
         driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE)

cat("Ekspor selesai:", length(list.files("data/csv")), "CSV dan",
    length(list.files("data/geojson")), "GeoJSON.\n")
