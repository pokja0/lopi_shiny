# Modul Non-ASN: capaian layanan, usia, keahlian, dan data pendukung PPPK.
# Tidak mengubah mesin simulasi formasi; hanya membaca agregat K/0 dan TAPIS.

nonasn_ui <- function(id) {
  ns <- NS(id)
  tagList(
    uiOutput(ns("ringkas")),
    uiOutput(ns("catatan")),
    panel("Capaian layanan menurut komposisi petugas",
      uiOutput(ns("capaian")),
      uiOutput(ns("catatan_capaian")),
      hint=paste0("Kelompok dominan dari FTE; kecamatan seimbang tidak disertakan. ",
        "Olahan AGV memasukkan 12 PLKB tanpa status ke FTE Non-ASN. ",
        "Tiap baris membandingkan dua kelompok dengan skala tersendiri."),
      cls=""),
    dua(
      panel("Usia petugas Non-ASN dan ASN",
        grafik(ns("usia"),320),
        uiOutput(ns("catatan_usia")),
        hint="Persentase per kelompok usia, K/0 23 Desember 2026. Usia di bawah 20 tahun dan tanggal lahir pengganti tahun 2007 dikecualikan.",
        cls=""),
      panel("Pendidikan dan pelatihan Non-ASN dan ASN",
        grafik(ns("keahlian"),320),
        uiOutput(ns("catatan_keahlian")),
        hint="Persentase terhadap seluruh Non-ASN atau ASN K/0. D3 ke atas: D3, D4/S1, S2; prodi kesehatan: Bidan, Perawat, Kesehatan Masyarakat.",
        cls=""),
      "atas"),
    panel("Non-ASN menurut wilayah",
      uiOutput(ns("tabel_ui")),
      action=selectInput(ns("tingkat"),"Tingkat wilayah",
        pilihan_tingkat,
        selected="prov",selectize=FALSE,width="165px"),
      hint="Tabel mengikuti filter dan tingkat wilayah. Desa dan PUS Non-ASN dari cakupan 821 kecamatan Juni 2026; tanda — berarti data belum tersedia.")
  )
}

nonasn_server <- function(id,ctx) moduleServer(id,function(input,output,session) {
  tingkat <- reactive(input$tingkat %||% "prov")
  satuan <- reactive(c(prov="provinsi",kab="kabupaten/kota",kec="kecamatan")[[tingkat()]])
  bands <- c("<25","25–34","35–44","45–54","55+")

  data_wilayah <- reactive({
    w <- ctx$w()
    if(w$kode!="*") saring(konteks$profil[kode!="*"],w)
    else saring(konteks$profil[kode=="*"],list(prov=w$prov,kab=w$kab,kode="*"))
  })
  data_kecamatan <- reactive(saring(konteks$profil[kode!="*"],ctx$w()))
  data_desa_filter <- reactive(saring(konteks$non,ctx$w()))

  # Agregat SDM dari K/0: pilih baris kabupaten (*) atau kecamatan sesuai filter.
  ambil_region <- function(d) {
    w <- ctx$w()
    if(w$kode!="*") saring(d[kode!="*"],w)
    else saring(d[kode=="*"],list(prov=w$prov,kab=w$kab,kode="*"))
  }
  data_sdm <- reactive(ambil_region(konteks$sdm))
  data_usia <- reactive(ambil_region(konteks$sdm_usia))

  sdm_status <- reactive({
    d <- data_sdm()
    if(is.null(d) || !nrow(d)) return(NULL)
    kol <- setdiff(names(d),c("prov","kab","kode","status"))
    d[,lapply(.SD,sum,na.rm=TRUE),by=status,.SDcols=kol]
  })

  nilai_status <- function(d,st,kolom) {
    if(is.null(d) || !nrow(d)) return(0)
    z <- d[status==st]
    if(!nrow(z)) return(0)
    as.numeric(z[[kolom]][1])
  }

  usia_ringkas <- reactive({
    d <- data_usia()
    if(is.null(d) || !nrow(d)) return(NULL)
    out <- lapply(c("Non-ASN","ASN"),function(st) {
      z <- d[status==st]
      if(!nrow(z))
        return(list(n=0,median=NA_real_,q1=NA_real_,q3=NA_real_,
          n_band=setNames(rep(0,length(bands)),bands),
          pct=setNames(rep(NA_real_,length(bands)),bands)))
      z <- z[,.(usia,n)]
      z[,band:=cut(usia,c(-Inf,25,35,45,55,Inf),labels=bands,right=FALSE)]
      tab <- z[,.(n=sum(n)),by=band]
      n_band <- setNames(as.numeric(tab$n[match(bands,tab$band)]),bands)
      n_band[is.na(n_band)] <- 0
      v <- rep(z$usia,z$n)
      list(n=length(v),median=median(v),q1=as.numeric(quantile(v,.25)),
        q3=as.numeric(quantile(v,.75)),n_band=n_band,
        pct=setNames(100*n_band/sum(n_band),bands))
    })
    names(out) <- c("Non-ASN","ASN")
    out
  })

  angka_ringkas <- function(x) {
    if(is.na(x)) return("—")
    if(abs(x-round(x))<0.05) angka(x,0) else angka(x,1)
  }

  capaian_kelompok <- reactive({
    d <- saring(konteks$capaian_kec,ctx$w())
    if(!nrow(d)) return(NULL)
    d <- copy(d)
    d[,grup:=fifelse(fte_nonpns>fte_asn,"Non-ASN",
      fifelse(fte_asn>fte_nonpns,"ASN","Seimbang"))]
    seimbang <- d[grup=="Seimbang",.N]
    z <- d[grup!="Seimbang",.(
      n_kec=.N,pus=sum(pus),pa=sum(pa),pa_modern=sum(pa_modern),
      kbpp=sum(kbpp),kb_baru=sum(kb_baru),unmet=sum(unmet),mkjp=sum(mkjp),
      fte_asn=sum(fte_asn),fte_non=sum(fte_nonpns)
    ),by=grup]
    z[,`:=`(
      kbpp_1k=ifelse(pus>0,1000*kbpp/pus,NA_real_),
      kb_baru_1k=ifelse(pus>0,1000*kb_baru/pus,NA_real_),
      cpr=ifelse(pus>0,100*pa/pus,NA_real_),
      mcpr=ifelse(pus>0,100*pa_modern/pus,NA_real_),
      mkjp_pct=ifelse(pus>0,100*mkjp/pus,NA_real_),
      unmet_pct=ifelse(pus>0,100*unmet/pus,NA_real_)
    )]
    list(z=z,seimbang=seimbang,n_total=nrow(d))
  })

  ambil_grup <- function(cd,nama,kolom) {
    if(is.null(cd)) return(NA_real_)
    z <- cd$z[grup==nama]
    if(!nrow(z)) return(NA_real_)
    as.numeric(z[[kolom]][1])
  }

  output$ringkas <- renderUI({
    s <- sdm_status(); u <- usia_ringkas()
    total <- if(is.null(s)) 0 else sum(s$n)
    n_non <- nilai_status(s,"Non-ASN","n")
    n_asn <- nilai_status(s,"ASN","n")
    med_non <- if(is.null(u)) NA_real_ else u[["Non-ASN"]]$median
    med_asn <- if(is.null(u)) NA_real_ else u[["ASN"]]$median
    d3_non <- nilai_status(s,"Non-ASN","didik_d3")+nilai_status(s,"Non-ASN","didik_s1")
    d3_asn <- nilai_status(s,"ASN","didik_d3")+nilai_status(s,"ASN","didik_s1")
    kip_non <- nilai_status(s,"Non-ASN","kip")
    kip_asn <- nilai_status(s,"ASN","kip")
    kumpulan(
      kpi("Non-ASN",if(total>0) angka(n_non) else "—",
        if(total>0) paste0(persen(n_non,total)," dari ",angka(total)," petugas · K/0 Des 2026")
        else label_tanpa_catatan,
        "people",hint="Jumlah petugas Non-ASN yang tercatat di K/0. Data ini mendukung usulan prioritas PPPK dan tidak mengurangi kebutuhan formasi ASN.",tone="emas"),
      kpi("Median usia Non-ASN",if(is.na(med_non)) "—" else angka(med_non,1),
        if(is.na(med_asn)) "tahun · Median usia ASN belum tersedia" else paste0("tahun · ASN ",angka(med_asn,1)," tahun"),
        "calendar-event",hint="Usia dihitung per 23 Desember 2026. Usia di bawah 20 tahun dan tanggal lahir pengganti tahun 2007 dikecualikan.",tone="biru"),
      kpi("Pendidikan D3 ke atas",if(n_non>0) persen(d3_non,n_non) else "—",
        if(n_non>0) paste0(angka(d3_non)," orang · ASN ",persen(d3_asn,n_asn))
        else label_tanpa_nonasn,
        "mortarboard",hint="Persentase Non-ASN berpendidikan D3, D4/S1, atau S2.",tone="hijau"),
      kpi("KIP/Konseling",if(n_non>0) persen(kip_non,n_non) else "—",
        if(n_non>0) paste0(angka(kip_non)," orang · ASN ",persen(kip_asn,n_asn))
        else label_tanpa_nonasn,
        "patch-check",hint="Persentase Non-ASN dengan catatan pelatihan KIP/Konseling pada kolom Pelatihan Teknis K/0.",tone="jingga")
    )
  })

  output$catatan <- renderUI({
    s <- sdm_status(); u <- usia_ringkas(); d <- data_desa_filter()
    total <- if(is.null(s)) 0 else sum(s$n)
    if(total==0) return(ket(ico("info-circle"),label_tanpa_catatan))
    n_non <- nilai_status(s,"Non-ASN","n")
    if(n_non==0) return(ket(ico("info-circle"),label_tanpa_nonasn))
    med_non <- if(is.null(u)) NA_real_ else u[["Non-ASN"]]$median
    d3_non <- nilai_status(s,"Non-ASN","didik_d3")+nilai_status(s,"Non-ASN","didik_s1")
    kip_non <- nilai_status(s,"Non-ASN","kip")
    desa_txt <- if(nrow(d)>0 && sum(d$desa_non)>0)
      paste0(" Sebanyak ",angka(sum(d$desa_non))," desa hanya dibina Non-ASN (",
        angka(sum(d$mandiri))," PUS pada Juni 2026).") else ""
    div(class="catatan-pppk",
      tags$p(tags$strong("Non-ASN sebagai kandidat prioritas PPPK."),
        paste0(" Non-ASN ",persen(n_non,total)," dari ",angka(total),
          " petugas K/0 di wilayah ini (",angka(n_non)," orang), median usia ",
          ifelse(is.na(med_non),"—",paste0(angka(med_non,1)," tahun")),", ",
          persen(d3_non,n_non)," berpendidikan D3 ke atas (",angka(d3_non),
          " orang), dan KIP/Konseling tercatat ",persen(kip_non,n_non),".",desa_txt)),
      tags$p("Data ini mendukung usulan prioritas PPPK dan tidak mengurangi kebutuhan formasi ASN."))
  })

  output$capaian <- renderUI({
    cd <- capaian_kelompok()
    if(is.null(cd) || !nrow(cd$z))
      return(kosong("Tidak ada kelompok pembanding Non-ASN dan ASN pada filter ini (kecamatan seimbang atau data belum tersedia)."))
    baris <- function(label,kol,des=1,akhiran="") {
      a <- ambil_grup(cd,"Non-ASN",kol); b <- ambil_grup(cd,"ASN",kol)
      mx <- suppressWarnings(max(c(a,b),na.rm=TRUE))
      if(!is.finite(mx) || mx<=0) mx <- 1
      lebar <- function(v) if(is.na(v)) 0 else round(100*v/mx,1)
      teks <- function(v) if(is.na(v)) "—" else paste0(angka(v,des),akhiran)
      div(class="banding-baris",
        div(class="banding-nama",label),
        div(class="banding-dual",
          div(class="banding-item non",title=paste0(label," — Non-ASN dominan"),
            div(class="banding-lacak",tags$i(style=paste0("width:",lebar(a),"%"))),
            span(class="banding-nilai",teks(a))),
          div(class="banding-item asn",title=paste0(label," — ASN dominan"),
            div(class="banding-lacak",tags$i(style=paste0("width:",lebar(b),"%"))),
            span(class="banding-nilai",teks(b)))))
    }
    div(class="banding",
      div(class="banding-kepala",
        legenda(c("Non-ASN dominan","ASN dominan"),c(emas,biru)),
        span(class="banding-satuan","Nilai dibobot menurut jumlah PUS di wilayah terpilih")),
      baris(paste(label_layanan[["kbpp"]],"per 1.000 PUS"),"kbpp_1k"),
      baris(label_layanan[["baru"]],"kb_baru_1k"),
      baris("Peserta KB aktif per 100 PUS","cpr"),
      baris(label_layanan[["modern"]],"mcpr",1,"%"),
      baris("MKJP per 100 PUS","mkjp_pct"),
      baris(label_layanan[["unmet"]],"unmet_pct",1,"%"))
  })

  output$catatan_capaian <- renderUI({
    cd <- capaian_kelompok()
    if(is.null(cd)) return(ket("Data capaian tidak tersedia untuk wilayah ini."))
    n_non <- ambil_grup(cd,"Non-ASN","n_kec"); n_asn <- ambil_grup(cd,"ASN","n_kec")
    fnon <- ambil_grup(cd,"Non-ASN","fte_non"); fasn <- ambil_grup(cd,"ASN","fte_asn")
    fnon2 <- ambil_grup(cd,"ASN","fte_non"); fasn2 <- ambil_grup(cd,"Non-ASN","fte_asn")
    txt_non <- if(is.na(n_non) || n_non==0) "Non-ASN dominan: tidak ada kecamatan pada filter ini"
      else paste0("Non-ASN dominan: ",angka(n_non)," kecamatan (FTE Non-ASN ",angka_ringkas(fnon),
        "; FTE ASN ",angka_ringkas(fasn2),")")
    txt_asn <- if(is.na(n_asn) || n_asn==0) "ASN dominan: tidak ada kecamatan pada filter ini"
      else paste0("ASN dominan: ",angka(n_asn)," kecamatan (FTE ASN ",angka_ringkas(fasn),
        "; FTE Non-ASN ",angka_ringkas(fnon2),")")
    ket(paste0(txt_non," · ",txt_asn,". ",
      if(cd$seimbang>0) paste0(angka(cd$seimbang)," kecamatan seimbang tidak disertakan. ") else "",
      "Angka merangkum layanan faskes per kecamatan; perbedaan antarkelompok tidak menunjukkan kinerja per petugas atau sebab-akibat."))
  })

  output$usia <- renderEcharts4r({
    u <- usia_ringkas()
    if(is.null(u) || (u[["Non-ASN"]]$n+u[["ASN"]]$n)==0)
      return(bagan(list(title=list(
        text="Data usia tidak tersedia untuk wilayah ini",left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    non <- unname(as.numeric(u[["Non-ASN"]]$pct)); asn <- unname(as.numeric(u[["ASN"]]$pct))
    non[is.na(non)] <- 0; asn[is.na(asn)] <- 0
    label <- js("p => Number(p.value).toLocaleString('id-ID',{minimumFractionDigits:1,maximumFractionDigits:1}) + '%'")
    bagan(list(
      color=list(emas,biru),
      legend=list(show=TRUE,top=0,left=0,itemWidth=12,itemHeight=9,itemGap=18,
        textStyle=list(color=tinta,fontFamily="Rubik, Arial",fontSize=13)),
      grid=list(left=44,right=14,top=38,bottom=28),
      xAxis=list(type="category",data=as.list(bands),
        axisLabel=list(color=tinta,fontSize=12.5,interval=0),
        axisTick=list(show=FALSE),axisLine=list(lineStyle=list(color=garis))),
      yAxis=list(type="value",min=0,
        axisLabel=list(color=redup,formatter=js("v => v + '%'")),
        splitLine=list(lineStyle=list(color=garis,type="dashed"))),
      series=list(
        list(name="Non-ASN",type="bar",barMaxWidth=36,barGap="8%",data=as.list(round(non,1)),
          itemStyle=list(color=emas,borderRadius=c(3,3,0,0)),
          label=list(show=TRUE,position="top",color=tinta,fontSize=12,fontWeight=500,formatter=label)),
        list(name="ASN",type="bar",barMaxWidth=36,data=as.list(round(asn,1)),
          itemStyle=list(color=biru,borderRadius=c(3,3,0,0)),
          label=list(show=TRUE,position="top",color=tinta,fontSize=12,fontWeight=500,formatter=label))
      )))
  })

  output$catatan_usia <- renderUI({
    u <- usia_ringkas(); s <- sdm_status()
    if(is.null(u)) return(ket("Data usia tidak tersedia untuk wilayah ini."))
    non <- u[["Non-ASN"]]; asn <- u[["ASN"]]
    if(non$n==0 && asn$n==0) return(ket("Data usia tidak tersedia untuk wilayah ini."))
    bawah_non <- sum(non$n_band[c("<25","25–34")]); bawah_asn <- sum(asn$n_band[c("<25","25–34")])
    anom_non <- nilai_status(s,"Non-ASN","usia_anomali")
    anom_asn <- nilai_status(s,"ASN","usia_anomali")
    ket(paste0("Median usia Non-ASN ",angka(non$median,1)," tahun (n=",angka(non$n),
      ") dan ASN ",angka(asn$median,1)," tahun (n=",angka(asn$n),"). Di bawah 35 tahun: ",
      persen(bawah_non,non$n)," untuk Non-ASN dan ",persen(bawah_asn,asn$n)," untuk ASN. ",
      "Usia <20 tahun dan tanggal lahir pengganti 2007 dikecualikan (",
      angka(anom_non)," Non-ASN dan ",angka(anom_asn)," ASN)."))
  })

  keahlian_data <- reactive({
    s <- sdm_status()
    if(is.null(s)) return(NULL)
    n_non <- nilai_status(s,"Non-ASN","n"); n_asn <- nilai_status(s,"ASN","n")
    hitung <- function(st,kol){
      n <- nilai_status(s,st,"n")
      if(n<=0) return(NA_real_)
      100*sum(vapply(kol,function(k) nilai_status(s,st,k),numeric(1)))/n
    }
    data.frame(
      indikator=c("Pendidikan D3 ke atas","Program studi kesehatan","KIP/Konseling",
        "Pelatihan fungsional","KIE"),
      non=c(hitung("Non-ASN",c("didik_d3","didik_s1")),
        hitung("Non-ASN","prodi_kes"),hitung("Non-ASN","kip"),
        hitung("Non-ASN","pelfung"),hitung("Non-ASN","kie")),
      asn=c(hitung("ASN",c("didik_d3","didik_s1")),
        hitung("ASN","prodi_kes"),hitung("ASN","kip"),
        hitung("ASN","pelfung"),hitung("ASN","kie")),
      stringsAsFactors=FALSE)
  })

  output$keahlian <- renderEcharts4r({
    x <- keahlian_data()
    if(is.null(x) || (all(is.na(x$non)) && all(is.na(x$asn))))
      return(bagan(list(title=list(
        text="Data pendidikan dan pelatihan tidak tersedia untuk wilayah ini",left="center",top="middle",
        textStyle=list(fontSize=16,fontWeight=400,color=redup)))))
    non <- ifelse(is.na(x$non),0,round(x$non,1)); asn <- ifelse(is.na(x$asn),0,round(x$asn,1))
    label <- js("p => Number(p.value).toLocaleString('id-ID',{minimumFractionDigits:1,maximumFractionDigits:1}) + '%'")
    bagan(list(
      color=list(emas,biru),
      legend=list(show=TRUE,top=0,left=0,itemWidth=12,itemHeight=9,itemGap=18,
        textStyle=list(color=tinta,fontFamily="Rubik, Arial",fontSize=13)),
      grid=list(left=190,right=64,top=40,bottom=24),
      xAxis=list(type="value",min=0,max=100,
        axisLabel=list(color=redup,formatter=js("v => v + '%'")),
        splitLine=list(lineStyle=list(color=garis,type="dashed"))),
      yAxis=list(type="category",data=as.list(x$indikator),inverse=TRUE,
        axisLabel=list(color=tinta,fontSize=12.5,interval=0,width=178,overflow="break"),
        axisTick=list(show=FALSE),axisLine=list(show=FALSE)),
      series=list(
        list(name="Non-ASN",type="bar",barMaxWidth=14,barGap="12%",data=as.list(non),
          itemStyle=list(color=emas,borderRadius=c(0,3,3,0)),
          label=list(show=TRUE,position="right",color=tinta,fontSize=12,fontWeight=500,formatter=label)),
        list(name="ASN",type="bar",barMaxWidth=14,data=as.list(asn),
          itemStyle=list(color=biru,borderRadius=c(0,3,3,0)),
          label=list(show=TRUE,position="right",color=tinta,fontSize=12,fontWeight=500,formatter=label))
      )))
  })

  output$catatan_keahlian <- renderUI({
    x <- keahlian_data(); s <- sdm_status()
    if(is.null(x)) return(ket("Data pendidikan dan pelatihan tidak tersedia untuk wilayah ini."))
    n_non <- nilai_status(s,"Non-ASN","n"); n_asn <- nilai_status(s,"ASN","n")
    if(n_non==0 && n_asn==0) return(ket("Data pendidikan dan pelatihan tidak tersedia untuk wilayah ini."))
    nb_non <- nilai_status(s,"Non-ASN","nbina_total")/max(nilai_status(s,"Non-ASN","nbina_n"),1)
    nb_asn <- nilai_status(s,"ASN","nbina_total")/max(nilai_status(s,"ASN","nbina_n"),1)
    pct <- function(v) if(is.na(v)) "—" else paste0(angka(v,1),"%")
    ket(paste0("Pendidikan D3 ke atas mencakup ",pct(x$non[1])," Non-ASN dan ",pct(x$asn[1]),
      " ASN; program studi kesehatan mencakup ",pct(x$non[2])," Non-ASN dan ",pct(x$asn[2]),
      " ASN. KIP/Konseling tercatat untuk ",pct(x$non[3])," Non-ASN dan ",pct(x$asn[3]),
      " ASN; pelatihan fungsional untuk ",pct(x$non[4])," Non-ASN dan ",pct(x$asn[4]),
      " ASN. Rata-rata desa binaan per petugas sebesar ",angka(nb_non,1)," untuk Non-ASN dan ",angka(nb_asn,1)," untuk ASN."))
  })

  data_tabel <- reactive({
    lv <- tingkat(); w <- ctx$w()
    if(lv=="kec") {
      p <- copy(data_kecamatan())
      if(!nrow(p)) return(NULL)
      p[,kec:=wilayah$kec[match(kode,wilayah$kode)]]
      p[,Wilayah:=paste0(judul(kec)," · ",judul(kab))]
      dn <- saring(konteks$non,w)
      if(nrow(dn)) {
        dn <- dn[,.(Desa=sum(desa_non),PUS=sum(mandiri)),by=kode]
        p <- merge(p,dn,by="kode",all.x=TRUE)
      } else {
        p[,`:=`(Desa=NA_integer_,PUS=NA_integer_)]
      }
      x <- p[,.(Wilayah,NonASN=non,Total=total,Motor=motor_non,Android=android_non,
                Desa=as.integer(Desa),PUS=as.integer(PUS))]
    } else {
      p <- copy(data_wilayah())
      if(!nrow(p)) return(NULL)
      dn <- saring(konteks$non,w)
      if(lv=="prov") {
        pp <- p[,.(NonASN=sum(non),Total=sum(total),Motor=sum(motor_non),
                   Android=sum(android_non)),by=prov]
        pp[,Wilayah:=judul(prov)]
        if(nrow(dn)) {
          dd <- dn[,.(Desa=sum(desa_non),PUS=sum(mandiri)),by=prov]
          x <- merge(pp,dd,by="prov",all.x=TRUE)
        } else {
          pp[,`:=`(Desa=NA_integer_,PUS=NA_integer_)]; x <- pp
        }
      } else {
        pp <- p[,.(NonASN=sum(non),Total=sum(total),Motor=sum(motor_non),
                   Android=sum(android_non)),by=.(prov,kab)]
        pp[,Wilayah:=paste0(judul(kab)," · ",judul(prov))]
        if(nrow(dn)) {
          dd <- dn[,.(Desa=sum(desa_non),PUS=sum(mandiri)),by=.(prov,kab)]
          x <- merge(pp,dd,by=c("prov","kab"),all.x=TRUE)
        } else {
          pp[,`:=`(Desa=NA_integer_,PUS=NA_integer_)]; x <- pp
        }
      }
      x <- x[,.(Wilayah,NonASN,Total,Motor,Android,Desa=as.integer(Desa),PUS=as.integer(PUS))]
    }
    x[,Porsi:=persen(NonASN,Total)]
    x <- x[,.(Wilayah,NonASN,Total,Porsi,Desa,PUS,Motor,Android)]
    x[order(-NonASN,Wilayah)]
  })

  output$tabel_ui <- renderUI({
    x <- data_tabel()
    if(is.null(x) || !nrow(x)) return(kosong("Data Non-ASN tidak tersedia untuk wilayah ini."))
    n <- nrow(x)
    z <- tabel_gt(x,locale="id") |>
      gt::cols_label(Wilayah="Wilayah",NonASN="Non-ASN",Total="Total petugas",
        Porsi="Persentase Non-ASN",Desa=label_desa_non,PUS="PUS di desa tersebut",
        Motor="Sepeda motor Non-ASN",Android="Android Non-ASN")
    ukuran <- sort(unique(c(10L,25L,50L,100L,n)))
    z <- gt::opt_interactive(z,use_search=TRUE,use_sorting=TRUE,use_highlight=TRUE,
      use_pagination=n>10,use_page_size_select=n>10,
      page_size_default=min(10L,n),
      page_size_values=ukuran[ukuran<=max(n,10L)])
    tagList(
      div(class="tabel-wilayah",z),
      ket(paste0("Tabel lengkap · ",angka(n)," ",satuan(),
        " · Non-ASN dan petugas dari SIGA K/0 23 Desember 2026 · desa dan PUS dari cakupan 821 kecamatan Sulawesi Juni 2026. Tanda — berarti data penugasan desa belum tersedia."))
    )
  })
})
