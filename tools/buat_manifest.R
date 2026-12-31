# Menulis manifest.json Posit Connect Cloud hanya untuk berkas runtime.
# Jalankan dari folder dashboard-shiny: Rscript --vanilla tools/buat_manifest.R
app_files <- c(
  "app.R",
  list.files("R", pattern = "\\.R$", full.names = TRUE),
  list.files("www", recursive = TRUE, full.names = TRUE),
  list.files("data", pattern = "\\.rds$", full.names = TRUE),
  list.files(file.path("data", "geojson"), pattern = "\\.geojson$", full.names = TRUE)
)
app_files <- sort(unique(gsub("\\\\", "/", app_files)))
cat("Berkas runtime:", length(app_files), "\n")
rsconnect::writeManifest(
  appDir = ".",
  appFiles = app_files,
  appMode = "shiny",
  contentCategory = "application"
)
