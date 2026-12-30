pengaman_ui <- function(id) {
  ns <- NS(id)
  tagList(
    uiOutput(ns("cakupan")),
    dua(
      panel("Desa yang memerlukan petugas pengganti",grafik(ns("rawan"),215),uiOutput(ns("periode")),
        hint="Desa yang semua petugas tercatatnya mencapai BUP pada periode dipilih; PUS November 2026 dihitung sekali per desa.",
        action=tag_kecil("TAPIS")),
      panel("Pensiun menurut jenjang jabatan",grafik(ns("jenjang"),345),uiOutput(ns("legenda")),
        hint="Termasuk formasi yang perlu verifikasi. Jenjang jabatan harus cocok dengan formasi."),
      "setara"),
    dua(
      panel("Pelatihan dan perlengkapan petugas",uiOutput(ns("alat")),
        hint="KIP/Konseling yang tidak tercantum di kolom Pelatihan Teknis belum dapat dipastikan."),
      panel("Data yang perlu verifikasi",uiOutput(ns("cek")),
        hint="Satu catatan dapat masuk ke beberapa kategori; jangan dijumlahkan antarbaris."),
      "setara"))
}

pengaman_server <- function(id,ctx) moduleServer(id,function(input,output,session) {
  area <- reactive({
    w <- ctx$w()
    if(w$kode!="*") return(paste("Kecamatan",judul(ctx$lok()$kec[1])))
    if(w$kab!="*") {
      if(startsWith(w$kab,"KOTA ")) return(judul(w$kab))
      return(paste("Kabupaten",judul(w$kab)))
    }
    if(w$prov!="*") return(paste("Provinsi",judul(w$prov)))
    "Sulawesi"
  })
  # Pada tingkat kabupaten ke atas gunakan rekap unik per kabupaten.
  bagian <- function(x) {
    w <- ctx$w()
    if(w$kode=="*") x <- x[kode=="*"]
    saring(x,w)
  }
  profil <- reactive({
    x <- bagian(konteks$profil)
    kolom <- setdiff(names(x),c("prov","kab","kode"))
    lapply(x[,..kolom],sum)
  })
  mutu <- reactive(konteks$mutu[kode %in% ctx$lok()$kode])
  pensiun <- reactive({
    x <- bagian(konteks$pensiun)
    y <- x[,.(awal=sum(awal),lanjut=sum(lanjut)),jabatan]
    y <- y[data.table(jabatan=konteks$jenjang),on="jabatan"]
    y[is.na(awal),`:=`(awal=0L,lanjut=0L)]
    y
  })
  risiko <- reactive({
    x <- saring(konteks$rawan,ctx$w())
    x[,.(rawan=sum(rawan),pus=sum(pus)),by=tahun][order(tahun)]
  })
  output$cakupan <- renderUI({
    x <- saring(konteks$non,ctx$w())
    v <- ctx$lok()
    p <- profil()
    j <- pensiun()
    kumpulan(
      kpi(label_desa_non,if(nrow(x)) angka(sum(x$desa_non)) else "\u2014",
        if(nrow(x)) paste(angka(sum(x$mandiri)),"PUS \u00b7 Juni 2026 \u00b7",nrow(x),"kecamatan") else "Di luar cakupan 821 kecamatan","houses",
        hint="Semua petugas yang tercatat membina desa ini berstatus Non-ASN. Data penugasan desa mencakup 821 kecamatan pada Juni 2026.",tone="emas"),
      kpi("Kecamatan dengan data penugasan desa",angka(nrow(x)),paste("dari",angka(nrow(v)),"kecamatan terpilih"),"bounding-box",tone="biru"),
      kpi("Kecamatan yang perlu verifikasi",angka(sum(v$verifikasi!="")),"Di luar simulasi \u00b7 K/0","clipboard-check",
        tone=if(any(v$verifikasi!="")) "jingga" else "hijau"),
      kpi("Formasi yang perlu verifikasi",if(p$total) angka(p$periksa) else "\u2014",
          if(!p$total) label_tanpa_catatan else if(sum(j$awal+j$lanjut)==0)
            "Tidak ada pensiun tercatat hingga 2031" else
            paste("dari",angka(sum(j$awal+j$lanjut)),"formasi kosong karena pensiun \u00b7 hingga 2031"),
          "file-earmark-check",hint="Formasi kosong karena pensiun terkait kecamatan yang perlu verifikasi. Formasi ini dikeluarkan dari simulasi.",
          tone=if(p$total && p$periksa>0) "jingga" else "netral"))
  })
  output$rawan <- renderEcharts4r({
    x <- risiko()
    if(!nrow(x)) return(bagan(list(title=list(text="Data desa belum tertaut",left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    batang(c("2027","2027\u20132029","2027\u20132031"),x$rawan,biru,108,"Desa yang memerlukan petugas pengganti")
  })
  output$periode <- renderUI({
    cakupan <- ket(paste0(area()," \u00b7 ",angka(sum(mutu()$tersambung))," dari ",
                   angka(sum(ctx$lok()$desa))," desa berhasil dicocokkan dengan data penugasan \u00b7 PUS November 2026"))
    if(!nrow(risiko())) return(cakupan)
    tagList(cakupan,tabel(risiko()[,.(Hingga=as.character(tahun),Desa=rawan,PUS=pus)]))
  })
  output$jenjang <- renderEcharts4r({
    if(!profil()$total) return(bagan(list(title=list(text=label_tanpa_catatan,left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    d <- pensiun()
    seri <- function(n,warna,nama) list(name=nama,type="bar",stack="jumlah",barMaxWidth=24,
        data=as.list(n),itemStyle=list(color=warna))
    bagan(list(grid=list(left=132,right=14,top=3,bottom=27),
      yAxis=c(kategori(d$jabatan),list(inverse=TRUE)),xAxis=sumbu(),
      series=list(seri(d$awal,abu,"Hingga 2026"),seri(d$lanjut,biru,"2027\u20132031"))))
  })
  output$legenda <- renderUI({
    if(!profil()$total) return(kosong(label_tanpa_catatan))
    j <- pensiun()
    tagList(legenda(c(paste("Hingga 2026 \u00b7",angka(sum(j$awal))),
                      paste("2027\u20132031 \u00b7",angka(sum(j$lanjut)))),c(abu,biru)),
            ket(paste0(area()," \u00b7 ",angka(sum(j$awal+j$lanjut))," formasi kosong karena pensiun hingga 2031")),
            if(ctx$w()$kode!="*" && profil()$lintas>0)
              ket("Termasuk petugas lintas kecamatan. Rekap kabupaten menghitung setiap petugas satu kali."))
  })
  output$alat <- renderUI({
    p <- profil()
    if(!p$total) return(kosong(label_tanpa_catatan))
    x <- data.table(
      Indikator=c("KIP/Konseling belum tercatat","Kolom pelatihan kosong","Sepeda motor \u00b7 Non-ASN",
                  "Android \u00b7 Non-ASN","Sepeda motor \u00b7 seluruh petugas","Android \u00b7 seluruh petugas"),
      Jumlah=c(p$tanpa_kip,p$kosong,p$motor_non,p$android_non,p$motor,p$android),
      `Total petugas`=c(p$total,p$total,p$non,p$non,p$total,p$total))
    x[,Persentase:=persen(Jumlah,`Total petugas`)]
    tagList(tabel(x),ket(paste0(area()," \u00b7 ",angka(p$total)," petugas tercatat di K/0 \u00b7 ",
                         angka(p$non)," Non-ASN")),
            if(!p$non) ket("Belum ada catatan petugas Non-ASN di K/0. Persentase Non-ASN tidak dihitung."))
  })
  output$cek <- renderUI({
    p <- profil()
    m <- mutu()
    tagList(tabel(data.table(Temuan=c("BUP hingga 2026","Penugasan lintas kecamatan",
      label_tanpa_catatan,"Desa yang belum terhubung ke catatan pembinaan","Data penugasan desa belum lengkap"),
      Jumlah=c(if(p$total) sum(pensiun()$awal) else NA_integer_,p$lintas,
               sum(ctx$lok()$verifikasi=="Belum ada catatan petugas di K/0"),sum(m$belum),sum(m$parsial)),
      Satuan=c("ASN","petugas","kecamatan","desa","kecamatan"))),
      ket(area()," \u00b7 SIGA K/0 \u00b7 23 Desember 2026"),
      ket("Pemeriksaan kelengkapan mencakup nama desa ambigu. Verifikasi status ASN, kontrak PPPK, dan BUP melalui SIASN."))
  })
})
