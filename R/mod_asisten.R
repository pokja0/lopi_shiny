# Asisten AI Tanya Data: shinychat + ellmer + OpenCode Go (DeepSeek).
# Modul ini hanya membaca data agregat Non-PII di server.

json_hasil <- function(x) {
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, na = "null"))
}

cocok_unik <- function(kandidat, nilai) {
  nilai <- toupper(trimws(as.character(nilai)))
  if (!nzchar(nilai) || nilai == "*") return("*")
  unik <- unique(as.character(kandidat))
  a <- unik[toupper(unik) == nilai]
  if (length(a) == 1L) return(a)
  b <- unik[grepl(nilai, toupper(unik), fixed = TRUE)]
  if (length(b) == 1L) return(b)
  if (length(b) > 1L) return(NA_character_)
  ""
}

filter_wilayah <- function(status, prov = NULL, kab = NULL, kec = NULL) {
  rapikan <- function(x) {
    if (is.null(x)) return(NULL)
    x <- trimws(as.character(x)[1L])
    if (is.na(x) || !nzchar(x)) NULL else x
  }
  prov <- rapikan(prov); kab <- rapikan(kab); kec <- rapikan(kec)
  # Tanpa argumen wilayah, pakai filter aktif dashboard. Bila ada argumen
  # wilayah eksplisit, penelusuran dimulai dari seluruh Sulawesi agar wilayah
  # di luar filter aktif tetap dapat ditanyakan.
  if (!is.null(prov) || !is.null(kab) || !is.null(kec)) {
    w <- list(prov = "*", kab = "*", kode = "*")
  } else {
    w <- status$w
    if (is.null(w)) w <- list(prov = "*", kab = "*", kode = "*")
    w <- list(prov = w$prov %||% "*", kab = w$kab %||% "*", kode = w$kode %||% "*")
  }
  if (!is.null(prov)) {
    if (trimws(as.character(prov)) == "*") {
      w$prov <- "*"; w$kab <- "*"; w$kode <- "*"
    } else {
      p <- cocok_unik(wilayah$prov, prov)
      if (is.na(p)) return(list(ok = FALSE, pesan = "Nama provinsi tidak unik. Gunakan nama lengkap."))
      if (!nzchar(p)) return(list(ok = FALSE, pesan = "Provinsi tidak ditemukan."))
      w$prov <- p; w$kab <- "*"; w$kode <- "*"
    }
  }
  if (!is.null(kab)) {
    if (trimws(as.character(kab)) == "*") {
      # Semua kabupaten/kota pada cakupan provinsi yang sedang dipilih.
      w$kab <- "*"; w$kode <- "*"
    } else {
      kandidat <- wilayah$kab[if (w$prov == "*") rep(TRUE, nrow(wilayah)) else wilayah$prov == w$prov]
      kb <- cocok_unik(kandidat, kab)
      if (is.na(kb)) return(list(ok = FALSE, pesan = "Nama kabupaten/kota tidak unik. Gunakan nama lengkap."))
      if (!nzchar(kb)) return(list(ok = FALSE, pesan = "Kabupaten/kota tidak ditemukan."))
      idx <- which(wilayah$kab == kb & (w$prov == "*" | wilayah$prov == w$prov))
      if (length(unique(wilayah$prov[idx])) > 1L)
        return(list(ok = FALSE, pesan = "Kabupaten/kota ada di beberapa provinsi. Sebutkan provinsinya."))
      w$prov <- unique(wilayah$prov[idx])[1L]
      w$kab <- kb; w$kode <- "*"
    }
  }
  if (!is.null(kec)) {
    if (trimws(as.character(kec)) == "*") {
      w$kode <- "*"
    } else {
      nilai <- trimws(as.character(kec))
      idx <- integer(0)
      if (nilai %in% wilayah$kode) {
        idx <- match(nilai, wilayah$kode)
      } else {
        cakupan <- rep(TRUE, nrow(wilayah))
        if (w$prov != "*") cakupan <- cakupan & wilayah$prov == w$prov
        if (w$kab != "*") cakupan <- cakupan & wilayah$kab == w$kab
        calon <- which(cakupan & toupper(wilayah$kec) == toupper(nilai))
        if (!length(calon)) calon <- which(cakupan & grepl(toupper(nilai), toupper(wilayah$kec), fixed = TRUE))
        if (length(calon) == 1L) idx <- calon
        else if (length(calon) > 1L)
          return(list(ok = FALSE, pesan = paste0(
            "Nama kecamatan tidak unik: ",
            paste(head(paste0(wilayah$kec[calon], " (", wilayah$kode[calon], ")"), 8), collapse = ", "),
            ". Gunakan kode kecamatan.")))
      }
      if (!length(idx)) return(list(ok = FALSE, pesan = "Kecamatan tidak ditemukan."))
      w$prov <- wilayah$prov[idx]; w$kab <- wilayah$kab[idx]; w$kode <- wilayah$kode[idx]
    }
  }
  list(ok = TRUE, w = w)
}

ringkasan_d <- function(d) {
  list(
    jumlah_kecamatan = nrow(d),
    asn_tercatat = sum(d$asn),
    kebutuhan_minimum = sum(d$perlu),
    kekurangan_awal = sum(d$awal),
    formasi_kosong_karena_pensiun = sum(d$bup),
    diisi_oleh_asn_di_kecamatan_asal = sum(d$tetap),
    diusulkan_ke_kecamatan_lain = sum(d$alih),
    diterima_dari_kecamatan_lain = sum(d$masuk),
    sisa_kekurangan = sum(d$sisa),
    kecamatan_masih_kurang = sum(d$sisa > 0),
    kecamatan_prioritas_pengisian = sum(d$prioritas)
  )
}

buat_tools <- function(status) {
  data_layanan <- function() {
    x <- copy(as.data.table(wilayah))
    ck <- as.data.table(konteks$capaian_kec)
    idx <- match(x$kode, ck$kode)
    x[, `:=`(pa = ck$pa[idx], mkjp = ck$mkjp[idx])]
    x
  }

  konteks_dashboard <- function() {
    if (is.null(status$model) || is.null(status$w))
      return(json_hasil(list(pesan = "Data dashboard belum selesai dimuat.")))
    w <- status$w; p <- status$param; l <- status$lingkup
    d <- saring(status$model$d, w)
    json_hasil(list(
      filter_aktif = list(
        provinsi = if (w$prov == "*") "Seluruh Sulawesi" else judul(w$prov),
        kabupaten_kota = if (w$kab == "*") "Semua kabupaten/kota" else judul(w$kab),
        kecamatan = if (w$kode == "*") "Semua kecamatan" else {
          i <- match(w$kode, wilayah$kode)
          if (is.na(i)) w$kode else paste0(judul(wilayah$kec[i]), " (", w$kode, ")")
        },
        kode_wilayah = w$kode
      ),
      parameter_simulasi = list(
        batas_tahun_pensiun = p$tahun,
        pus_per_asn = p$pus,
        desa_per_asn = p$desa,
        lingkup_penempatan = lingkup_nama[l + 1L]
      ),
      ringkasan_wilayah = ringkasan_d(d),
      catatan = "Angka mengikuti filter aktif dashboard. Semua angka adalah hasil simulasi, bukan proyeksi."
    ))
  }

  ringkasan_simulasi <- function(prov = NULL, kab = NULL, kec = NULL,
                                 lingkup = NULL, tahun = NULL, pus = NULL, desa = NULL) {
    if (is.null(status$model))
      return(json_hasil(list(pesan = "Data dashboard belum selesai dimuat.")))
    fw <- filter_wilayah(status, prov, kab, kec)
    if (!isTRUE(fw$ok)) return(json_hasil(list(pesan = fw$pesan)))
    p <- status$param; l <- status$lingkup
    sama <- TRUE
    if (!is.null(lingkup)) {
      l2 <- suppressWarnings(as.integer(lingkup))
      if (length(l2) != 1L || is.na(l2) || !(l2 %in% 0:3))
        return(json_hasil(list(pesan = "Lingkup harus 0 (tanpa pengalihan), 1 (dalam kabupaten/kota), 2 (dalam provinsi), atau 3 (antarprovinsi).")))
      if (l2 != l) sama <- FALSE
      l <- l2
    }
    if (!is.null(tahun)) {
      t2 <- suppressWarnings(as.integer(tahun))
      if (length(t2) != 1L || is.na(t2) || !(t2 %in% 2027:2031))
        return(json_hasil(list(pesan = "Tahun akhir harus 2027 sampai 2031.")))
      if (t2 != p$tahun) sama <- FALSE
      p$tahun <- t2
    }
    if (!is.null(pus)) {
      p2 <- suppressWarnings(as.integer(pus))
      if (length(p2) != 1L || is.na(p2) || p2 < 700 || p2 > 2000 || (p2 - 700) %% 50 != 0)
        return(json_hasil(list(pesan = "Ambang PUS harus 700 sampai 2000 kelipatan 50.")))
      if (p2 != p$pus) sama <- FALSE
      p$pus <- p2
    }
    if (!is.null(desa)) {
      d2 <- suppressWarnings(as.integer(desa))
      if (length(d2) != 1L || is.na(d2) || d2 < 1 || d2 > 10)
        return(json_hasil(list(pesan = "Ambang desa/kelurahan harus 1 sampai 10.")))
      if (d2 != p$desa) sama <- FALSE
      p$desa <- d2
    }
    model <- if (sama) status$model else hitung(basis, p$pus, p$desa, l, p$tahun)
    d <- saring(model$d, fw$w)
    if (!nrow(d)) return(json_hasil(list(pesan = "Tidak ada kecamatan dalam simulasi untuk filter tersebut.")))
    kelompok <- list()
    if (fw$w$prov == "*") {
      r <- ringkasan_d(d)
      by_prov <- d[, .(
        asn_tercatat = sum(asn), kebutuhan_minimum = sum(perlu),
        kekurangan_awal = sum(awal), diusulkan_ke_kecamatan_lain = sum(alih),
        diterima_dari_kecamatan_lain = sum(masuk), sisa_kekurangan = sum(sisa),
        kecamatan_masih_kurang = sum(sisa > 0)
      ), by = prov][order(-sisa_kekurangan)]
      by_prov[, provinsi := judul(prov)]
      kelompok$per_provinsi <- by_prov[, !"prov"]
    } else {
      r <- ringkasan_d(d)
      kecil <- if (fw$w$kab == "*") d[, .(sisa_kekurangan = sum(sisa), kecamatan_masih_kurang = sum(sisa > 0)), by = .(wilayah = judul(kab))][order(-sisa_kekurangan)] else
        d[order(-sisa)][seq_len(min(nrow(d), 10L)), .(kecamatan = judul(kec), kabupaten_kota = judul(kab), asn_tercatat = asn, kebutuhan_minimum = perlu, kekurangan_awal = awal, diterima_dari_kecamatan_lain = masuk, sisa_kekurangan = sisa)]
      kelompok$rincian <- kecil
    }
    json_hasil(list(
      filter = list(
        provinsi = if (fw$w$prov == "*") "Seluruh Sulawesi" else judul(fw$w$prov),
        kabupaten_kota = if (fw$w$kab == "*") "Semua kabupaten/kota" else judul(fw$w$kab),
        kecamatan = if (fw$w$kode == "*") "Semua kecamatan" else fw$w$kode
      ),
      parameter = list(tahun = p$tahun, pus = p$pus, desa = p$desa,
                       lingkup = lingkup_nama[l + 1L]),
      ringkasan = r, rincian = kelompok,
      catatan = "Angka adalah hasil simulasi aturan penempatan formasi; angka pada tingkat wilayah mengikuti filter yang diminta."
    ))
  }

  cari_kecamatan <- function(nama) {
    pola <- trimws(as.character(nama))
    if (!nzchar(pola)) return(json_hasil(list(pesan = "Nama kecamatan tidak boleh kosong.")))
    teks <- paste(wilayah$kec, wilayah$kab, wilayah$prov, wilayah$kode)
    cocok <- which(grepl(toupper(pola), toupper(teks), fixed = TRUE))
    if (!length(cocok)) return(json_hasil(list(pesan = "Tidak ada kecamatan yang cocok.")))
    ambil <- head(cocok, 15)
    x <- wilayah[ambil, .(kode, provinsi = judul(prov), kabupaten_kota = judul(kab),
                          kecamatan = judul(kec), desa, pus, asn, non,
                          verifikasi = fifelse(verifikasi == "", "tidak", verifikasi))]
    json_hasil(list(jumlah_kecocokan = length(cocok),
      ditampilkan = nrow(x), hasil = x,
      catatan = if (length(cocok) > 15) "Hanya 15 kecamatan pertama yang ditampilkan; perjelas nama atau gunakan kode." else "Data K/0 23 Desember 2026."))
  }

  detail_kecamatan <- function(kode_atau_nama) {
    if (is.null(status$model)) return(json_hasil(list(pesan = "Data dashboard belum selesai dimuat.")))
    nilai <- trimws(as.character(kode_atau_nama))
    idx <- integer(0)
    if (nilai %in% wilayah$kode) idx <- match(nilai, wilayah$kode)
    else {
      calon <- which(toupper(wilayah$kec) == toupper(nilai))
      if (!length(calon)) calon <- which(grepl(toupper(nilai), toupper(wilayah$kec), fixed = TRUE))
      if (length(calon) == 1L) idx <- calon
      else if (length(calon) > 1L)
        return(json_hasil(list(pesan = paste0("Nama kecamatan tidak unik: ",
          paste(head(paste0(wilayah$kec[calon], " (", wilayah$kode[calon], ")"), 8), collapse = ", "),
          ". Gunakan kode kecamatan."))))
    }
    if (!length(idx)) return(json_hasil(list(pesan = "Kecamatan tidak ditemukan. Gunakan kode atau nama yang lebih spesifik.")))
    w <- wilayah[idx]
    baris <- status$model$d[kode == w$kode]
    bup_tahun <- list(
      hingga_2026 = w$k26, `2027` = w$k27, `2028` = w$k28,
      `2029` = w$k29, `2030` = w$k30, `2031` = w$k31
    )
    hasil <- list(
      kode = w$kode, provinsi = judul(w$prov), kabupaten_kota = judul(w$kab),
      kecamatan = judul(w$kec), desa_kelurahan = w$desa, pus = w$pus,
      asn_tercatat = w$asn, non_asn = w$non,
      layanan_kb = list(faskes = w$faskes, rumah_sakit = w$rs, kb_baru = w$baru,
                        kb_pascapersalinan = w$kbpp, kb_modern = w$modern, unmet_need = w$unmet),
      formasi_kosong_karena_pensiun_per_tahun = bup_tahun,
      verifikasi = if (nzchar(w$verifikasi)) w$verifikasi else "tidak"
    )
    if (nrow(baris)) {
      hasil$simulasi <- list(
        butuh_pus = baris$butuh_pus, prioritas_pengisian = baris$prioritas,
        kebutuhan_minimum = baris$perlu, kekurangan_awal = baris$awal,
        formasi_kosong_karena_pensiun = baris$bup,
        diisi_oleh_asn_di_kecamatan_asal = baris$tetap,
        diusulkan_ke_kecamatan_lain = baris$alih,
        diterima_dari_kecamatan_lain = baris$masuk, sisa_kekurangan = baris$sisa
      )
      hasil$catatan <- "Angka simulasi mengikuti parameter dan lingkup penempatan aktif dashboard."
    } else {
      hasil$catatan <- "Kecamatan ini perlu verifikasi sehingga tidak masuk simulasi; angka simulasi tidak tersedia."
    }
    json_hasil(hasil)
  }

  bandingkan_wilayah <- function(tingkat = "kecamatan", mode = "sisa", n = 8, prov = NULL) {
    if (is.null(status$model)) return(json_hasil(list(pesan = "Data dashboard belum selesai dimuat.")))
    lv <- tolower(trimws(as.character(tingkat)))
    kol <- switch(lv, provinsi = "prov", prov = "prov", `kabupaten/kota` = "kab", kabupaten = "kab",
                  kab = "kab", kecamatan = "kec", kec = "kec", NULL)
    if (is.null(kol)) return(json_hasil(list(pesan = "Tingkat harus provinsi, kabupaten/kota, atau kecamatan.")))
    md <- tolower(trimws(as.character(mode)))
    metrik <- switch(md, sisa = "sisa", sisa_kekurangan = "sisa", awal = "awal",
                     kekurangan_awal = "awal", kelebihan = "lebih",
                     kelebihan_asn = "lebih", NULL)
    if (is.null(metrik)) return(json_hasil(list(pesan = "Mode harus sisa, awal, atau kelebihan.")))
    n <- suppressWarnings(as.integer(n))
    if (length(n) != 1L || is.na(n) || n < 1 || n > 25) n <- 8L
    fw <- filter_wilayah(status, prov = prov)
    if (!isTRUE(fw$ok)) return(json_hasil(list(pesan = fw$pesan)))
    d <- copy(saring(status$model$d, fw$w))
    if (!nrow(d)) return(json_hasil(list(pesan = "Tidak ada data untuk filter tersebut.")))
    d[, lebih := pmax(0, akhir - perlu)]
    d[, wilayah := if (kol == "prov") judul(prov) else if (kol == "kab") judul(kab) else paste0(judul(kec), " - ", judul(kab))]
    z <- d[, .(
      kekurangan_awal = sum(awal), kelebihan_asn = sum(lebih),
      sisa_kekurangan = sum(sisa), kebutuhan_minimum = sum(perlu),
      asn_tercatat = sum(asn), jumlah_kecamatan = .N
    ), by = .(wilayah)]
    kol_sort <- switch(metrik, sisa = "sisa_kekurangan", awal = "kekurangan_awal", lebih = "kelebihan_asn")
    urut_kol <- c(kol_sort, setdiff("kekurangan_awal", kol_sort))
    setorderv(z, urut_kol, rep(-1L, length(urut_kol)))
    ambil <- head(z, n)
    json_hasil(list(
      tingkat = switch(kol, prov = "Provinsi", kab = "Kabupaten/kota", kec = "Kecamatan"),
      urutan_menurut = switch(metrik, sisa = "sisa_kekurangan", awal = "kekurangan_awal", lebih = "kelebihan_asn"),
      filter_provinsi = if (fw$w$prov == "*") "Seluruh Sulawesi" else judul(fw$w$prov),
      hasil = ambil,
      catatan = "Angka adalah hasil simulasi; kekurangan awal dan sisa kekurangan dalam formasi, kelebihan ASN dalam orang."
    ))
  }

  layanan_kb <- function(prov = NULL, kab = NULL, kec = NULL) {
    fw <- filter_wilayah(status, prov, kab, kec)
    if (!isTRUE(fw$ok)) return(json_hasil(list(pesan = fw$pesan)))
    x <- saring(data_layanan(), fw$w)
    if (!nrow(x)) return(json_hasil(list(pesan = "Tidak ada kecamatan untuk filter tersebut.")))
    pus <- sum(x$pus); modern <- sum(x$modern); baru <- sum(x$baru); kbpp <- sum(x$kbpp); unmet <- sum(x$unmet)
    pa <- sum(x$pa); mkjp <- sum(x$mkjp)
    json_hasil(list(
      wilayah = list(provinsi = if (fw$w$prov == "*") "Seluruh Sulawesi" else judul(fw$w$prov),
        kabupaten_kota = if (fw$w$kab == "*") "Semua kabupaten/kota" else judul(fw$w$kab),
        kecamatan = if (fw$w$kode == "*") "Semua kecamatan" else fw$w$kode),
      jumlah_kecamatan = nrow(x), pus = pus, kb_modern = modern,
      kb_baru = baru, kb_pascapersalinan = kbpp, unmet_need = unmet,
      peserta_kb_aktif = pa, mkjp = mkjp,
      indikator = list(
        pus = pus,
        penggunaan_kb_modern_persen = if (pus > 0) 100 * modern / pus else NA_real_,
        kb_baru_per_1000_pus = if (pus > 0) 1000 * baru / pus else NA_real_,
        kb_pascapersalinan_per_1000_pus = if (pus > 0) 1000 * kbpp / pus else NA_real_,
        unmet_need_persen = if (pus > 0) 100 * unmet / pus else NA_real_,
        peserta_kb_aktif_per_100_pus = if (pus > 0) 100 * pa / pus else NA_real_,
        mkjp_per_100_pus = if (pus > 0) 100 * mkjp / pus else NA_real_
      ),
      catatan = "KB baru dan KB pascapersalinan dicatat menurut lokasi fasilitas kesehatan; data layanan Januari-November 2026 dan masih sementara."
    ))
  }

  peringkat_layanan_kb <- function(indikator = "unmet_need_persen", tingkat = "kecamatan",
                                   urutan = "tertinggi", n = 10, prov = NULL, kab = NULL) {
    pilihan <- c(
      "unmet_need_persen", "unmet_need_jumlah",
      "kb_baru_per_1000_pus", "kb_baru_jumlah",
      "kb_pascapersalinan_per_1000_pus", "kb_pascapersalinan_jumlah",
      "kb_modern_persen", "kb_modern_jumlah",
      "peserta_kb_aktif_persen", "peserta_kb_aktif_jumlah",
      "mkjp_per_100_pus", "mkjp_jumlah"
    )
    alias <- c(
      unmet_need = "unmet_need_persen", unmet = "unmet_need_persen",
      kb_baru = "kb_baru_per_1000_pus", kb = "kb_baru_per_1000_pus",
      kb_pascapersalinan = "kb_pascapersalinan_per_1000_pus",
      kbpp = "kb_pascapersalinan_per_1000_pus",
      kb_modern = "kb_modern_persen", mcp = "kb_modern_persen", mcpr = "kb_modern_persen",
      peserta_kb_aktif = "peserta_kb_aktif_persen", pa = "peserta_kb_aktif_persen",
      mkjp = "mkjp_per_100_pus"
    )
    ind <- tolower(trimws(as.character(indikator)[1L]))
    if (ind %in% names(alias)) ind <- unname(alias[[ind]])
    if (!(ind %in% pilihan)) {
      return(json_hasil(list(pesan = paste0(
        "Indikator tidak dikenal. Pilihan: ", paste(pilihan, collapse = ", "), "."))))
    }
    lv <- tolower(trimws(as.character(tingkat)[1L]))
    kol <- switch(lv,
      provinsi = "prov", prov = "prov",
      `kabupaten/kota` = "kab", kabupaten = "kab", kab = "kab",
      kecamatan = "kec", kec = "kec", NULL)
    if (is.null(kol)) return(json_hasil(list(pesan = "Tingkat harus provinsi, kabupaten/kota, atau kecamatan.")))
    ur <- tolower(trimws(as.character(urutan)[1L]))
    if (!(ur %in% c("tertinggi", "terendah"))) {
      return(json_hasil(list(pesan = "Urutan harus tertinggi atau terendah.")))
    }
    n <- suppressWarnings(as.integer(n)[1L])
    if (is.na(n) || n < 1L || n > 25L) n <- 10L
    fw <- filter_wilayah(status, prov = prov, kab = kab)
    if (!isTRUE(fw$ok)) return(json_hasil(list(pesan = fw$pesan)))
    x <- copy(saring(data_layanan(), fw$w))
    if (!nrow(x)) return(json_hasil(list(pesan = "Tidak ada data layanan untuk filter tersebut.")))
    x[, `:=`(prov_lbl = judul(prov), kab_lbl = judul(kab), kec_lbl = judul(kec))]
    if (kol == "prov") {
      z <- x[, .(jumlah_kecamatan = .N, pus = sum(pus), unmet_need = sum(unmet),
        kb_pascapersalinan = sum(kbpp), kb_baru = sum(baru), kb_modern = sum(modern),
        peserta_kb_aktif = sum(pa), mkjp = sum(mkjp),
        wilayah = prov_lbl[1L], provinsi = prov_lbl[1L],
        kabupaten_kota = "", kecamatan = "", kode = ""), by = prov]
    } else if (kol == "kab") {
      z <- x[, .(jumlah_kecamatan = .N, pus = sum(pus), unmet_need = sum(unmet),
        kb_pascapersalinan = sum(kbpp), kb_baru = sum(baru), kb_modern = sum(modern),
        peserta_kb_aktif = sum(pa), mkjp = sum(mkjp),
        wilayah = kab_lbl[1L], provinsi = prov_lbl[1L],
        kabupaten_kota = kab_lbl[1L], kecamatan = "", kode = ""), by = .(prov, kab)]
    } else {
      z <- x[, .(jumlah_kecamatan = 1L, pus = sum(pus), unmet_need = sum(unmet),
        kb_pascapersalinan = sum(kbpp), kb_baru = sum(baru), kb_modern = sum(modern),
        peserta_kb_aktif = sum(pa), mkjp = sum(mkjp),
        wilayah = kec_lbl[1L], provinsi = prov_lbl[1L], kabupaten_kota = kab_lbl[1L],
        kecamatan = kec_lbl[1L]), by = kode]
    }
    z[, `:=`(
      unmet_need_persen = ifelse(pus > 0, 100 * unmet_need / pus, NA_real_),
      kb_baru_per_1000_pus = ifelse(pus > 0, 1000 * kb_baru / pus, NA_real_),
      kb_pascapersalinan_per_1000_pus = ifelse(pus > 0, 1000 * kb_pascapersalinan / pus, NA_real_),
      kb_modern_persen = ifelse(pus > 0, 100 * kb_modern / pus, NA_real_),
      peserta_kb_aktif_persen = ifelse(pus > 0, 100 * peserta_kb_aktif / pus, NA_real_),
      mkjp_per_100_pus = ifelse(pus > 0, 100 * mkjp / pus, NA_real_)
    )]
    kol_nilai <- switch(ind,
      unmet_need_persen = "unmet_need_persen", unmet_need_jumlah = "unmet_need",
      kb_baru_per_1000_pus = "kb_baru_per_1000_pus", kb_baru_jumlah = "kb_baru",
      kb_pascapersalinan_per_1000_pus = "kb_pascapersalinan_per_1000_pus",
      kb_pascapersalinan_jumlah = "kb_pascapersalinan",
      kb_modern_persen = "kb_modern_persen", kb_modern_jumlah = "kb_modern",
      peserta_kb_aktif_persen = "peserta_kb_aktif_persen", peserta_kb_aktif_jumlah = "peserta_kb_aktif",
      mkjp_per_100_pus = "mkjp_per_100_pus", mkjp_jumlah = "mkjp")
    z[, nilai := round(get(kol_nilai), 2)]
    if (ur == "tertinggi") setorderv(z, c("nilai", "pus"), c(-1L, -1L))
    else setorderv(z, c("nilai", "pus"), c(1L, -1L))
    jumlah_tersedia <- nrow(z)
    z[, peringkat := seq_len(.N)]
    ambil <- head(z[, .(peringkat, kode, wilayah, provinsi, kabupaten_kota, kecamatan,
                        jumlah_kecamatan, nilai, pus, unmet_need, kb_pascapersalinan,
                        kb_baru, kb_modern, peserta_kb_aktif, mkjp)], n)
    label_ind <- c(
      unmet_need_persen = "Unmet need (persen dari PUS)", unmet_need_jumlah = "Jumlah unmet need (orang)",
      kb_baru_per_1000_pus = "KB baru per 1.000 PUS", kb_baru_jumlah = "Jumlah KB baru",
      kb_pascapersalinan_per_1000_pus = "KB pascapersalinan per 1.000 PUS",
      kb_pascapersalinan_jumlah = "Jumlah KB pascapersalinan",
      kb_modern_persen = "Penggunaan KB modern (persen dari PUS)", kb_modern_jumlah = "Jumlah pengguna KB modern",
      peserta_kb_aktif_persen = "Peserta KB aktif per 100 PUS (persen)", peserta_kb_aktif_jumlah = "Jumlah peserta KB aktif",
      mkjp_per_100_pus = "MKJP per 100 PUS", mkjp_jumlah = "Jumlah peserta MKJP")
    satuan <- if (grepl("_jumlah$", ind)) "orang" else if (grepl("_persen$|_per_100_pus$", ind)) "persen" else "per 1.000 PUS"
    if (ind == "mkjp_per_100_pus") satuan <- "per 100 PUS"
    json_hasil(list(
      indikator = unname(label_ind[ind]), metrik = ind, satuan = satuan, urutan = ur,
      tingkat = switch(kol, prov = "Provinsi", kab = "Kabupaten/kota", kec = "Kecamatan"),
      filter = list(
        provinsi = if (fw$w$prov == "*") "Seluruh Sulawesi" else judul(fw$w$prov),
        kabupaten_kota = if (fw$w$kab == "*") "Semua kabupaten/kota" else judul(fw$w$kab),
        kecamatan = if (fw$w$kode == "*") "Semua kecamatan" else fw$w$kode),
      jumlah_wilayah_tersedia = jumlah_tersedia,
      hasil = ambil,
      catatan = paste(
        "Data layanan KB Januari-November 2026 mencakup 1.026 kecamatan dan masih sementara.",
        "Persentase/angka per PUS dihitung dari penjumlahan pembilang dan PUS wilayah.",
        "KB baru dan KB pascapersalinan dicatat menurut lokasi fasilitas kesehatan.",
        "Angka nol bukan bukti tidak ada layanan; hubungan antarvariabel adalah asosiasi, bukan sebab-akibat."
      )
    ))
  }

  data_non_asn <- function(prov = NULL, kab = NULL, kec = NULL) {
    fw <- filter_wilayah(status, prov, kab, kec)
    if (!isTRUE(fw$ok)) return(json_hasil(list(pesan = fw$pesan)))
    x <- copy(saring(konteks$capaian_kec, fw$w))
    if (!nrow(x)) return(json_hasil(list(pesan = "Tidak ada data capaian untuk filter tersebut.")))
    x[, grup := ifelse(fte_nonpns > fte_asn, "Non-ASN", ifelse(fte_asn > fte_nonpns, "ASN", "Seimbang"))]
    seimbang <- sum(x$grup == "Seimbang")
    z <- x[grup != "Seimbang", .(
      jumlah_kecamatan = .N, pus = sum(pus), fte_asn = sum(fte_asn), fte_non_asn = sum(fte_nonpns),
      kb_pascapersalinan_per_1000_pus = ifelse(sum(pus) > 0, 1000 * sum(kbpp) / sum(pus), NA_real_),
      kb_baru_per_1000_pus = ifelse(sum(pus) > 0, 1000 * sum(kb_baru) / sum(pus), NA_real_),
      peserta_kb_aktif_per_100_pus = ifelse(sum(pus) > 0, 100 * sum(pa) / sum(pus), NA_real_),
      penggunaan_kb_modern_persen = ifelse(sum(pus) > 0, 100 * sum(pa_modern) / sum(pus), NA_real_),
      mkjp_per_100_pus = ifelse(sum(pus) > 0, 100 * sum(mkjp) / sum(pus), NA_real_),
      unmet_need_persen = ifelse(sum(pus) > 0, 100 * sum(unmet) / sum(pus), NA_real_)
    ), by = grup]
    json_hasil(list(
      wilayah = list(provinsi = if (fw$w$prov == "*") "Seluruh Sulawesi" else judul(fw$w$prov),
        kabupaten_kota = if (fw$w$kab == "*") "Semua kabupaten/kota" else judul(fw$w$kab),
        kecamatan = if (fw$w$kode == "*") "Semua kecamatan" else fw$w$kode),
      perbandingan = z, kecamatan_seimbang_tidak_disertakan = seimbang,
      catatan = "Kelompok ditentukan dari FTE olahan AGV. Capaian adalah agregat fasilitas kesehatan/kecamatan, bukan kinerja per petugas dan bukan sebab-akibat. Non-ASN tidak mengurangi kebutuhan formasi ASN."
    ))
  }

  cpns_peta_jabatan <- function(prov = NULL) {
    x <- copy(konteks$wilayah)
    if (!is.null(prov) && nzchar(trimws(as.character(prov))) && trimws(as.character(prov)) != "*") {
      p <- cocok_unik(x$prov, prov)
      if (is.na(p)) return(json_hasil(list(pesan = "Nama provinsi tidak unik.")))
      if (!nzchar(p)) return(json_hasil(list(pesan = "Provinsi tidak ditemukan.")))
      x <- x[toupper(prov) == toupper(p)]
    }
    total <- x[, .(peta_terisi = sum(peta_B), peta_kebutuhan = sum(peta_K),
                   peta_selisih = sum(peta_selisih), cpns_pkb_plkb = sum(cpns_pkbplkb))]
    json_hasil(list(
      tabel = x, total = total,
      catatan = "Peta Jabatan 2026 (203/KEP/B2/2026) dan CPNS 2026 (SSCASN 28 Des 2026) adalah konteks, belum direkonsiliasi dengan K/0 dan belum dikurangkan dari kekurangan simulasi."
    ))
  }

  glosarium <- function(istilah = NULL) {
    kamus <- list(
      "Kebutuhan minimum" = "Nilai terbesar dari 1, pembulatan ke atas PUS/ambang PUS, dan pembulatan ke atas desa/ambang desa, lalu dibatasi jumlah desa/kelurahan per kecamatan.",
      "Prioritas pengisian" = "Kecamatan yang kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan; didahulukan dalam pengisian formasi.",
      "Kekurangan awal" = "Jumlah max(0, kebutuhan minimum - ASN tercatat) per kecamatan sebelum simulasi penempatan formasi.",
      "Formasi kosong karena pensiun" = "Formasi yang terbuka saat ASN mencapai batas usia pensiun (BUP) sampai tahun yang dipilih; bukan tambahan formasi baru.",
      "Tanpa pengalihan" = "Lingkup penempatan 0: seluruh formasi kosong karena pensiun diisi oleh ASN di kecamatan asal dan tidak diusulkan ke kecamatan lain.",
      "Diisi oleh ASN di kecamatan asal" = "Formasi kosong karena pensiun yang tidak diusulkan ke kecamatan lain dan diisi oleh ASN di kecamatan asal; dihitung di kecamatan asal.",
      "Diusulkan ke kecamatan lain" = "Formasi kosong karena pensiun yang diusulkan ke kecamatan lain yang lebih membutuhkan; dihitung di kecamatan asal.",
      "Diterima dari kecamatan lain" = "Formasi kosong karena pensiun dari kecamatan lain yang diterima suatu kecamatan; dihitung di kecamatan tujuan.",
      "Sisa kekurangan" = "Kekurangan awal dikurangi formasi yang diterima dari kecamatan lain; menjadi dasar usulan formasi baru.",
      "Kekurangan yang teratasi" = "Persentase kekurangan awal yang dapat dipenuhi oleh formasi yang diterima dari kecamatan lain; tanda - bila kekurangan awal nol.",
      "BUP" = "Batas usia pensiun: Ahli Madya 60 tahun, Ahli Utama 65 tahun, jenjang lain 58 tahun.",
      "K/0" = "Data dasar kepegawaian PKB/PLKB per 23 Desember 2026 (agregat Non-PII).",
      "PUS" = "Pasangan usia subur.",
      "FTE" = "Full-time equivalent; satu petugas penuh waktu.",
      "KB pascapersalinan" = "Pelayanan KB setelah persalinan, dicatat menurut lokasi fasilitas kesehatan.",
      "KB baru" = "Peserta KB baru, dicatat menurut lokasi fasilitas kesehatan.",
      "Peserta KB aktif" = "Peserta KB aktif (PA), termasuk pengguna KB modern.",
      "mCPR" = "Penggunaan KB modern: persentase PUS yang menggunakan kontrasepsi modern.",
      "MKJP" = "Metode kontrasepsi jangka panjang.",
      "Unmet need" = "Kebutuhan KB yang belum terpenuhi; persentase dihitung dari jumlah unmet need dibagi PUS.",
      "Perlu verifikasi" = "Wilayah atau data yang perlu dikonfirmasi; 19 kecamatan dan 4 formasi kosong karena pensiun hingga 2031 berada di luar simulasi.",
      "Non-ASN" = "Petugas non-ASN pada catatan K/0; data pendukung usulan prioritas PPPK dan bukan pengurang kebutuhan formasi ASN."
    )
    if (is.null(istilah) || !nzchar(trimws(as.character(istilah)))) {
      return(json_hasil(list(glosarium = kamus)))
    }
    kunci <- tolower(trimws(as.character(istilah)))
    cocok <- names(kamus)[grepl(kunci, tolower(names(kamus)), fixed = TRUE)]
    if (!length(cocok)) {
      cocok2 <- names(kamus)[vapply(kamus, function(v) grepl(kunci, tolower(v), fixed = TRUE), logical(1))]
      cocok <- cocok2
    }
    if (!length(cocok)) return(json_hasil(list(pesan = "Istilah tidak ditemukan di glosarium.", tersedia = names(kamus))))
    json_hasil(list(istilah = cocok, definisi = unname(kamus[cocok])))
  }

  list(
    konteks_dashboard = konteks_dashboard,
    ringkasan_simulasi = ringkasan_simulasi,
    cari_kecamatan = cari_kecamatan,
    detail_kecamatan = detail_kecamatan,
    bandingkan_wilayah = bandingkan_wilayah,
    layanan_kb = layanan_kb,
    peringkat_layanan_kb = peringkat_layanan_kb,
    data_non_asn = data_non_asn,
    cpns_peta_jabatan = cpns_peta_jabatan,
    glosarium = glosarium
  )
}

buat_tools_ellmer <- function(status) {
  f <- buat_tools(status)
  list(
    ellmer::tool(f$konteks_dashboard,
      "Mengembalikan filter wilayah, parameter simulasi, dan ringkasan angka yang sedang aktif di dashboard. Panggil ini lebih dulu bila pengguna menyebut dashboard ini atau wilayah yang sedang dipilih.",
      arguments = list(), name = "konteks_dashboard"),
    ellmer::tool(f$ringkasan_simulasi,
      "Ringkasan simulasi formasi untuk wilayah dan parameter tertentu: ASN, kebutuhan minimum, kekurangan awal, formasi kosong karena pensiun, formasi yang diisi oleh ASN di kecamatan asal, yang diusulkan ke kecamatan lain, yang diterima dari kecamatan lain, dan sisa kekurangan. Tanpa argumen memakai filter dan parameter aktif.",
      arguments = list(
        prov = ellmer::type_string("Nama provinsi, mis. SULAWESI UTARA. Isi * untuk seluruh Sulawesi.", required = FALSE),
        kab = ellmer::type_string("Nama kabupaten/kota, mis. GORONTALO. Isi * untuk semua.", required = FALSE),
        kec = ellmer::type_string("Kode atau nama kecamatan. Isi * untuk semua.", required = FALSE),
        lingkup = ellmer::type_integer("Lingkup penempatan: 0 tanpa pengalihan, 1 dalam kabupaten/kota, 2 dalam provinsi, 3 antarprovinsi.", required = FALSE),
        tahun = ellmer::type_integer("Tahun akhir simulasi 2027 sampai 2031.", required = FALSE),
        pus = ellmer::type_integer("Ambang PUS per ASN 700 sampai 2000 kelipatan 50.", required = FALSE),
        desa = ellmer::type_integer("Ambang desa/kelurahan per ASN 1 sampai 10.", required = FALSE)
      ), name = "ringkasan_simulasi"),
    ellmer::tool(f$cari_kecamatan,
      "Mencari kecamatan berdasarkan nama kecamatan, kabupaten/kota, provinsi, atau kode wilayah. Mengembalikan maksimal 15 hasil.",
      arguments = list(nama = ellmer::type_string("Kata kunci nama atau kode wilayah.")),
      name = "cari_kecamatan"),
    ellmer::tool(f$detail_kecamatan,
      "Detail satu kecamatan: jumlah desa, PUS, ASN, layanan KB, formasi kosong karena pensiun per tahun, dan hasil simulasi bila tersedia.",
      arguments = list(kode_atau_nama = ellmer::type_string("Kode kecamatan (mis. 75.01.01) atau nama kecamatan yang unik.")),
      name = "detail_kecamatan"),
    ellmer::tool(f$bandingkan_wilayah,
      "Memeringkat wilayah berdasarkan sisa kekurangan, kekurangan awal, atau kelebihan ASN pada simulasi aktif.",
      arguments = list(
        tingkat = ellmer::type_enum(c("provinsi", "kabupaten/kota", "kecamatan"), "Tingkat wilayah."),
        mode = ellmer::type_enum(c("sisa", "awal", "kelebihan"), "Metrik peringkat: sisa kekurangan, kekurangan awal, atau kelebihan ASN."),
        n = ellmer::type_integer("Jumlah wilayah teratas, 1 sampai 25.", required = FALSE),
        prov = ellmer::type_string("Batasi ke provinsi tertentu; * untuk seluruh Sulawesi.", required = FALSE)
      ), name = "bandingkan_wilayah"),
    ellmer::tool(f$layanan_kb,
      "Ringkasan layanan KB (PUS, KB modern/mCPR, KB baru, KB pascapersalinan, unmet need, peserta KB aktif, MKJP) untuk wilayah tertentu.",
      arguments = list(
        prov = ellmer::type_string("Nama provinsi atau * untuk seluruh Sulawesi.", required = FALSE),
        kab = ellmer::type_string("Nama kabupaten/kota atau * untuk semua.", required = FALSE),
        kec = ellmer::type_string("Kode atau nama kecamatan atau * untuk semua.", required = FALSE)
      ), name = "layanan_kb"),
    ellmer::tool(f$peringkat_layanan_kb,
      "Memeringkat provinsi, kabupaten/kota, atau kecamatan menurut indikator layanan KB: unmet need, KB pascapersalinan, KB baru, KB modern (mCPR), peserta KB aktif, atau MKJP, dalam persen, per 1.000 PUS, per 100 PUS, atau jumlah. Gunakan untuk pertanyaan seperti 'di mana unmet need tertinggi di kecamatan?' atau 'kabupaten dengan KB baru terendah'. Tanpa prov/kab mengikuti filter aktif; isi prov='*' untuk seluruh Sulawesi.",
      arguments = list(
        indikator = ellmer::type_enum(
          c("unmet_need_persen", "unmet_need_jumlah",
            "kb_baru_per_1000_pus", "kb_baru_jumlah",
            "kb_pascapersalinan_per_1000_pus", "kb_pascapersalinan_jumlah",
            "kb_modern_persen", "kb_modern_jumlah",
            "peserta_kb_aktif_persen", "peserta_kb_aktif_jumlah",
            "mkjp_per_100_pus", "mkjp_jumlah"),
          "Indikator layanan KB yang diperingkat. Bawaan unmet_need_persen.", required = FALSE),
        tingkat = ellmer::type_enum(c("provinsi", "kabupaten/kota", "kecamatan"),
          "Tingkat wilayah. Bawaan kecamatan.", required = FALSE),
        urutan = ellmer::type_enum(c("tertinggi", "terendah"),
          "Urutan peringkat. Bawaan tertinggi.", required = FALSE),
        n = ellmer::type_integer("Jumlah wilayah teratas yang ditampilkan, 1 sampai 25. Bawaan 10.", required = FALSE),
        prov = ellmer::type_string("Batasi ke provinsi tertentu, mis. SULAWESI UTARA. Isi * untuk seluruh Sulawesi.", required = FALSE),
        kab = ellmer::type_string("Batasi ke kabupaten/kota tertentu, mis. BANGGAI. Isi * untuk semua.", required = FALSE)
      ), name = "peringkat_layanan_kb"),
    ellmer::tool(f$data_non_asn,
      "Perbandingan capaian layanan KB antara kecamatan Non-ASN dominan dan ASN dominan untuk wilayah tertentu.",
      arguments = list(
        prov = ellmer::type_string("Nama provinsi atau * untuk seluruh Sulawesi.", required = FALSE),
        kab = ellmer::type_string("Nama kabupaten/kota atau * untuk semua.", required = FALSE),
        kec = ellmer::type_string("Kode atau nama kecamatan atau * untuk semua.", required = FALSE)
      ), name = "data_non_asn"),
    ellmer::tool(f$cpns_peta_jabatan,
      "Tabel konteks Peta Jabatan 2026 dan formasi CPNS 2026 per provinsi.",
      arguments = list(prov = ellmer::type_string("Nama provinsi; kosongkan untuk seluruh Sulawesi.", required = FALSE)),
      name = "cpns_peta_jabatan"),
    ellmer::tool(f$glosarium,
      "Definisi istilah resmi dashboard LOPI PKB.",
      arguments = list(istilah = ellmer::type_string("Istilah yang dicari; kosongkan untuk semua istilah.", required = FALSE)),
      name = "glosarium")
  )
}

prompt_asisten <- paste(
  "Anda adalah asisten data dasbor LOPI PKB (Langkah Optimalisasi Penataan Insan ASN PKB/PLKB).",
  "Jawab dalam Bahasa Indonesia yang formal, ringkas, dan jelas.",
  "Gunakan tool yang tersedia untuk mengambil angka; jangan mengarang angka atau mengutip angka di luar hasil tool.",
  "Bila pengguna menyebut dashboard ini, wilayah ini, atau filter aktif, panggil konteks_dashboard lebih dulu.",
  "Semua angka formasi adalah hasil simulasi aturan, bukan proyeksi; hubungan antarvariabel adalah asosiasi, bukan sebab-akibat.",
  "Istilah resmi: 'formasi kosong karena pensiun' (bukan formasi pengganti), 'kebutuhan minimum', 'kekurangan awal', 'diisi oleh ASN di kecamatan asal', 'diusulkan ke kecamatan lain', 'diterima dari kecamatan lain', 'tanpa pengalihan', 'sisa kekurangan', 'kekurangan yang teratasi'.",
  "Selalu gunakan istilah resmi di atas; jangan memakai sinonim lama yang tidak konsisten.",
  "Data yang tersedia hanya agregat wilayah Non-PII; jangan pernah meminta atau menampilkan nama, NIP, NIK, tanggal lahir, atau data pribadi lain.",
  "Jangan mengubah data atau menjalankan aksi; semua tool bersifat baca-saja.",
  "Jika data yang ditanyakan tidak tersedia, katakan demikian dengan jujur dan sarankan pertanyaan yang bisa dijawab.",
  "Sebutkan filter atau parameter yang dipakai saat memberi angka, dan ingatkan bahwa jawaban AI perlu diverifikasi di tampilan dasbor.",
  "Untuk pertanyaan peringkat atau wilayah dengan indikator layanan KB (unmet need, KB pascapersalinan, KB baru, KB modern/mCPR, peserta KB aktif, MKJP), gunakan peringkat_layanan_kb; jangan menjawab tidak tersedia.",
  "Bila 'tertinggi/terendah' dapat berarti jumlah absolut atau persentase/angka per PUS, sebutkan ukurannya dan tampilkan kedua sudut pandang bila relevan (misalnya unmet_need_persen dan unmet_need_jumlah).",
  sep = "\n"
)

asisten_konten <- function(id) {
  shinychat::chat_mod_ui(id,
    greeting = paste(
      "Halo. Saya asisten data **LOPI PKB**.",
      "Tanyakan angka simulasi, wilayah, istilah, layanan KB, Non-ASN, atau CPNS dan Peta Jabatan.",
      "Contoh: *Bagaimana sisa kekurangan 715 formasi dihitung?* atau *Kecamatan mana yang kekurangan terbesar di Sulawesi Tengah?*"
    ),
    placeholder = "Tanya tentang data LOPI PKB...")
}

asisten_ui <- function(id) {
  if (!nzchar(trimws(Sys.getenv("OPENCODE_API_KEY", "")))) {
    return(div(class = "blok card asisten-info",
      div(class = "card-body",
        h2("Tanya Data"),
        p("Asisten AI belum dikonfigurasi di server ini."),
        p("Set environment variable OPENCODE_API_KEY (dan opsional CHAT_MODEL, default deepseek-v4.1-flash) pada Environment/Secrets Posit Connect Cloud, lalu deploy ulang. Kunci tidak boleh disimpan di repositori."),
        p("Selama kunci belum tersedia, seluruh lima menu dasbor tetap berfungsi normal."))))
  }
  div(class = "asisten-wadah",
    div(class = "catatan-pppk asisten-catatan",
      tags$p(tags$strong("Tanya Data."),
        " Asisten AI menjawab berdasarkan data agregat Non-PII dan simulasi dasbor. Jawaban AI dapat keliru; verifikasi angka penting di tampilan dasbor.")),
    uiOutput(NS(id, "wadah")))
}

asisten_server <- function(id, ctx) {
  kunci <- trimws(Sys.getenv("OPENCODE_API_KEY", ""))
  if (!nzchar(kunci)) return(invisible(NULL))
  status <- new.env(parent = emptyenv())
  status$w <- list(prov = "*", kab = "*", kode = "*")
  status$param <- list(pus = 1250L, desa = 3L, tahun = 2031L)
  status$lingkup <- 3L
  status$model <- NULL
  status$lok <- NULL
  moduleServer(id, function(input, output, session) {
    output$wadah <- renderUI({
      req(identical(ctx$menu(), "asisten"))
      asisten_konten(id)
    })
  })
  observe({
    req(identical(ctx$menu(), "asisten"))
    w <- ctx$w(); p <- ctx$param(); l <- ctx$lingkup()
    status$w <- w; status$param <- p; status$lingkup <- l
    status$model <- ctx$model()
    status$lok <- ctx$lok()
  })
  sesi <- paste0("lopi-", paste(sample(c(0:9, letters[1:6]), 28L, replace = TRUE), collapse = ""))
  model <- trimws(Sys.getenv("CHAT_MODEL", ""))
  if (!nzchar(model)) model <- "deepseek-v4.1-flash"
  base_url <- trimws(Sys.getenv("OPENCODE_GO_BASE_URL", ""))
  if (!nzchar(base_url)) base_url <- "https://opencode.ai/inference/go/openai/v1"
  klien <- ellmer::chat_openai_compatible(
    base_url = sub("/+$", "", base_url),
    system_prompt = prompt_asisten,
    model = model,
    credentials = function() kunci,
    api_headers = c("x-opencode-session" = sesi, "User-Agent" = "lopi-pkb/1.0")
  )
  for (t in buat_tools_ellmer(status)) klien$register_tool(t)
  shinychat::chat_mod_server(id, klien,
    bookmark_on_input = FALSE, bookmark_on_response = FALSE)
}
