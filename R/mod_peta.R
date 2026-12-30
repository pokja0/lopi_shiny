peta_ui <- function(id) {
  ns <- NS(id)
  tagList(
    dua(panel("Kekurangan per kecamatan",
       uiOutput(ns("peta")),
       legenda(c("0","1","2","3","≥4",label_verifikasi),warna_peta),
       action=radioButtons(ns("mode"),NULL,mode_simulasi,
                           selected="sisa",inline=TRUE),
       hint="“Sebelum” = kekurangan awal; “Sesudah” = sisa kekurangan. Pilih kecamatan pada peta untuk rincian.",
       cls="peta-panel"),
      panel("Rincian kecamatan",uiOutput(ns("detail")),full=FALSE),"peta-grid"),
    panel("Lembar Keputusan",
      div(class="kendali-tabel",
        selectInput(ns("jenis"),"Tampilan",c("Rekap kabupaten/kota"="kab","Rincian kecamatan"="kec",
            "Asal dan tujuan formasi"="arus","Perlu verifikasi"="cek"),selectize=FALSE),
        textInput(ns("cari"),"Cari wilayah",placeholder="Nama wilayah"),
        uiOutput(ns("halaman"))),
      uiOutput(ns("isi")),
      uiOutput(ns("catatan")),
      action=downloadButton(ns("unduh"),"Unduh CSV",class="unduh"),
      hint="CSV mengikuti tampilan dan pencarian. Pengalihan hanya memakai kelebihan ASN di atas kebutuhan minimum asal."),
    ket("Batas 2026 · cahyadsn/wilayah_boundaries dan ardian28/GeoJson-Indonesia-38-Provinsi (MIT). Toili Jaya dan Sombori Kepulauan belum tercakup di K/0."))
}
warna_peta <- c("#C9DDF0","#FED8A3","#F7A85D","#DA682C","#923617","#ADB6BE")
peta_server <- function(id,ctx) moduleServer(id,function(input,output,session) {
  data_peta <- reactive({
    x <- copy(ctx$lok()[,.(prov,kab,kec,kode,verifikasi)])
    d <- ctx$hasil()
    x[d,on="kode",`:=`(awal=i.awal,sisa=i.sisa)]
    x
  })
  output$peta <- renderUI({
    z <- data_peta()
    v <- z[[req(input$mode)]]
    path_kec <- batas$kec$path[match(z$kode, batas$kec$kode)]
    warna <- warna_peta[ifelse(is.na(v),6,pmin(4,v)+1)]
    label <- paste0(judul(z$kec)," · ",judul(z$kab)," — ",
        ifelse(is.na(v),label_verifikasi,paste(label_formasi[[input$mode]],angka(v),"formasi")))
    input_id <- session$ns("peta_shape_click")
    klik <- sprintf("Shiny.setInputValue('%s',this.getAttribute('data-kode'),{priority:'event'})", input_id)
    isi <- lapply(seq_along(path_kec), function(i)
      tags$path(d=path_kec[i], fill=warna[i], class="peta-kec",
        `data-kode`=z$kode[i], `data-label`=label[i], onclick=klik,
        `aria-label`=label[i], tags$title(label[i])))
    if (ctx$w()$kab=="*") {
      pr <- batas$prov[toupper(batas$prov$PROVINSI) %in% z$prov,]
      isi <- c(isi, lapply(pr$path, function(d) tags$path(d=d, class="peta-prov")))
    }
    tags$svg(class="peta-svg", viewBox=batas$viewBox, role="img",
      `aria-label`="Peta kekurangan per kecamatan", preserveAspectRatio="xMidYMid meet", isi)
  })
  kode_aktif <- reactiveVal(NULL)
  observeEvent(list(ctx$w(),ctx$reset()),{kode_aktif(NULL);updateTextInput(session,"cari",value="")})
  observeEvent(ctx$reset(),{
    updateRadioButtons(session,"mode",selected="sisa")
    updateSelectInput(session,"jenis",selected="kab")
  },ignoreInit=TRUE)
  observeEvent(input$peta_shape_click,{
    kode <- input$peta_shape_click
    if(is.list(kode)) kode <- kode$id
    if(length(kode) && kode %in% ctx$lok()$kode) kode_aktif(kode)
  })
  fokus <- reactive({
    z <- data_peta()
    if(isTRUE(kode_aktif() %in% z$kode)) z[kode==kode_aktif()][1]
    else z[order(-sisa,-awal,kec,na.last=TRUE)][1]
  })
  output$detail <- renderUI({
    wilayah_ini <- fokus()
    row <- ctx$hasil()[kode==wilayah_ini$kode]
    jud <- tagList(ket(if(is.null(kode_aktif()) && nrow(ctx$lok())>1) "Kecamatan dengan sisa kekurangan terbesar" else "Wilayah terpilih"),
      div(class="nama-kec",judul(wilayah_ini$kec)),
      ket(judul(wilayah_ini$kab)," · ",judul(wilayah_ini$prov)))
    sumber <- ctx$lok()[kode==wilayah_ini$kode]
    pengaturan <- ctx$param()
    bup <- bup_tahunan(sumber, pengaturan$tahun)
    baris <- function(label,n) div(class="lintasan",span(label),strong(angka(n)))
    stok <- baris(label_formasi[["asn"]],sumber$asn)
    pensiun <- tags$details(class="rincian-lipat",
      tags$summary(paste0(label_formasi[["bup"]]," · ",angka(sum(bup)))),
      div(class="isi-rincian",
        tags$h3("Formasi kosong karena pensiun per tahun"),
        lapply(seq_len(ncol(bup)),function(i) baris(
          if(i==1L) "2027 (termasuk BUP hingga 2026)" else colnames(bup)[i],bup[1L,i])),
        if(nrow(row)) tagList(
          baris(label_formasi[["tetap"]],row$tetap),
          baris(label_formasi[["alih"]],row$alih))))
    telusuri <- actionButton(session$ns("telusuri"),"Tampilkan di tabel",
                             icon=ico("arrow-down"),class="tautan")
    if(!nrow(row)) {
      data_wilayah <- tags$details(class="rincian-lipat",tags$summary("Data wilayah"),
        div(class="isi-rincian",
          baris("Pasangan usia subur (PUS)",sumber$pus),
          baris("Desa/kelurahan",sumber$desa)))
      return(tagList(jud,kosong(paste(label_verifikasi,"·",wilayah_ini$verifikasi)),
                     stok,data_wilayah,pensiun,telusuri))
    }

    hitung_asn <- kebutuhan_asn(sumber,pengaturan$pus,pengaturan$desa)
    baris_hitung <- function(label,jumlah,ambang,hasil) {
      div(class="lintasan",span(label),
          strong(paste(angka(jumlah),"÷",angka(ambang),"→",angka(hasil),"ASN")))
    }
    cara_hitung <- tags$details(class="rincian-lipat",tags$summary("Cara menghitung kebutuhan minimum"),
      div(class="isi-rincian",
        baris_hitung("PUS",sumber$pus,pengaturan$pus,hitung_asn$dari_pus),
        baris_hitung("Desa/kelurahan",sumber$desa,pengaturan$desa,hitung_asn$dari_desa),
        ket("Bulatkan ke atas, ambil terbesar, minimal 1 ASN."),
        ket(paste0("Batas kapasitas ",angka(sumber$desa)," ASN (satu ASN per desa/kelurahan). Kebutuhan minimum ",
          angka(row$perlu)," ASN.")),
        if(hitung_asn$dari_pus > sumber$desa)
          ket(paste0("Kebutuhan ASN menurut PUS (",angka(hitung_asn$dari_pus),
            " ASN) melebihi kapasitas desa/kelurahan; kecamatan ini diprioritaskan."))))
    tagList(jud,
      div(class="perubahan",
        span(paste(label_formasi[["awal"]],"→",label_formasi[["sisa"]])),
        strong(angka(row$awal),ico("arrow-right"),angka(row$sisa))),
      baris(label_formasi[["perlu"]],row$perlu),
      if(isTRUE(row$prioritas[1]))
        ket(ico("info-circle"),"Prioritas pengisian karena kebutuhan ASN berdasarkan PUS melebihi kapasitas desa/kelurahan."),
      stok,
      baris(label_formasi[["masuk"]],row$masuk),
      cara_hitung,pensiun,telusuri)
  })
  observeEvent(input$telusuri,{
    updateSelectInput(session,"jenis",selected="kec")
    updateTextInput(session,"cari",value=judul(fokus()$kec))
  })
  # CSV memuat seluruh hasil tersaring, sedangkan gt hanya menggambar satu halaman.
  daftar <- reactive({
    d <- ctx$hasil()
    w <- ctx$w()
    x <- switch(req(input$jenis),
      kab = keputusan(ringkas(saring(ctx$model()$d,w[c("prov","kab")]),c("prov","kab"))[order(-sisa,-awal)]),
      kec = {
        z <- ctx$lok()
        x <- z[,.(prov,kab,kec,kode,asn,verifikasi,bup=rowSums(bup_tahunan(z,ctx$param()$tahun)))]
        x[d,on="kode",`:=`(perlu=i.perlu,tetap=i.tetap,alih=i.alih,masuk=i.masuk,awal=i.awal,sisa=i.sisa)]
        keputusan(x[order(-sisa,-awal,kec,na.last=TRUE)])
      },
      arus = arus_kab(ctx$model(),w[c("prov","kab")])[,.(Tahun=tahun,
        `Provinsi asal`=judul(prov_asal),Asal=judul(dari),`Provinsi tujuan`=judul(prov_tujuan),
        Tujuan=judul(ke),Formasi=formasi,Jalur=jalur[tahap],Koordinasi=pihak[tahap])],
      cek = ctx$lok()[verifikasi!="",.(Provinsi=judul(prov),`Kabupaten/kota`=judul(kab),
                                   Kecamatan=judul(kec),Keterangan=verifikasi)])
    q <- trimws(tolower(input$cari %||% ""))
    if(nzchar(q)) {
      fields <- intersect(c("Provinsi","Kabupaten/kota","Kecamatan","Provinsi asal","Asal","Provinsi tujuan","Tujuan"),names(x))
      cocok <- Reduce(`|`,lapply(x[,..fields],function(k) grepl(q,tolower(k),fixed=TRUE)))
      x <- x[cocok]
    }
    x
  })
  halaman <- reactiveVal(1L)
  per <- 10L
  akhir <- reactive(max(1L,ceiling(nrow(daftar())/per)))
  observeEvent(daftar(),halaman(1L),priority=5)
  observeEvent(input$prev,halaman(max(1L,halaman()-1L)))
  observeEvent(input$nextp,halaman(min(akhir(),halaman()+1L)))
  output$halaman <- renderUI({
    h <- min(halaman(),akhir())
    div(class="paginasi",span(paste(angka(nrow(daftar())),"baris")),
      tags$button(id=session$ns("prev"),type="button",class="btn action-button",disabled=if(h<=1)"disabled",
            `aria-label`="Sebelumnya",ico("chevron-left")),
      span(paste(h,"/",akhir())),
      tags$button(id=session$ns("nextp"),type="button",class="btn action-button",disabled=if(h>=akhir())"disabled",
            `aria-label`="Berikutnya",ico("chevron-right")))
  })
  output$isi <- renderUI({
    x <- daftar()
    if(!nrow(x)) return(kosong("Tidak ada hasil untuk pilihan ini."))
    mulai <- (min(halaman(),akhir())-1)*per+1L
    tabel(x[mulai:min(nrow(x),mulai+per-1)])
  })
  output$catatan <- renderUI({
    ket(switch(req(input$jenis),kab="Total dari kecamatan dalam simulasi di kabupaten/kota terpilih.",
      kec="ASN dan formasi kosong karena pensiun mengikuti K/0. Kebutuhan minimum dibatasi jumlah desa/kelurahan; kecamatan diprioritaskan jika kebutuhan PUS melebihi batas. Tanda — berarti hasil simulasi tidak tersedia untuk kecamatan perlu verifikasi.",
      arus="Formasi dari atau menuju kabupaten/kota terpilih; tahun 2027 mencakup BUP hingga 2026. Pengalihan hanya dari kelebihan ASN dan tidak menambah kekurangan di asal.",
      cek="Empat formasi kosong karena pensiun hingga 2031 di Sulawesi perlu verifikasi; lokasi setiap formasi belum dapat dipastikan."))
  })
  output$unduh <- downloadHandler(
    filename=function() paste0("formasi_",input$jenis,"_",ctx$param()$tahun,"_",ctx$param()$pus,
       "_",ctx$param()$desa,"_lingkup",ctx$lingkup(),".csv"),
    content=function(file) {
      x <- copy(daftar()); p <- ctx$param()
      if(nrow(x)) x[, `:=`(Tahun_akhir=p$tahun,Ambang_PUS=p$pus,Ambang_desa=p$desa,Lingkup=lingkup_nama[ctx$lingkup()+1L])]
      fwrite(x,file,bom=TRUE,na="—")
    },contentType="text/csv")
})

