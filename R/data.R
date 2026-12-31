# Logika murni. Indeks asal dan tujuan hanya bermakna pada urutan tabel masukan.
wilayah <- readRDS("data/kecamatan.rds")
basis <- wilayah[verifikasi == ""]
batas <- readRDS("data/batas.rds")
konteks <- readRDS("data/konteks.rds")
stopifnot(nrow(basis) == 1007L, identical(wilayah$kode, batas$kec$kode))
rentang_pus <- c(700L,2000L)
# Rentang ambang desa/kelurahan per ASN pada panel simulasi.
rentang_desa <- c(1L,10L)
lingkup_nama <- c("Tanpa pengalihan", "Dalam kabupaten/kota", "Dalam provinsi", "Antarprovinsi")
jalur <- c("Satu kabupaten/kota", "Lintas kabupaten/kota", "Lintas provinsi")
pihak <- c("Pemda dan OPD", "Perwakilan BKKBN provinsi dan Pemda",
           "Dua eselon II, koordinasi BKN dan KemenPANRB")
angka <- function(x, des=0) {
  ifelse(is.na(x), "\u2014", formatC(x, format="f", digits=des, big.mark=".", decimal.mark=","))
}
persen <- function(n, d, des=1) {
  ifelse(is.na(d) | d == 0, "\u2014", paste0(angka(100*n/d, des), "%"))
}
# Title case cepat; hasil identik dengan tools::toTitleCase(tolower(x))
# untuk seluruh nama wilayah, tetapi jauh lebih cepat saat dipanggil per ribuan baris.
judul <- function(x) {
  x <- as.character(x)
  gsub("(^|[\\(\\)[:space:]-])([[:alpha:]])", "\\1\\U\\2", tolower(x), perl = TRUE)
}
nama_pilihan <- function(x, semua) {
  nilai <- sort(unique(x))
  setNames(c("*",nilai), c(semua,judul(nilai)))
}
saring <- function(d, w) {
  z <- rep(TRUE,nrow(d))
  for (kol in intersect(names(w),names(d))) {
    if (w[[kol]] != "*") z <- z & d[[kol]] == w[[kol]]
  }
  d[z]
}
kebutuhan_asn <- function(d, pus, desa) {
  dari_pus <- ceiling(d$pus / pus)
  dari_desa <- ceiling(d$desa / desa)
  # Satu kelurahan/desa paling banyak dipegang satu PKB: kebutuhan minimum
  # tidak dapat melebihi jumlah desa/kelurahan kecamatan.
  minimum <- pmin(d$desa, pmax(1, dari_pus, dari_desa))
  list(dari_pus=dari_pus, dari_desa=dari_desa, minimum=minimum,
       terbatas=dari_pus > d$desa)
}
# Adaptasi skrip/fungsi_kursi.R (ide 03 varian Claude). Simpan lintasan
# tiap kecamatan agar filter tidak menghilangkan aliran dari luar wilayah.
hitung <- function(d, pus, desa, lingkup, tahun) {
  stopifnot(pus >= rentang_pus[1], pus <= rentang_pus[2],
            desa %in% seq.int(rentang_desa[1],rentang_desa[2]),
            lingkup %in% 0:3, tahun %in% 2027:2031)
  n <- nrow(d)
  kb <- kebutuhan_asn(d,pus,desa)
  butuh <- kb$minimum
  prioritas <- kb$terbatas
  stok <- as.numeric(d$asn)
  kab <- match(paste(d$prov,d$kab), unique(paste(d$prov,d$kab)))
  prov <- match(d$prov,unique(d$prov))
  lon <- d$lon; lat <- d$lat
  th <- 2027:tahun
  kurang <- matrix(0, n, length(th)+1, dimnames=list(NULL,2026:tahun))
  kurang[,1] <- pmax(0,butuh-stok)
  bup <- integer(n)
  arus <- vector("list",length(th))
  for (t in seq_along(th)) {
    thn <- th[t]
    pensiun <- d[[paste0("k",thn-2000)]]
    if (t == 1L) pensiun <- pensiun + d$k26
    bup <- bup + pensiun
    bebas <- pmin(pensiun, pmax(0,stok-butuh))
    stok <- stok - bebas
    asal <- rep(seq_len(n),bebas)
    tujuan <- tahap <- integer(length(asal))
    # Selesaikan seluruh alokasi lokal dahulu, baru perluas lingkup.
    for (j in seq_len(lingkup)) {
      for (a in which(tujuan == 0L)) {
        s <- asal[a]
        bisa <- stok < butuh
        if (j == 1L) bisa <- bisa & kab == kab[s]
        if (j == 2L) bisa <- bisa & prov == prov[s]
        k <- which(bisa)
        if (!length(k)) next
        # Utamakan kecamatan prioritas kapasitas PUS; di dalam kelompok itu
        # pilih tujuan terdekat dari kecamatan asal, lalu rasio kebutuhan/stok,
        # PUS terbesar, dan urutan data sumber.
        dx <- (lon[k]-lon[s])*cos(lat[s]*pi/180)
        dy <- lat[k]-lat[s]
        jarak <- sqrt(dx*dx+dy*dy)
        rasio <- butuh[k]/pmax(stok[k],0.5)
        ord <- order(!prioritas[k],jarak,-rasio,-d$pus[k],k)
        r <- k[ord[1L]]
        tujuan[a] <- r
        tahap[a] <- j
        stok[r] <- stok[r]+1
      }
    }
    # Kuota yang belum memperoleh tujuan dikembalikan ke asal.
    stok <- stok + tabulate(asal[tujuan==0L],nbins=n)
    arus[[t]] <- data.table(tahun=rep(thn,length(asal)),asal,tujuan,tahap)[tujuan>0L]
    kurang[,t+1] <- pmax(0,butuh-stok)
  }
  a <- rbindlist(arus)
  hasil <- d[,.(prov,kab,kec,kode,desa,pus,asn,butuh_pus=kb$dari_pus,prioritas=prioritas)]
  hasil[, `:=`(perlu=butuh,bup=bup,akhir=stok,alih=tabulate(a$asal,n),
             masuk=tabulate(a$tujuan,n),awal=kurang[,1],sisa=kurang[,ncol(kurang)])]
  hasil[, tetap := bup-alih]
  stopifnot(sum(stok)==sum(d$asn), all(stok>=pmin(butuh,d$asn)), all(hasil$tetap>=0),
            all(hasil$awal-hasil$sisa==hasil$masuk))
  list(d=hasil,arus=a,kurang=kurang)
}
# Pengukuran penurunan mengacu pada penerima. ALIH dihitung di wilayah asal.
ringkas <- function(d, kol) {
  d[,.(asn=sum(asn),perlu=sum(perlu),bup=sum(bup),tetap=sum(tetap),alih=sum(alih),
       masuk=sum(masuk),awal=sum(awal),sisa=sum(sisa)),by=kol]
}
arus_kab <- function(model, w) {
  a <- model$arus
  d <- model$d
  di <- d$kode %in% saring(d,w)$kode
  arah <- ifelse(di[a$asal] & di[a$tujuan],"Internal",ifelse(di[a$asal],"Keluar","Masuk"))
  x <- data.table(tahun=a$tahun, dari=d$kab[a$asal], prov_asal=d$prov[a$asal],
                  ke=d$kab[a$tujuan], prov_tujuan=d$prov[a$tujuan], tahap=a$tahap,
                  arah=as.character(arah),pilih=di[a$asal]|di[a$tujuan])
  x[pilih==TRUE, .(formasi=.N), by=.(tahun,prov_asal,dari,prov_tujuan,ke,tahap,arah)][order(tahun,-formasi,dari,ke)]
}
# Rincian mengikuti gelombang simulasi: 2027 mencakup BUP hingga 2026.
bup_tahunan <- function(d, tahun) {
  kolom <- paste0("k", (2027:tahun) - 2000L)
  x <- as.matrix(d[, ..kolom])
  x[, 1L] <- x[, 1L] + d$k26
  colnames(x) <- 2027:tahun
  x
}
label_formasi <- c(
  asn="ASN tercatat", perlu="Kebutuhan minimum", bup="Formasi kosong karena pensiun",
  tetap="Diisi oleh ASN di kecamatan asal",
  alih="Diusulkan ke kecamatan lain",
  masuk="Diterima dari kecamatan lain",
  awal="Kekurangan awal", sisa="Sisa kekurangan"
)

keputusan <- function(x) {
  wilayah <- x[, .(Provinsi=judul(prov), `Kabupaten/kota`=judul(kab))]
  if ("kec" %in% names(x)) wilayah[, Kecamatan := judul(x$kec)]
  kolom <- names(label_formasi)
  hasil <- cbind(wilayah, x[, ..kolom])
  setnames(hasil, kolom, unname(label_formasi))
  if ("verifikasi" %in% names(x)) hasil[, Verifikasi := x$verifikasi]
  hasil
}
