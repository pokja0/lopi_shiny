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
# Format angka Indonesia untuk tabel.
format_angka <- function(x,des=0) {
  ifelse(is.na(x),"\u2014",formatC(x,format="f",digits=des,big.mark=".",decimal.mark=","))
}
# Tabel HTML statis tanpa paket tambahan.
tabel <- function(d,des=0,baris_total=integer()) {
  if(!nrow(d)) return(kosong("Tidak ada baris untuk pilihan ini."))
  d <- as.data.frame(d,stringsAsFactors=FALSE)
  num <- vapply(d,is.numeric,logical(1))
  sel <- lapply(seq_len(ncol(d)),function(j) {
    v <- d[[j]]
    if(is.numeric(v)) format_angka(v,des)
    else {
      z <- as.character(v); z[is.na(z)] <- "\u2014"; htmltools::htmlEscape(z)
    }
  })
  header <- paste0("<th",ifelse(num,' class="num"',''),">",
                   htmltools::htmlEscape(names(d)),"</th>",collapse="")
  baris <- vapply(seq_len(nrow(d)),function(i) {
    cls <- if(i %in% baris_total) ' class="total"' else ""
    cells <- vapply(seq_len(ncol(d)),function(j)
      paste0("<td",ifelse(num[j],' class="num"',''),">",sel[[j]][i],"</td>"),character(1))
    paste0("<tr",cls,">",paste(cells,collapse=""),"</tr>")
  },character(1))
  div(class="tabel-statis-wrap",HTML(paste0(
    '<table class="tabel-statis"><thead><tr>',header,
    '</tr></thead><tbody>',paste(baris,collapse=""),'</tbody></table>')))
}
# Tabel interaktif reactable (pengganti gt::opt_interactive).
tabel_interaktif <- function(d,des=0,label=NULL,page_size=10L,page_sizes=NULL,warna_positif=NULL) {
  if(!nrow(d)) return(kosong("Tidak ada baris untuk pilihan ini."))
  x <- as.data.frame(d,stringsAsFactors=FALSE)
  if(!is.null(label)) {
    nm <- names(x); nm2 <- unname(label[nm]); nm2[is.na(nm2)] <- nm[is.na(nm2)]
    names(x) <- nm2
  }
  num <- names(x)[vapply(x,is.numeric,logical(1))]
  cols <- setNames(lapply(names(x),function(nm)
    if(nm %in% num) reactable::colDef(align="right",na="\u2014",
      format=reactable::colFormat(separators=TRUE,digits=des,locales="id-ID"))
    else reactable::colDef(align="left",na="\u2014")),names(x))
  if(!is.null(warna_positif) && warna_positif$kolom %in% names(x)) {
    js_style <- htmlwidgets::JS(sprintf(
      "function(rowInfo){var v=rowInfo.values['%s'];return(v&&v>0)?{color:'%s',fontWeight:600}:{};}",
      warna_positif$kolom,warna_positif$warna))
    cols[[warna_positif$kolom]]$style <- js_style
  }
  if(is.null(page_sizes)) page_sizes <- c(page_size,nrow(x))
  page_sizes <- sort(unique(page_sizes[page_sizes <= max(nrow(x),page_size)]))
  reactable::reactable(
    x,searchable=TRUE,sortable=TRUE,highlight=TRUE,
    pagination=nrow(x)>page_size,
    defaultPageSize=min(page_size,nrow(x)),
    showPageSizeOptions=nrow(x)>page_size,
    pageSizeOptions=page_sizes,columns=cols,
    defaultColDef=reactable::colDef(headerClass="tabel-head"),
    language=reactable::reactableLang(
      searchPlaceholder="Cari",searchLabel="Cari",
      pageNext="Berikutnya",pagePrevious="Sebelumnya",
      pageNumbers="Halaman {page} dari {pages}",
      pageInfo="{rowStart}\u2013{rowEnd} dari {rows} baris",
      pageSizeOptions="Tampilkan {rows} baris",
      noData="Tidak ada data"))
}
grafik <- function(id,h=245) htmltools::div(class="muat-wadah",
  echarts4r::echarts4rOutput(id, height=paste0(h,"px")))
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
pesan_tanpa_aliran <- "Tidak ada formasi yang diusulkan ke atau dari wilayah terpilih."
