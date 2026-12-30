ikhtisar_ui <- function(id) {
  ns <- NS(id)
  tagList(
    uiOutput(ns("angka")),
    dua(
      panel("Sisa kekurangan menurut lingkup penempatan",grafik(ns("banding"),232),
            action=tag_kecil("Formasi"),hint="Pilih batang untuk mengganti lingkup penempatan. Batang lebih pendek berarti sisa kekurangan lebih kecil."),
      panel("Sisa kekurangan per tahun",
            grafik(ns("tren"),201),uiOutput(ns("kunci")),
            hint="2026 adalah kekurangan awal. Garis putus-putus: hasil jika semua formasi tetap di kecamatan asal."),
      "atas"),
    dua(
      panel("Kebutuhan minimum dan kekurangan menurut wilayah",uiOutput(ns("sebar")),
        action=actionButton(ns("buka"),"Buka peta",icon=ico("map"),class="tautan"),
        hint="Klik judul kolom untuk mengurutkan. Pencarian mencakup semua halaman."),
      panel("Penempatan formasi kosong karena pensiun",uiOutput(ns("jalur")),
            hint="Formasi tetap dan formasi dialihkan dihitung di kecamatan asal."),
      "bawah"),
    panel("Kekurangan dan kelebihan menurut wilayah",
      conditionalPanel(
        condition=sprintf("input['%s'] != 'tabel'", ns("divergen_view")),
        uiOutput(ns("legenda_divergen")),
        grafik(ns("divergen"),540)),
      uiOutput(ns("catatan_divergen")),
      conditionalPanel(
        condition=sprintf("input['%s'] == 'tabel'", ns("divergen_view")),
        uiOutput(ns("tabel_divergen"))),
      action=div(class="kendali-panel",
        selectInput(ns("divergen_view"),"Tampilan",
          c("Grafik"="grafik","Tabel lengkap"="tabel"),
          selected="grafik",selectize=FALSE,width="145px"),
        div(class="segmen",
          radioButtons(ns("mode_lebih"),NULL,mode_simulasi,
                       selected="sisa",inline=TRUE)),
        selectInput(ns("divergen_level"),"Tingkat wilayah",
          pilihan_tingkat,
          selected="kec",selectize=FALSE,width="160px")),
      hint="“Sebelum” = kekurangan awal; “Sesudah” = sisa kekurangan. Delapan wilayah terbesar tiap sisi; pilih Tabel lengkap untuk semua wilayah.",
      cls="penuh"),
    panel("Asal dan tujuan formasi",
      conditionalPanel(
        condition=sprintf("input['%s'] != 'tabel'", ns("sankey_view")),
        div(class="sankey-gulir", grafik(ns("sankey"),480))),
      uiOutput(ns("catatan_sankey")),
      conditionalPanel(
        condition=sprintf("input['%s'] == 'tabel'", ns("sankey_view")),
        uiOutput(ns("tabel_sankey"))),
      action=div(class="kendali-panel",
        selectInput(ns("sankey_view"),"Tampilan",
          c("Sankey"="sankey","Tabel lengkap"="tabel"),
          selected="sankey",selectize=FALSE,width="155px"),
        selectInput(ns("sankey_level"),"Tingkat wilayah",
          pilihan_tingkat,
          selected="prov",selectize=FALSE,width="170px")),
      hint="Lebar pita menunjukkan jumlah formasi yang dialihkan dari wilayah asal ke wilayah tujuan.",
      cls="penuh")
  )
}
ikhtisar_server <- function(id,ctx) moduleServer(id,function(input,output,session) {
  observeEvent(input$buka,ctx$buka())
  observeEvent(input$skenario,{if(input$skenario %in% 0:3) ctx$pilih(input$skenario)})
  output$angka <- renderUI({
    d <- ctx$hasil()
    if(!nrow(d)) return(kosong(pesan_verifikasi))
    awal <- sum(d$awal); sisa <- sum(d$sisa); masuk <- sum(d$masuk)
    bup <- sum(d$bup); alih <- sum(d$alih)
    teratasi <- if(awal>0) 100*(awal-sisa)/awal else NA_real_
    tagList(
      div(class="keputusan-utama",
        div(class="keputusan-inti tone-jingga",
          div(class="keputusan-eyebrow",paste("Keputusan utama ·",lingkup_nama[ctx$lingkup()+1L])),
          div(class="keputusan-label",label_formasi[["sisa"]]),
          div(class="keputusan-nilai",angka(sisa)),
          div(class="keputusan-sub",paste(angka(sum(d$sisa>0)),"kecamatan masih kekurangan")),
          div(class="keputusan-progres",
            div(class="keputusan-progres-isi",
                style=sprintf("width:%.1f%%",if(is.na(teratasi)) 0 else min(100,max(0,teratasi))))),
          div(class="keputusan-ket",
            "Kekurangan yang teratasi ",strong(persen(awal-sisa,awal)),
            if(awal>0) paste0(" · ",angka(awal-sisa)," dari ",angka(awal)," formasi") else " · Tidak ada kekurangan awal")),
        div(class="keputusan-pendukung",
          div(class="keputusan-alur",
            span("Kekurangan awal",strong(angka(awal))),ico("arrow-right"),
            span("Formasi masuk",strong(angka(masuk))),ico("arrow-right"),
            span("Sisa kekurangan",strong(angka(sisa)))),
          div(class="kumpulan keputusan-tiga",
            kpi(label_formasi[["awal"]],angka(awal),paste(angka(sum(d$awal>0)),"kecamatan"),"people",
                hint="Formasi yang diperlukan agar setiap kecamatan mencapai kebutuhan minimum sebelum simulasi.",tone="biru"),
            kpi(label_formasi[["alih"]],angka(alih),
                paste("dari",angka(bup),"formasi kosong karena pensiun"),
                "arrow-left-right",hint="Formasi kosong karena pensiun yang dialihkan ke kecamatan lain, dihitung di kecamatan asal.",tone="emas"),
            kpi(label_teratasi,persen(awal-sisa,awal),
                if(awal>0) paste(angka(awal-sisa),"dari",angka(awal),"formasi") else "Tidak ada kekurangan awal",
                "graph-down-arrow",hint="Persentase kekurangan awal yang dipenuhi formasi masuk; — bila kekurangan awal nol.",tone="hijau")
          )
        )
      )
    )
  })
  tanpa_data <- function() {
    bagan(list(title=list(text="Wilayah perlu verifikasi",left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup))))
  }
  output$banding <- renderEcharts4r({
    if(!nrow(ctx$hasil())) return(tanpa_data())
    i <- ctx$lingkup()+1L
    n <- vapply(ctx$semua(),function(m) sum(saring(m$d,ctx$w())$sisa),numeric(1))
    warna <- rep(abu,4); warna[i] <- biru
    g <- batang(lingkup_nama,n,warna,163,label_formasi[["sisa"]])
    g$x$opts$xAxis$max <- max(1,n)
    g$x$opts$series[[1]]$barMaxWidth <- 20
    g$x$opts$series[[1]]$showBackground <- TRUE
    g$x$opts$series[[1]]$backgroundStyle <- list(color=latar,borderRadius=c(0,5,5,0))
    g$x$opts$yAxis$axisLabel$formatter <- js(paste0(
      "(v,i)=> i===",i-1L,"?'{aktif|'+v+'}':v"))
    g$x$opts$yAxis$axisLabel$rich <- list(aktif=list(color=biru,fontWeight=600,fontFamily="Rubik",fontSize=13))
    # Seluruh baris bisa dipilih, termasuk bila nilai sisa nol.
    htmlwidgets::onRender(g, sprintf("function(el,x) {
      const c=echarts.getInstanceByDom(el); if (!c) return;
      const z=c.getZr(); if(el._pilih)z.off('click',el._pilih);
      el._pilih=function(ev) {
        const v=c.convertFromPixel({yAxisIndex:0},ev.offsetY);
        if (v>=0 && v<=3) Shiny.setInputValue('%s',v,{priority:'event'});
      }; z.on('click',el._pilih);
    }",session$ns("skenario")))
  })
  output$tren <- renderEcharts4r({
    m <- ctx$model()
    d <- ctx$hasil()
    if(!nrow(d)) return(tanpa_data())
    nilai <- colSums(m$kurang[m$d$kode %in% d$kode,,drop=FALSE])
    acuan <- rep(nilai[1],length(nilai))
    kat <- kategori(names(nilai)); kat$boundaryGap <- TRUE
    kurva <- list(name=label_formasi[["sisa"]],type="line",data=as.list(unname(nilai)),symbol="circle",
      symbolSize=9,itemStyle=list(color=biru,borderWidth=2,borderColor="#fff"),
      lineStyle=list(width=3,color=biru),
      areaStyle=list(color=list(type="linear",x=0,y=0,x2=0,y2=1,
        colorStops=list(list(offset=0,color="rgba(21,90,232,.29)"),
                        list(offset=1,color="rgba(21,90,232,.015)")))),
      label=list(show=TRUE,color=tua,position="top",fontWeight=550,fontSize=12.5,
                 backgroundColor="rgba(255,255,255,.9)",padding=c(1,2),
                 formatter=js("p=>p.value.toLocaleString('id-ID')")))
    sama <- list(name=lingkup_nama[1],type="line",data=as.list(unname(acuan)),symbol="none",
                 lineStyle=list(type="dashed",color="#91A8CA",width=2),itemStyle=list(color=abu))
    bagan(list(xAxis=kat,yAxis=sumbu(),grid=list(left=50,right=25,bottom=34,top=28),
        series=list(sama,kurva)))
  })
  output$kunci <- renderUI(legenda(c(lingkup_nama[1],"Lingkup penempatan terpilih"),c(abu,biru)))
  output$sebar <- renderUI({
    d <- ctx$hasil()
    if(!nrow(d)) return(kosong())
    kol <- if (ctx$w()$prov=="*") "prov" else if (ctx$w()$kab=="*") "kab" else "kec"
    x <- ringkas(d,kol)[order(-sisa,-awal)]
    kepala <- tingkat_wilayah[[kol]]
    n <- nrow(x)
    x[[kol]] <- judul(x[[kol]])
    x <- x[,c(kol,"awal","masuk","sisa","asn","perlu"),with=FALSE]
    z <- tabel_gt(x,locale="id") |>
      gt::cols_label(.list=as.list(c(setNames(kepala,kol),label_formasi[setdiff(names(x),kol)]))) |>
      gt::tab_style(style=gt::cell_text(weight="600",color=jingga),
        locations=gt::cells_body(columns="sisa",rows=sisa>0))
    ukuran <- sort(unique(c(6L, 12L, 24L, n)))
    z <- gt::opt_interactive(
      z, use_search=TRUE, use_sorting=TRUE, use_highlight=TRUE,
      use_pagination=n>6, use_page_size_select=n>6,
      page_size_default=6, page_size_values=ukuran[ukuran<=max(n,6L)]
    )
    tagList(
      div(class="tabel-wilayah",z),
      ket(paste(label_formasi[["perlu"]],angka(sum(d$perlu)),"ASN ·",angka(sum(d$asn)),"ASN tercatat"))
    )
  })
  output$jalur <- renderUI({
    d <- ctx$hasil()
    if(!nrow(d)) return(kosong())
    m <- ctx$model()
    a <- m$arus[m$d$kode[m$arus$asal] %in% d$kode]
    n <- tabulate(a$tahap,nbins=3)
    b <- sum(d$bup); t <- sum(d$tetap)
    bar <- function(label,value,warna)
      div(class="bagian",span(tags$i(style=paste0("background:",warna)),label),strong(angka(value)))
    tagList(
      div(class="rincian-total",span("Formasi kosong karena pensiun di wilayah asal"),strong(angka(b))),
      div(class="isi-bar",lapply(1:2,function(i) tags$div(
        style=sprintf("width:%.4f%%;background:%s",100*c(t,b-t)[i]/max(1,b),c(abu,biru)[i])))),
      div(class="duo",bar(label_formasi[["tetap"]],t,abu),bar(label_formasi[["alih"]],b-t,biru)),
      tags$h3("Formasi dialihkan menurut jalur"),
      lapply(1:3,function(j) div(class="lintasan",span(jalur[j],info(pihak[j])),strong(angka(n[j])))),
      ket(ico("arrow-down-left"),paste(angka(sum(d$masuk)),"formasi masuk")),
      ket(ico("info-circle"),"Pengalihan hanya memakai kelebihan ASN sehingga tidak menambah kekurangan di kecamatan asal. Sisa kekurangan menjadi dasar usulan formasi baru."))
  })

  data_divergen <- reactive({
    d <- ctx$hasil()
    if(!nrow(d)) return(NULL)
    mode <- input$mode_lebih %||% "sisa"
    level <- input$divergen_level %||% "kec"
    nama_tingkat <- tingkat_wilayah[[level]]
    satuan <- c(prov="provinsi",kab="kabupaten/kota",kec="kecamatan")[[level]]
    z <- copy(d)
    if(identical(mode,"awal")) {
      z[, `:=`(kurang=awal, lebih=pmax(0, asn - perlu))]
      label <- "Sebelum simulasi (data K/0)"
    } else {
      z[, `:=`(kurang=sisa, lebih=pmax(0, akhir - perlu))]
      label <- "Sesudah simulasi"
    }
    if(level=="prov") {
      zz <- z[,.(kurang=sum(kurang),lebih=sum(lebih),perlu=sum(perlu),
                 asn=sum(asn),akhir=sum(akhir),awal=sum(awal),n_kec=.N),by=prov]
      zz[,`:=`(nama=judul(prov),sub="",chart_name=judul(prov),tabel_name=judul(prov))]
      setorder(zz,prov)
    } else if(level=="kab") {
      zz <- z[,.(kurang=sum(kurang),lebih=sum(lebih),perlu=sum(perlu),
                 asn=sum(asn),akhir=sum(akhir),awal=sum(awal),n_kec=.N),by=.(prov,kab)]
      zz[,`:=`(nama=judul(kab),sub=judul(prov),chart_name=judul(kab),
               tabel_name=paste0(judul(kab)," · ",judul(prov)))]
      setorder(zz,prov,kab)
    } else {
      zz <- z
      zz[,`:=`(nama=judul(kec),sub=paste0(judul(kab)," · ",judul(prov)),
               chart_name=paste0(judul(kec)," · ",judul(kab)),
               tabel_name=paste0(judul(kec)," · ",judul(kab)),n_kec=1L)]
      setorder(zz,prov,kab,kec)
    }
    kurang <- zz[kurang > 0][order(-kurang,-awal,chart_name)]
    if(nrow(kurang) > 8L) kurang <- kurang[1:8L]
    lebih <- zz[lebih > 0][order(-lebih,-asn,chart_name)]
    if(nrow(lebih) > 8L) lebih <- lebih[1:8L]
    tabel_x <- zz[,.(Wilayah=tabel_name,Kekurangan=as.integer(kurang),
      Kelebihan=as.integer(lebih),`Kebutuhan minimum`=as.integer(perlu),
      `ASN tercatat`=as.integer(asn))]
    setnames(tabel_x,c("Kekurangan","Kelebihan"),c(label_formasi[[mode]],label_asn[["lebih"]]))
    if(identical(mode,"sisa")) tabel_x[,(label_asn[["akhir"]]):=as.integer(zz$akhir)]
    list(kurang=kurang, lebih=lebih, label=label, mode=mode,
         level=level, nama_tingkat=nama_tingkat, satuan=satuan,
         total_kurang=sum(zz$kurang), n_kurang=sum(zz$kurang > 0),
         total_lebih=sum(zz$lebih), n_lebih=sum(zz$lebih > 0), tabel=tabel_x)
  })

  output$legenda_divergen <- renderUI({
    mode <- input$mode_lebih %||% "sisa"
    legenda(c(label_formasi[[mode]],label_asn[["lebih"]]),c("#B42318",hijau))
  })
  output$catatan_divergen <- renderUI({
    x <- data_divergen()
    view <- input$divergen_view %||% "grafik"
    if(is.null(x)) return(kosong(pesan_verifikasi))
    ket(paste0(x$label, " · Tingkat ", x$nama_tingkat, " · ",
               if(identical(view,"tabel")) "Tabel lengkap · " else "",
               label_formasi[[x$mode]]," ", angka(x$total_kurang), " formasi di ",
               angka(x$n_kurang), " ", x$satuan, " · Kelebihan ASN ",
               angka(x$total_lebih), " orang di ", angka(x$n_lebih), " ", x$satuan, "."))
  })

  output$tabel_divergen <- renderUI({
    x <- data_divergen()
    if(is.null(x)) return(kosong(pesan_verifikasi))
    n <- nrow(x$tabel)
    z <- tabel_gt(x$tabel,locale="id")
    ukuran <- sort(unique(c(10L,25L,50L,100L,n)))
    z <- gt::opt_interactive(z,use_search=TRUE,use_sorting=TRUE,use_highlight=TRUE,
      use_pagination=n>10,use_page_size_select=n>10,
      page_size_default=min(10L,n),
      page_size_values=ukuran[ukuran<=max(n,10L)])
    tagList(
      div(class="tabel-wilayah",z),
      ket(paste("Tabel lengkap ·",angka(n),x$satuan))
    )
  })

  output$divergen <- renderEcharts4r({
    x <- data_divergen()
    if(is.null(x) || (!nrow(x$kurang) && !nrow(x$lebih))) {
      return(bagan(list(title=list(
        text=if(is.null(x)) "Wilayah perlu verifikasi" else "Tidak ada kekurangan atau kelebihan pada wilayah ini",
        left="center",top="middle",textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    }
    buat <- function(z, arah) {
      if(!nrow(z)) return(list())
      lapply(seq_len(nrow(z)), function(i) {
        nilai <- if(arah=="kurang") -z$kurang[i] else z$lebih[i]
        baris <- if(arah=="kurang") paste0(label_formasi[[x$mode]],": ",angka(z$kurang[i])," formasi") else
          paste0(label_asn[["lebih"]],": ",angka(z$lebih[i]))
        tip <- paste0("<b>",z$nama[i],"</b>",
          if(nzchar(z$sub[i])) paste0("<br>",z$sub[i]) else "",
          "<br>",baris,
          "<br>Kebutuhan minimum: ",angka(z$perlu[i])," · ASN tercatat: ",angka(z$asn[i]),
          if(identical(x$mode,"sisa")) paste0(" · ",label_asn[["akhir"]],": ",angka(z$akhir[i])) else "",
          if(!identical(x$level,"kec")) paste0(" · ",angka(z$n_kec[i])," kecamatan") else "")
        list(name=z$chart_name[i],
             value=unname(nilai),
             label=list(show=TRUE,position=if(arah=="kurang") "left" else "right",
                        color=tinta,fontSize=12.5,fontWeight=500,
                        formatter=js("p => Math.abs(Number(p.value)).toLocaleString('id-ID')")),
             itemStyle=list(color=if(arah=="kurang") "#B42318" else hijau,
                            borderRadius=if(arah=="kurang") c(4,0,0,4) else c(0,4,4,0)),
             tip=tip)
      })
    }
    items <- c(buat(x$kurang,"kurang"),buat(x$lebih,"lebih"))
    nama <- vapply(items, function(z) z$name, character(1))
    maks <- max(c(x$kurang$kurang,x$lebih$lebih,1))
    langkah <- if(maks <= 4) 2 else if(maks <= 12) 5 else if(maks <= 40) 10 else if(maks <= 100) 20 else 50
    batas <- ceiling(maks * 1.15 / langkah) * langkah
    grafik_div <- bagan(list(
      grid=list(left=232,right=38,top=8,bottom=32),
      yAxis=c(kategori(nama),list(inverse=TRUE)),
      xAxis=list(type="value",min=-batas,max=batas,interval=langkah,
        axisLabel=list(color=redup,margin=10,fontSize=12.5,
          formatter=js("v => Math.abs(v).toLocaleString('id-ID')")),
        axisLine=list(show=FALSE),axisTick=list(show=FALSE),
        splitLine=list(lineStyle=list(color=garis))),
      series=list(list(name="Formasi",type="bar",barMaxWidth=18,data=items))
    ))
    grafik_div$x$opts$yAxis$axisLabel <- list(
      color=tinta,interval=0,margin=8,width=210,overflow="break",fontSize=12.5)
    grafik_div$x$opts$tooltip <- tooltip_grafik("item")
    grafik_div$x$opts$tooltip$formatter <- js("p => p.data.tip")
    grafik_div
  })

  data_sankey <- reactive({
    d <- ctx$hasil()
    level <- input$sankey_level %||% "prov"
    nama_tingkat <- tingkat_wilayah[[level]]
    if(!nrow(d)) return(NULL)
    m <- ctx$model()
    ids <- match(d$kode,m$d$kode)
    a <- m$arus[asal %in% ids | tujuan %in% ids]
    if(!nrow(a)) return(NULL)
    kunci_asal <- switch(level,
      prov=m$d$prov[a$asal],
      kab=paste(m$d$prov[a$asal],m$d$kab[a$asal]),
      kec=paste(m$d$prov[a$asal],m$d$kab[a$asal],m$d$kec[a$asal]))
    kunci_tujuan <- switch(level,
      prov=m$d$prov[a$tujuan],
      kab=paste(m$d$prov[a$tujuan],m$d$kab[a$tujuan]),
      kec=paste(m$d$prov[a$tujuan],m$d$kab[a$tujuan],m$d$kec[a$tujuan]))
    asal_lbl <- switch(level,
      prov=judul(m$d$prov[a$asal]),
      kab=judul(m$d$kab[a$asal]),
      kec=paste0(judul(m$d$kec[a$asal])," · ",judul(m$d$kab[a$asal])))
    tujuan_lbl <- switch(level,
      prov=judul(m$d$prov[a$tujuan]),
      kab=judul(m$d$kab[a$tujuan]),
      kec=paste0(judul(m$d$kec[a$tujuan])," · ",judul(m$d$kab[a$tujuan])))
    x <- data.table(formasi=1L,asal=asal_lbl,tujuan=tujuan_lbl,
                    asal_key=kunci_asal,tujuan_key=kunci_tujuan)[
      ,.(formasi=.N),by=.(asal,tujuan,asal_key,tujuan_key)]
    x[,`:=`(from=paste0("Asal · ",asal),to=paste0("Tujuan · ",tujuan))]
    # Urutkan node dan baris tabel menurut hierarki wilayah: provinsi, kab/kota, kecamatan.
    x <- x[order(asal_key,tujuan_key)]
    tabel_x <- x[,.(Asal=asal,Tujuan=tujuan,Formasi=formasi)]
    asal_tot <- unique(x[,.(key=asal_key,from)])[order(key)]
    tujuan_tot <- unique(x[,.(key=tujuan_key,to)])[order(key)]
    nodes <- c(
      lapply(asal_tot$from,function(nm) list(name=nm,itemStyle=list(color=biru),
        label=list(position="left",color=tinta,fontSize=12.5))),
      lapply(tujuan_tot$to,function(nm) list(name=nm,itemStyle=list(color=emas),
        label=list(position="right",color=tinta,fontSize=12.5)))
    )
    links <- lapply(seq_len(nrow(x)),function(i)
      list(source=x$from[i],target=x$to[i],value=x$formasi[i]))
    list(level=level,nama_tingkat=nama_tingkat,nodes=nodes,links=links,
         formasi=sum(x$formasi),total=nrow(m$arus),
         n_node=length(nodes),n_link=nrow(x),tabel=tabel_x)
  })

  output$catatan_sankey <- renderUI({
    x <- data_sankey()
    view <- input$sankey_view %||% "sankey"
    if(is.null(x)) return(ket(pesan_tanpa_aliran))
    ket(paste0("Tingkat ",x$nama_tingkat," · ",if(identical(view,"tabel")) "Tabel lengkap" else "Sankey",
               " · ",angka(x$formasi)," dari ",angka(x$total),
               " formasi dialihkan di Sulawesi berasal dari atau menuju wilayah ini. Formasi tetap di asal (",
               angka(sum(ctx$model()$d$tetap)),") tidak ditampilkan.",
               if(!identical(view,"tabel") && x$n_link > 35) " Gulir di dalam diagram untuk melihat seluruh wilayah." else ""))
  })

  output$tabel_sankey <- renderUI({
    x <- data_sankey()
    if(is.null(x)) return(kosong(pesan_tanpa_aliran))
    z <- tabel_gt(x$tabel,locale="id") |>
      gt::cols_label(Asal="Asal",Tujuan="Tujuan",Formasi="Formasi")
    n <- nrow(x$tabel)
    ukuran <- sort(unique(c(10L,25L,50L,n)))
    z <- gt::opt_interactive(z,use_search=TRUE,use_sorting=TRUE,use_highlight=TRUE,
      use_pagination=n>10,use_page_size_select=n>10,
      page_size_default=min(10L,n),
      page_size_values=ukuran[ukuran<=max(n,10L)])
    tagList(
      div(class="tabel-wilayah",z),
      ket(paste0("Tabel lengkap · ",angka(n)," aliran · total ",angka(sum(x$tabel$Formasi)),
                 " formasi · tingkat ",x$nama_tingkat,"."))
    )
  })

  output$sankey <- renderEcharts4r({
    x <- data_sankey()
    if(is.null(x)) {
      return(bagan(list(title=list(
        text="Tidak ada pengalihan formasi pada wilayah ini",left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    }
    lv <- x$level
    kiri_kanan <- switch(lv,prov=220,kab=230,kec=300)
    gap <- if(lv=="prov") 14 else if(lv=="kab") 9 else 6
    fs <- if(lv=="prov") 12.5 else 11.5
    bagan(list(
      tooltip=list(trigger="item",confine=TRUE,backgroundColor=tinta,borderWidth=0,
        textStyle=list(color="#fff",fontSize=13.5,fontFamily="Rubik, sans-serif"),
        formatter=js("p => p.dataType==='edge' ? p.data.source + ' → ' + p.data.target + '<br>' + Number(p.value).toLocaleString('id-ID') + ' formasi' : p.name + '<br>' + Number(p.value).toLocaleString('id-ID') + ' formasi'")),
      series=list(list(
        type="sankey",
        left=kiri_kanan,right=kiri_kanan,top=15,bottom=15,
        nodeWidth=if(lv=="prov") 16 else 14,nodeGap=gap,layoutIterations=0,orient="horizontal",
        data=x$nodes,links=x$links,
        lineStyle=list(color="gradient",curveness=.5,opacity=.38),
        itemStyle=list(borderWidth=0),
        label=list(color=tinta,fontSize=fs,fontFamily="Rubik, Arial",
          formatter=js("p => p.name + ' (' + Number(p.value).toLocaleString('id-ID') + ')'")),
        edgeLabel=list(show=FALSE),
        emphasis=list(focus="adjacency",lineStyle=list(opacity=.7),edgeLabel=list(show=TRUE,
          color=tinta,fontSize=11.5,formatter=js("p => Number(p.value).toLocaleString('id-ID')")))
      ))
    ))
  })
})
