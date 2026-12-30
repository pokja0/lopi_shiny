analisis_ui <- function(id) {
  ns <- NS(id)
  tagList(
    uiOutput(ns("layanan")),
    dua(
      panel("Peta Jabatan dan CPNS 2026",uiOutput(ns("formasi")),
            hint="Peta Jabatan 203/KEP/B2/2026 masih perlu dicocokkan dengan 3.773 ASN K/0. Lokasi CPNS SSCASN hingga unit kerja provinsi.",
            action=tag_kecil("Konteks")),
      panel("Domisili dan wilayah tugas",grafik(ns("domisili"),230),
            uiOutput(ns("cakupan_domisili")),
            hint="Alamat K/0 dibandingkan dengan wilayah tugas; alamat tercatat bisa berbeda dari domisili kini."),
      "atas"),
    dua(
      panel("Formasi CPNS menurut kategori",uiOutput(ns("cpns")),
            hint="Formasi CPNS 2026 belum masuk hitungan ASN K/0. Kolom CPNS pada tabel provinsi hanya PKB/PLKB."),
      panel("Domisili dan capaian KB",uiOutput(ns("model")),
        hint="Ringkasan memakai kecamatan dalam analisis domisili. Buka model Sulawesi untuk estimasi hubungan."),
      "setara"),
    panel("KB baru menurut beban petugas",
      uiOutput(ns("legenda_beban")),
      grafik(ns("beban_kb"),290),
      uiOutput(ns("cakupan_beban")),
      hint="Beban dihitung dalam desa per FTE (ASN dan Non-ASN) mengikuti filter wilayah; analisis AGV mencakup 1.026 kecamatan Sulawesi.",
      cls="analisis-beban"))
}
warna_zona <- c(Optimal="#059669",Jenuh="#64748B",Kritis="#DC2626")
kategori_beban <- function() {
  list(kolom="kelompok_desa",
    label=c(label_tanpa_catatan,"\u22641 desa","1\u20132 desa","2\u20133 desa",
            "3\u20134 desa","4\u20136 desa",">6 desa"),
    rentang=c(label_tanpa_catatan,
              "Sampai dengan 1 desa/kelurahan per FTE",
              "Lebih dari 1 sampai dengan 2 desa/kelurahan per FTE",
              "Lebih dari 2 sampai dengan 3 desa/kelurahan per FTE",
              "Lebih dari 3 sampai dengan 4 desa/kelurahan per FTE",
              "Lebih dari 4 sampai dengan 6 desa/kelurahan per FTE",
              "Lebih dari 6 desa/kelurahan per FTE"),
    zona=c("Kritis","Jenuh","Optimal","Optimal","Kritis","Kritis","Kritis"),
    legenda_teks=c("Optimal (1\u20133 desa)","Jenuh (\u22641 desa)","Kritis (>3 desa atau belum ada catatan petugas di K/0)"),
    legenda_zona=c("Optimal","Jenuh","Kritis"))
}
analisis_server <- function(id,ctx) moduleServer(id,function(input,output,session) {
  output$layanan <- renderUI({
    x <- ctx$lok()
    kumpulan(
      kpi("Pasangan usia subur (PUS)",angka(sum(x$pus)),paste(angka(nrow(x)),"kecamatan \u00b7 Nov 2026"),"people",tone="biru"),
      kpi(label_layanan[["modern"]],persen(sum(x$modern),sum(x$pus),2),"dari PUS \u00b7 Nov 2026","percent",
          hint="Persentase PUS yang menggunakan kontrasepsi modern.",tone="hijau"),
      kpi("KB baru",angka(sum(x$baru)),"fasilitas kesehatan \u00b7 Jan\u2013Nov 2026","hospital",
          hint="Jumlah peserta menurut lokasi fasilitas kesehatan. Nilai nol tidak membuktikan tidak adanya layanan.",tone="emas"),
      kpi(label_layanan[["kbpp"]],angka(sum(x$kbpp)),"fasilitas kesehatan \u00b7 Jan\u2013Nov 2026","heart-pulse",
          hint="Peserta KB pascapersalinan dihitung menurut lokasi fasilitas kesehatan. Rujukan rumah sakit dapat melintasi wilayah asal peserta.",tone="hijau"))
  })
  cakupan_provinsi <- reactive({
    w <- ctx$w()
    area <- if(w$prov=="*") "Seluruh Sulawesi" else paste("Provinsi",judul(w$prov))
    if(w$kab!="*" || w$kode!="*") {
      area <- paste0(area," \u00b7 Rincian kabupaten/kota dan kecamatan belum tersedia.")
    }
    ket(area)
  })
  output$formasi <- renderUI({
    d <- konteks$wilayah
    if(ctx$w()$prov!="*") d <- d[toupper(prov)==ctx$w()$prov]
    x <- d[,.(Provinsi=prov,Terisi=peta_B,Kebutuhan=peta_K,
              `Kekurangan menurut Peta Jabatan`=peta_selisih,`CPNS PKB/PLKB`=cpns_pkbplkb)]
    if(nrow(d)>1) x <- rbind(x,c(list(Provinsi="Total Sulawesi"),lapply(x[,-1],sum)))
    tagList(cakupan_provinsi(),tabel(x,baris_total=which(x$Provinsi=="Total Sulawesi")),
      ket("Formasi CPNS 2026 belum diperhitungkan sebagai pengurang angka kekurangan menurut Peta Jabatan."),
      ket("Peta Jabatan 2026 \u00b7 SSCASN 28 Des 2026"))
  })
  output$cpns <- renderUI({
    z <- saring(konteks$cpns,ctx$w())
    kategori <- c("Umum","Disabilitas","Lulusan terbaik","Papua")
    jabatan <- c("PKB Ahli Pertama","PLKB Terampil","Jabatan lain (non-PKB/PLKB)")
    x <- dcast(z[,.(jumlah=sum(jumlah)),.(kelompok,kategori)],kelompok~kategori,value.var="jumlah",fill=0)
    for(kolom in setdiff(kategori,names(x))) x[,(kolom):=0L]
    x <- x[data.table(kelompok=jabatan),on="kelompok"]
    setnafill(x,type="const",fill=0,cols=kategori)
    x[,Total:=rowSums(.SD),.SDcols=kategori]
    setcolorder(x,c("kelompok",kategori,"Total"))
    rekap <- function(label, data) c(list(kelompok=label),lapply(data[,-1],sum))
    x <- rbind(x[1:2],rekap("Total PKB/PLKB",x[1:2]),x[3],rekap("Total CPNS 2026",x))
    setnames(x,"kelompok","Jabatan")
    dasar <- if(ctx$w()$prov=="*") "SSCASN \u00b7 Kemendukbangga/BKKBN \u00b7 28 Des 2026" else
      "SSCASN \u00b7 Formasi dikelompokkan berdasarkan lokasi provinsi/unit kerja \u00b7 28 Des 2026"
    tagList(cakupan_provinsi(),tabel(x,baris_total=which(x$Jabatan %in% c("Total PKB/PLKB","Total CPNS 2026"))),ket(dasar))
  })
  domisili <- reactive(saring(konteks$domisili,ctx$w()))
  output$domisili <- renderEcharts4r({
    d <- domisili()
    if(!nrow(d)) return(bagan(list(title=list(
      text="Data domisili tidak tersedia",left="center",top="middle",
      textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    kategori <- c("Desa binaan","Beda desa","Beda kecamatan","Beda kabupaten/kota","Beda provinsi")
    jumlah <- integer(length(kategori))
    x <- d[,.(n=sum(n)),by=.(kelas=as.integer(substr(kelas,1L,1L)))]
    jumlah[x$kelas] <- x$n
    batang(kategori,round(100 * jumlah/sum(jumlah),1),biru,180,"Persentase (%)","%")
  })
  output$cakupan_domisili <- renderUI({
    d <- domisili()
    w <- ctx$w()
    area <- if(w$kode!="*") ctx$lok()$kec[1] else if(w$kab!="*") w$kab else w$prov
    ket(if(area=="*") "Sulawesi" else judul(area)," \u00b7 ",
        if(nrow(d)) paste(angka(sum(d$n)),"petugas \u00b7",angka(uniqueN(d$kode)),"kecamatan \u00b7 K/0 Desember 2026")
        else "Wilayah tidak tercakup dalam analisis domisili K/0 Desember 2026.")
  })
  output$model <- renderUI({
    d <- saring(konteks$capaian,ctx$w())
    x <- konteks$model[match(c("kb","mc","un","ppn"),hasil)]
    indikator <- c(unname(label_layanan[c("baru","modern","unmet")]),
                   "KB pascapersalinan di luar rumah sakit per 1.000 PUS")
    wilayah <- if(nrow(d)) {
      lokal <- if(sum(d$asn)>0) persen(sum(d$local_asn*d$asn),sum(d$asn),2) else "\u2014"
      nilai <- vapply(c("kb","mc","un","ppn"),function(kolom) weighted.mean(d[[kolom]],d$pus),numeric(1))
      tagList(
        tabel(data.table(Indikator=c("ASN beralamat di kecamatan tugas",indikator),
                         Nilai=c(lokal,angka(nilai[1],2),paste0(angka(nilai[2:3],2),"%"),angka(nilai[4],2)))),
        ket(paste0("Cakupan ringkasan wilayah \u00b7 ",angka(nrow(d))," dari ",
                   angka(nrow(ctx$lok()))," kecamatan terpilih dengan analisis domisili."))
      )
    } else kosong("Wilayah terpilih tidak tercakup dalam analisis domisili.")
    model <- tags$details(
      tags$summary("Model hubungan domisili dan capaian KB \u00b7 Sulawesi"),
      ket(paste(angka(x$n[1]),"kecamatan dengan minimal dua ASN \u00b7",angka(x$kluster[1]),"kabupaten/kota")),
      ket("Koefisien: perubahan capaian per +10 poin persentase ASN beralamat di kecamatan tugas."),
      tabel(x[,.(Indikator=indikator,Koefisien=efek_10pp,
                  `Interval kepercayaan 95%`=paste(angka(lo_10pp,2),"s.d.",angka(hi_10pp,2)))],2),
      ket("Penggunaan KB modern dan unmet need dinyatakan dalam poin persentase."),
      ket("Model membandingkan kecamatan dalam kabupaten/kota yang sama; hubungan bukan sebab-akibat. Interval kepercayaan gabungan kabupaten/kota se-Sulawesi."))
    tagList(wilayah,model)
  })
  beban <- reactive({
    d <- saring(konteks$beban_kb,ctx$w())
    info <- kategori_beban()
    x <- d[,.(kecamatan=.N,laju=round(1000*sum(baru)/sum(pus),1)),
           by=.(kelompok=get(info$kolom))]
    x[order(kelompok),.(label=info$label[kelompok],rentang=info$rentang[kelompok],
                        zona=info$zona[kelompok],kecamatan,laju)]
  })
  output$legenda_beban <- renderUI({
    info <- kategori_beban()
    legenda(info$legenda_teks,unname(warna_zona[info$legenda_zona]))
  })
  output$beban_kb <- renderEcharts4r({
    x <- beban()
    warna <- unname(warna_zona[x$zona])
    grafik_beban <- batang(x$label,x$laju,warna,176,label_layanan[["baru"]])
    maks <- if(nrow(x)) max(200,ceiling(max(x$laju,na.rm=TRUE)*1.18/50)*50) else 200
    grafik_beban$x$opts$grid <- list(left=176,right=52,top=8,bottom=48)
    grafik_beban$x$opts$yAxis$axisLabel <- list(
      color=tinta,interval=0,margin=8,width=160,overflow="break",fontSize=13
    )
    grafik_beban$x$opts$xAxis <- list(
      type="value",min=0,max=maks,splitNumber=4,
      axisLabel=list(color=redup,margin=10,fontSize=12.5,
        formatter=js("v => v.toLocaleString('id-ID')")),
      axisLine=list(show=FALSE),axisTick=list(show=FALSE),
      splitLine=list(lineStyle=list(color=garis)),
      name=label_layanan[["baru"]],nameLocation="middle",nameGap=30,
      nameTextStyle=list(color=tinta,fontSize=13,fontWeight=600)
    )
    for(i in seq_len(nrow(x))) {
      grafik_beban$x$opts$series[[1]]$data[[i]]$jumlahKecamatan <- x$kecamatan[i]
      grafik_beban$x$opts$series[[1]]$data[[i]]$rentang <- x$rentang[i]
    }
    grafik_beban$x$opts$tooltip <- tooltip_grafik("item")
    grafik_beban$x$opts$tooltip$formatter <- js("p => p.data.rentang + '<br>' +
      Number(p.value).toLocaleString('id-ID') + ' KB baru per 1.000 PUS<br>' +
      Number(p.data.jumlahKecamatan).toLocaleString('id-ID') + ' kecamatan dalam kelompok'")
    grafik_beban
  })
  output$cakupan_beban <- renderUI({
    tagList(
      ket("1 FTE = satu petugas penuh waktu; desa binaan dibagi menurut waktu tugas."),
      div(class="policy-box",
        tags$p("Di seluruh Sulawesi, KB baru per 1.000 PUS pada kelompok >6 desa per FTE 39,5% lebih rendah daripada kelompok >2\u20133 desa per FTE (102,5 vs 169,4). Perbandingan tetap mengacu pada seluruh Sulawesi saat filter berubah."),
        tags$p("Di wilayah kekurangan petugas, tambahan 1 FTE per 1.000 PUS berkaitan dengan kenaikan KB baru 27,9 dan MKJP 2,1 poin (p=0,037)."),
        tags$p(tags$strong("Implikasi kebijakan untuk Sulawesi."),
          " Batas yang disarankan 3 desa dan 667\u2013800 PUS per petugas; jangan menambah formasi di 106 kecamatan yang sudah kelebihan petugas."))
    )
  })

})
