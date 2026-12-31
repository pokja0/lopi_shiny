# Dari dashboard-shiny, jalankan Rscript --vanilla tests/uji_simulasi.R.
suppressPackageStartupMessages({ library(data.table) })
setDTthreads(2)
source("R/data.R")
asal <- copy(basis)
stopifnot(nrow(wilayah)==1026,uniqueN(wilayah$kode)==1026,nrow(basis)==1007,
          uniqueN(basis$kab)==81, sum(wilayah$verifikasi!="")==19,
          sum(basis$asn)==3747,
          nrow(batas$kec)==1026, all(nzchar(batas$kec$path)),
          nrow(batas$prov)==6, all(nzchar(batas$prov$path)))
acuan <- hitung(basis,1000,5,3,2031)
d <- acuan$d
stopifnot(sum(d$perlu)==3490, sum(d$bup)==736, sum(d$tetap)==388, sum(d$alih)==348,
          identical(tabulate(acuan$arus$tahap),c(75L,120L,153L)),
          sum(d$awal>0)==341, sum(d$sisa>0)==134, sum(d$sisa)==245,
          all(colSums(acuan$kurang)==c(593,443,393,350,291,245)),
          all(d$akhir==d$asn-d$alih+d$masuk),sum(d$akhir)==3747,
          all(d$perlu<=d$desa), all(d$prioritas==(d$butuh_pus>d$desa)),
          sum(d$sisa[d$prioritas])==0)
stopifnot(d[prov=="SULAWESI UTARA",sum(sisa)]==239,
          d[prov=="SULAWESI BARAT",sum(alih-masuk)]==34,
          d[kab=="WAJO",sum(alih)]==30, d[kab=="KOTA MAKASSAR",sum(masuk)]==18,
          arus_kab(acuan,list(kab="WAJO"))[dari=="WAJO" & ke=="KOTA MAKASSAR",sum(formasi)]==6)
stopifnot(nrow(keputusan(ringkas(d,c("prov","kab"))))==81,
          nrow(saring(konteks$non,list(kode=konteks$non$kode[1])))==1,
          sum(konteks$non$mandiri)==76591, sum(konteks$non$desa_non)==364,
          all(konteks$rawan[,sum(rawan),tahun][order(tahun)]$V1==c(225,715,1163)),
          sum(konteks$wilayah$peta_selisih)==2588, sum(konteks$wilayah$cpns_pkbplkb)==98,
          round(sum(wilayah$modern)/sum(wilayah$pus)*100,2)==66.45)
stopifnot(all(vapply(0:3,function(i)sum(hitung(basis,1000,5,i,2031)$d$sisa),numeric(1))==
                c(593,497,380,245)))
for (th in 2027:2031) {
  m <- hitung(basis,1000,5,3,th)
  stopifnot(all(m$d$sisa==acuan$kurang[,as.character(th)]),
            all(m$d$bup==rowSums(bup_tahunan(basis,th))))
}
# Uji kepekaan tabel skenario.
scenarios <- data.table(P=c(800,1200,1500,1000,1000,1000,1000),
           D=c(5,5,5,3,4,6,9),awal=c(849,467,386,1122,732,515,448),
           sisa=c(603,62,0,870,414,150,71))
for (i in seq_len(nrow(scenarios))) {
  u <- scenarios[i]
  y <- hitung(basis,u$P,u$D,3,2031)$d
  stopifnot(sum(y$awal)==u$awal,sum(y$sisa)==u$sisa)
}
# Batas kapasitas desa/kelurahan dan prioritas pengisian.
b <- kebutuhan_asn(basis[kec=="BIRINGKANAYA"],1250,3)
stopifnot(b$dari_pus==22, b$minimum==11, isTRUE(b$terbatas))
m_def <- hitung(basis,1250,3,3,2031)
d_def <- m_def$d
stopifnot(sum(d_def$perlu)==4136, sum(d_def$awal)==1014, sum(d_def$sisa)==715,
          sum(d_def$alih)==299, sum(d_def$tetap)==437,
          sum(d_def$prioritas)==14, sum(d_def$sisa[d_def$prioritas])==0,
          all(colSums(m_def$kurang)==c(1014,874,834,798,750,715)))
bir <- d_def[kec=="BIRINGKANAYA"]
stopifnot(nrow(bir)==1, bir$perlu==11, bir$butuh_pus==22, bir$awal==1,
          bir$masuk==1, bir$sisa==0, isTRUE(bir$prioritas))
stopifnot(isTRUE(all.equal(as.data.frame(asal),as.data.frame(basis),check.attributes=FALSE)))
nama_wilayah <- unique(c(wilayah$prov, wilayah$kab, wilayah$kec))
stopifnot(identical(judul(nama_wilayah), tools::toTitleCase(tolower(nama_wilayah))))
for (pus in rentang_pus) {
  for (desa in rentang_desa) {
    hasil <- hitung(basis,pus,desa,3,2031)$d
    stopifnot(all(hasil$perlu==pmin(basis$desa,pmax(1,ceiling(basis$pus/pus),ceiling(basis$desa/desa)))))
  }
}
cat("Lulus: acuan, 4 lingkup, 5 tahun, variasi ambang, batas desa, prioritas, jalur, peta, BUP dan konteks.\n")
