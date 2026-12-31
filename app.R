# Dasbor lokal ide 04. Semua data perhitungan tetap berada di sisi server.
suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(data.table)
  library(echarts4r)
})
setDTthreads(min(4L,getDTthreads()))
options(shiny.sanitize.errors=TRUE)
for(f in c("tema","data","mod_ikhtisar","mod_peta","mod_pengaman","mod_analisis","mod_nonasn","mod_asisten")) {
  source(file.path("R",paste0(f,".R")),local=TRUE,encoding="UTF-8")
}
# Sajikan batas wilayah GeoJSON luring untuk peta Leaflet (tanpa paket R sf/leaflet).
addResourcePath("geodata", normalizePath(file.path("data","geojson"), winslash="/", mustWork=TRUE))
menu <- c(utama="Ringkasan Formasi",peta="Peta dan Rincian",
          aman="Desa dan Petugas",analisis="Layanan dan Data",
          nonasn="Non-ASN",asisten="Tanya Data")
ikon <- c("grid","map","house-door","bar-chart-line","people","chat-dots")
halaman <- function(i,isi) {
  nav_panel(title=unname(menu[i]),value=names(menu)[i],icon=ico(ikon[i]),isi)
}
pilih <- function(id,label,opsi,awal=NULL) {
  selectizeInput(id,label,choices=opsi,selected=awal,width="100%",
     options=list(maxOptions=1100,
                  closeAfterSelect=TRUE,allowEmptyOption=FALSE))
}
# Kirim hanya kode dan nama wilayah agar pilihan turunan dapat diganti langsung.
wilayah_filter <- wilayah[order(kec, kab), .(kode, prov, kab, kec = judul(kec), nama_kab = judul(kab))]
beban_awal <- list(pus=1250,desa=3)
# Sisipkan mtime aset agar pembaruan CSS/JS langsung terbaca tanpa cache lama.
versi_aset <- function(nama) {
  f <- file.path("www",nama)
  if(file.exists(f)) paste0("?v=",as.integer(file.info(f)$mtime)) else ""
}
toolbar <- tagList(
  tags$script(id="wilayah-filter",type="application/json",
              HTML(jsonlite::toJSON(wilayah_filter))),
  tags$head(tags$link(rel="icon",type="image/svg+xml",href="logo/lopi.svg"),tags$meta(name="theme-color",content=tua),
            tags$link(rel="stylesheet",href=paste0("leaflet/leaflet.css",versi_aset("leaflet/leaflet.css"))),
            tags$link(rel="stylesheet",href=paste0("app.css",versi_aset("app.css"))),
            tags$link(rel="stylesheet",href=paste0("tema-visual.css",versi_aset("tema-visual.css"))),
            tags$script(src=paste0("leaflet/leaflet.js",versi_aset("leaflet/leaflet.js"))),
            tags$script(src=paste0("peta.js",versi_aset("peta.js"))),
            tags$script(src=paste0("app.js",versi_aset("app.js"))),
            tags$script(src=paste0("tampilan.js",versi_aset("tampilan.js")))),
  div(class="kepala",
      div(class="heading",uiOutput("judul_menu"),uiOutput("cakupan")),
      div(class="aksi",
          popover(tags$button(class="btn atur",type="button",ico("sliders2"),"Atur Simulasi"),
              div(class="ambang",sliderInput("pus","PUS per ASN",rentang_pus[1],rentang_pus[2],beban_awal$pus,step=50,sep=".",width="100%"),
                  sliderInput("desa","Desa/kelurahan per ASN",rentang_desa[1],rentang_desa[2],beban_awal$desa,step=1,width="100%"),
                  ket("Tentukan berapa pasangan usia subur (PUS) dan desa/kelurahan yang dapat ditangani satu ASN. Simulasi memakai kedua batas ini untuk menghitung kebutuhan minimum tiap kecamatan.")),
              title="Beban per ASN",placement="bottom",id="pop_ambang"),
          actionButton("reset","Atur ulang",icon=ico("arrow-counterclockwise"),class="atur"))),
  div(class="saringan",
    pilih("prov","Provinsi",nama_pilihan(wilayah$prov,"Seluruh Sulawesi")),
    pilih("kab","Kabupaten/kota",nama_pilihan(wilayah$kab,"Semua kabupaten/kota")),
    pilih("kec","Kecamatan",c("Semua kecamatan"="*")),
    pilih("periode","Batas tahun pensiun",setNames(2027:2031,paste("Hingga",2027:2031)),2031),
    pilih("lingkup","Lingkup penempatan",setNames(0:3,lingkup_nama),3)))
ui <- page_navbar(
  title=div(class="identitas",tags$img(class="logo-lopi",src="logo/lopi.svg",alt="",width=48,height=48),
    div(class="merek",span(class="merek-nama","LOPI ",span("PKB")),
        span(class="merek-panjang","Langkah Optimalisasi Penataan",tags$br(),"Insan ASN PKB/PLKB"))),
  id="menu",selected="utama",lang="id",fillable=FALSE,fluid=TRUE,
  window_title="LOPI PKB \u00b7 Langkah Optimalisasi Penataan Insan ASN PKB/PLKB",
  theme=tema(),navbar_options=navbar_options(bg="#FFFFFF",theme="light",underline=TRUE),
  header=toolbar,
  halaman(1,ikhtisar_ui("utama")),halaman(2,peta_ui("peta")),
  halaman(3,pengaman_ui("aman")),halaman(4,analisis_ui("analisis")),
  halaman(5,nonasn_ui("nonasn")),halaman(6,asisten_ui("asisten")),
  nav_spacer(),nav_item(actionButton("panduan","Panduan",icon=ico("book"),class="bantuan")),
  footer=div(class="kaki",span("SIGA \u00b7 K/0 23 Desember 2026 \u00b7 Layanan Januari\u2013November 2026"),
             span(class="penyusun","Cakupan: enam provinsi Sulawesi \u00b7 Disusun oleh Perwakilan BKKBN Provinsi Sulawesi Barat \u00b7 Datathon BKN 2026"))
)
server <- function(input,output,session) {
  observeEvent(input$panduan, {
    showModal(modalDialog(title="Cara membaca simulasi",size="l",easyClose=TRUE,
      div(class="bacaan",
        tags$h4("Penempatan formasi kosong karena pensiun"),
        p("Formasi kosong karena pensiun terbuka saat ASN mencapai batas usia pensiun (BUP). Simulasi mengusulkan tempat pengisian formasi tersebut. Jumlah formasi tidak bertambah dan pegawai aktif tetap bertugas di wilayahnya."),
        tags$h4("1. Baca empat indikator Ringkasan Formasi"),
        tags$ul(
          tags$li(strong(label_formasi[["awal"]])," adalah jumlah formasi yang diperlukan agar setiap kecamatan mencapai kebutuhan minimum sebelum simulasi."),
          tags$li(strong(label_formasi[["tetap"]])," adalah formasi kosong karena pensiun yang tidak diusulkan ke kecamatan lain. ",strong(label_formasi[["alih"]])," dihitung di kecamatan asal; di kecamatan tujuan, formasi yang sama dihitung sebagai ",strong(label_formasi[["masuk"]]),"."),
          tags$li(strong(label_formasi[["sisa"]])," adalah kekurangan awal dikurangi formasi yang diterima dari kecamatan lain. Angka ini menjadi dasar usulan formasi baru."),
          tags$li(strong(label_teratasi)," menunjukkan persentase kekurangan awal yang dapat dipenuhi oleh formasi yang diterima dari kecamatan lain. Jika kekurangan awal nol, persentase tidak dihitung.")),
        p("Filter wilayah menyaring hasil simulasi enam provinsi. Jumlah formasi yang diusulkan ke kecamatan lain dan yang diterima dari kecamatan lain bisa berbeda di wilayah terpilih. Peta menandai kecamatan yang perlu verifikasi dengan warna abu-abu."),
        tags$h4("2. Bandingkan lingkup penempatan"),
        p("Gunakan filter Lingkup penempatan atau pilih batang grafik. Lingkup Tanpa pengalihan berarti semua formasi kosong karena pensiun diisi oleh ASN di kecamatan asal. Pada lingkup lain, hanya formasi dari kecamatan dengan kelebihan ASN yang dapat diusulkan ke kecamatan lain."),
        p("Simulasi mencari tujuan di kabupaten/kota yang sama terlebih dahulu, lalu di provinsi yang sama, lalu di provinsi lain sesuai lingkup penempatan. Jika tidak ada tujuan yang memenuhi syarat, formasi diisi oleh ASN di kecamatan asal."),
        tags$h4("3. Periksa kebutuhan minimum"),
        p("Gunakan tombol Atur Simulasi untuk menetapkan batas pasangan usia subur (PUS) dan desa/kelurahan per ASN. Bagi jumlah PUS dan jumlah desa/kelurahan dengan batas masing-masing. Bulatkan kedua hasil ke atas dan ambil yang terbesar, paling sedikit satu ASN. Kebutuhan minimum tidak melebihi jumlah desa/kelurahan."),
        p("Kecamatan mendapat prioritas pengisian jika kebutuhan ASN berdasarkan PUS melebihi jumlah desa/kelurahan. Urutan berikutnya mengikuti rasio kebutuhan minimum terhadap jumlah ASN, lalu jumlah PUS."),
        tags$h4("4. Pahami cakupan data"),
        p("Pada data petugas SIGA (K/0), label PNS mencakup PPPK. Keduanya dihitung sebagai ASN. Simulasi mengasumsikan kontrak PPPK diperpanjang sampai BUP. BUP Ahli Madya 60 tahun, Ahli Utama 65 tahun, dan jenjang lain 58 tahun. Tahun 2027 mencakup 146 catatan BUP hingga 2026 yang perlu verifikasi melalui SIASN, termasuk status dan jenjang."),
        p("Menu Non-ASN membandingkan capaian layanan, usia, pendidikan, dan pelatihan serta menampilkan jumlah desa yang hanya dibina Non-ASN. Data ini mendukung usulan prioritas PPPK dan tidak mengurangi kebutuhan formasi ASN."),
        p("Kemendukbangga/BKKBN mengusulkan formasi dan berkoordinasi dengan BKN serta KemenPANRB. Setiap usulan memerlukan verifikasi jenjang dan persetujuan. Data CPNS dan Peta Jabatan disajikan terpisah. Tanda \u2014 berarti data atau hasil tidak tersedia.")),
      footer=modalButton("Tutup")))
  })
  observeEvent(input$reset,{
    updateSelectizeInput(session,"prov",selected="*")
    updateSelectizeInput(session,"kab",selected="*")
    updateSelectizeInput(session,"kec",selected="*")
    updateSelectizeInput(session,"periode",selected=2031)
    updateSelectizeInput(session,"lingkup",selected=3)
    updateSliderInput(session,"pus",value=beban_awal$pus)
    updateSliderInput(session,"desa",value=beban_awal$desa)
    session$sendCustomMessage("bersihkan",TRUE)
  })
  w <- reactive({
    pr <- req(input$prov); kb <- input$kab %||% "*"; kd <- input$kec %||% "*"
    if(!pr %in% wilayah$prov) pr <- "*"
    if(!kb %in% saring(wilayah,list(prov=pr))$kab) kb <- "*"
    x <- saring(wilayah,list(prov=pr,kab=kb))
    if(kd %in% x$kode) {
      pr <- x[kode==kd,prov][1];kb <- x[kode==kd,kab][1]
    } else kd <- "*"
    if(kb!="*" && pr=="*") pr <- x$prov[1]
    list(prov=pr,kab=kb,kode=kd)
  })
  param <- reactive({
    list(pus=as.integer(req(input$pus)),desa=as.integer(req(input$desa)),
         tahun=as.integer(req(input$periode)))
  })
  # Satu perhitungan untuk keempat pembanding. Mengganti wilayah atau
  # memilih batang yang berbeda tidak memicu simulasi baru.
  semua <- reactive({
    p <- param()
    lapply(0:3,function(i) hitung(basis,p$pus,p$desa,i,p$tahun))
  }) |> bindCache(param(),cache="session")
  lingkup <- reactive({i <- as.integer(req(input$lingkup));req(i %in% 0:3); i})
  model <- reactive(semua()[[lingkup()+1L]])
  lok <- reactive(saring(wilayah,w()))
  hasil <- reactive(saring(model()$d,w()))
  output$judul_menu <- renderUI(tags$h1(menu[[req(input$menu)]]))
  output$cakupan <- renderUI({
    x <- lok(); p <- param()
    pendukung <- input$menu %in% c("aman","analisis","nonasn")
    periode_txt <- if(identical(input$menu,"nonasn")) "K/0 23 Desember 2026" else "Periode tercantum di tiap bagian"
    tagList(span(ico("geo-alt","14px"),if(w()$kode!="*") judul(x$kec[1]) else
         if(w()$kab!="*") judul(w()$kab) else if(w()$prov!="*") judul(w()$prov) else "6 provinsi"),
       if(pendukung) span(ico("map","14px"),paste(angka(nrow(x)),"kecamatan terpilih")) else span(ico("map","14px"),paste(angka(nrow(hasil())),"kecamatan dalam simulasi")),
       if(pendukung) span(ico("calendar4-week","14px"),periode_txt) else span(ico("people","15px"),paste(angka(p$pus),"PUS dan",p$desa,"desa/kelurahan per ASN")))
  })
  ctx <- list(w=w,lok=lok,hasil=hasil,model=model,semua=semua,lingkup=lingkup,param=param,
    pilih=function(i) updateSelectizeInput(session,"lingkup",selected=as.character(i)),
    buka=function() nav_select("menu","peta",session=session),
    reset=reactive(input$reset))
  ikhtisar_server("utama",ctx)
  peta_server("peta",ctx)
  pengaman_server("aman",ctx)
  analisis_server("analisis",ctx)
  nonasn_server("nonasn",ctx)
  asisten_server("asisten",ctx)
}
shinyApp(ui,server)
