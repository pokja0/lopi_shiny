# Palet bersama untuk Bootstrap, grafik, tabel, dan peta.
# Biru tua dan emas Kemendukbangga/BKKBN dengan aksen biru Datathon.
biru <- "#155AE8"      # aksi dan seri utama
tua <- "#0B1A3A"       # navy untuk penekanan
tinta <- "#0B1A3A"     # teks utama
redup <- "#526480"     # teks sekunder
jingga <- "#BE4925"    # sisa kekurangan
emas <- "#B8892B"      # emas layar logo: Non-ASN dan tujuan aliran
hijau <- "#08796F"     # khusus kelebihan ASN; petunjuk panel menyebut "batang hijau"
abu <- "#AABEDC"       # seri pembanding
garis <- "#E1E8F2"
latar <- "#F1F5FB"     # latar kepala tabel dan lintasan batang
tema <- function() {
  bs_theme(version=5, preset="bootstrap", primary=biru, fg=tinta, bg="#F5F7FB",
    base_font=font_collection("Rubik","Arial","sans-serif"),
    "card-bg"="#fff", "border-color"="#DFE6F0", "card-border-radius"="14px",
    "input-bg"="#fff","input-border-radius"="9px", "border-radius"="9px",
    "font-size-base"="1rem", "body-color"=tinta)
}
ico <- function(x, size="1.1em") bsicons::bs_icon(x,size=size)
info <- function(teks) {
  tooltip(tags$button(type="button", class="info", `aria-label`="Keterangan",
                      ico("info-circle","14px")), teks, placement="top")
}
panel <- function(title,...,hint=NULL,action=NULL,cls="",full=TRUE) {
  card(full_screen=full,fill=FALSE,class=paste("blok",cls),
       card_header(div(class="judul-blok",tags$h2(title),if (!is.null(hint)) info(hint)),action),
       card_body(...,fillable=FALSE))
}
kpi <- function(label,nilai,sub,icon,jenis="biasa",hint=NULL,tone=NULL) {
  kelas <- c("indikator",jenis,if(!is.null(tone)) paste0("tone-",tone))
  div(class=paste(kelas),
      div(class="k-label",span(label), if(!is.null(hint)) info(hint),
          span(class="k-ico",ico(icon,"20px"))),
      div(class="k-nilai",nilai),div(class="k-sub",sub))
}
kumpulan <- function(...) div(class="kumpulan",...)
kosong <- function(pesan="Data untuk wilayah ini masih perlu diverifikasi.") {
  div(class="kosong",ico("info-circle"),span(pesan))
}
dua <- function(a,b,cls="") div(class=paste("pasang",cls),a,b)
tag_kecil <- function(teks) span(class="tanda",teks)
ket <- function(...) div(class="keterangan",...)
# Kolom angka tetap numerik agar gt mengatur perataan dan pemisah ribuan.
tabel_gt <- function(d,des=0,locale=NULL) {
  d <- as.data.frame(d)
  angka_kol <- names(d)[vapply(d,is.numeric,logical(1))]
  z <- gt::gt(d,locale=locale) |>
    gt::tab_options(table.width=gt::pct(100), table.font.names=c("Rubik","Arial"),
      table.font.size=gt::px(14),data_row.padding=gt::px(10),column_labels.padding=gt::px(10),
      table.border.top.style="none",table.border.bottom.style="none",table.font.color=tinta,
      table_body.hlines.color=garis,column_labels.font.weight="500",column_labels.font.size=gt::px(13),
      column_labels.background.color=latar,
      column_labels.border.bottom.width=gt::px(1),column_labels.border.bottom.color=garis,
      table_body.border.top.style="none",table_body.border.bottom.style="none")
  if(length(angka_kol)) z <- gt::fmt_number(z,columns=tidyselect::all_of(angka_kol),
    decimals=des,sep_mark=".",dec_mark=",",min_sep_threshold=1)
  gt::sub_missing(z,missing_text="—")
}
# Gunakan HTML gt tanpa pustaka eksternal dan tanpa memuat font dari internet.
tabel <- function(d,des=0,baris_total=integer()) {
  if(!nrow(d)) return(kosong("Tidak ada baris untuk pilihan ini."))
  z <- tabel_gt(d,des)
  if(length(baris_total)) {
    z <- gt::tab_style(z,
      style=list(gt::cell_fill(color="#E8F2FA"),gt::cell_text(color=tua,weight="600"),
                 gt::cell_borders(sides="top",color="#BCD5EA",weight=gt::px(1))),
      locations=gt::cells_body(rows=baris_total))
  }
  div(class="tabel-geser",HTML(gt::as_raw_html(z,inline_css=FALSE)))
}
grafik <- function(id,h=245) echarts4r::echarts4rOutput(id, height=paste0(h,"px"))
js <- htmlwidgets::JS
tooltip_grafik <- function(pemicu="axis") {
  list(trigger=pemicu, confine=TRUE,backgroundColor=tinta,borderWidth=0,
       textStyle=list(color="#fff",fontSize=14,fontFamily="Rubik, sans-serif"),
       valueFormatter=js("v => Number(v).toLocaleString('id-ID')"),
       axisPointer=list(type="line",lineStyle=list(color=abu,type="dashed")))
}
bagan <- function(opsi) {
  baku <- list(animation=FALSE,textStyle=list(fontFamily="Rubik, Arial",color=redup,fontSize=13),
    aria=list(enabled=TRUE),tooltip=tooltip_grafik(),legend=list(show=FALSE))
  echarts4r::e_charts(renderer="svg") |>
    echarts4r::e_list(utils::modifyList(baku,opsi)) |>
    htmlwidgets::onRender("function(el,x){if(window.lopiLuwes)window.lopiLuwes(el,x);}")
}
sumbu <- function() list(type="value",min=0,minInterval=1,splitNumber=4,
  axisLabel=list(color=redup,margin=12,formatter=js("v => v.toLocaleString('id-ID')")),
  splitLine=list(lineStyle=list(color=garis,type="dashed")))
kategori <- function(nama) list(type="category",data=as.list(nama),
  axisLabel=list(color=tinta,interval=0,margin=12),axisTick=list(show=FALSE),axisLine=list(show=FALSE))
batang <- function(nama,n,warna=biru,kiri=150,satuan="Jumlah",akhiran="") {
  bagian <- lapply(seq_along(nama),function(i) list(value=unname(n[i]),
    itemStyle=list(color=rep_len(warna,length(n))[i],borderRadius=c(0,5,5,0))))
  bagan(list(grid=list(left=kiri,right=55,top=6,bottom=12),
    yAxis=c(kategori(nama),list(inverse=TRUE)),xAxis=list(type="value",show=FALSE,min=0),
    series=list(list(name=satuan,type="bar",barMaxWidth=22,data=bagian,
      label=list(show=TRUE,position="right",distance=8,color=tinta,fontWeight=500,
                 formatter=js(paste0("p=>p.value.toLocaleString('id-ID')+'",akhiran,"'")))))))
}
legenda <- function(teks,warna) {
  div(class="legenda",lapply(seq_along(teks),function(i)
      span(tags$i(style=paste0("background:",warna[i])),teks[i])))
}


# Istilah bersama untuk seluruh menu. Kolom simulasi mengikuti label_formasi di data.R.
tingkat_wilayah <- c(prov="Provinsi",kab="Kabupaten/kota",kec="Kecamatan")
pilihan_tingkat <- setNames(names(tingkat_wilayah),tingkat_wilayah)
mode_simulasi <- c("Sebelum"="awal","Sesudah"="sisa")
label_asn <- c(lebih="Kelebihan ASN",akhir="ASN setelah simulasi")
label_layanan <- c(baru="KB baru per 1.000 PUS",modern="Penggunaan KB modern",
                   unmet="Kebutuhan KB yang belum terpenuhi",kbpp="KB pascapersalinan")
label_desa_non <- "Desa yang hanya dibina Non-ASN"
label_teratasi <- "Kekurangan yang teratasi"
label_tanpa_catatan <- "Belum ada catatan petugas di K/0"
label_tanpa_nonasn <- "Belum ada catatan petugas Non-ASN di K/0"
label_verifikasi <- "Perlu verifikasi"
pesan_verifikasi <- "Wilayah perlu verifikasi. Lihat Peta dan Rincian."
pesan_tanpa_aliran <- "Tidak ada pengalihan formasi dari atau ke wilayah terpilih."
