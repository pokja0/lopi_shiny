// Tutup menu ponsel setelah memilih halaman. Biarkan Bootstrap menangani fokus dan tombol Escape.
$(document).on("click", "#menu .nav-link, #panduan", function () {
  const panel = document.querySelector(".navbar-collapse");
  if (!panel) return;
  const tutup = () => bootstrap.Collapse.getOrCreateInstance(panel, {toggle:false}).hide();
  if (panel.classList.contains("show")) tutup();
  else if (panel.classList.contains("collapsing")) $(panel).one("shown.bs.collapse", tutup);
});
$(document).on("shown.bs.tab", "#menu .nav-link", function () {
  setTimeout(() => window.dispatchEvent(new Event("resize")),180);
});
$(document).on("shiny:connected", () => {
  Shiny.addCustomMessageHandler("bersihkan", (value) => {
    const button = document.querySelector(".aksi button[aria-expanded=true]");
    if(button) button.click();
  });
});
// Perbarui pilihan sebelum pengguna membuka filter berikutnya.
$(document).one("shiny:connected", () => {
  const wilayah = JSON.parse(document.getElementById("wilayah-filter").textContent);
  const prov = document.getElementById("prov").selectize;
  const kab = document.getElementById("kab").selectize;
  const kec = document.getElementById("kec").selectize;
  let daftarProvinsi = wilayah;

  function isiPilihan(kontrol, semua, pilihan) {
    const berubah = kontrol.getValue() !== "*";
    const {valueField, labelField} = kontrol.settings;
    kontrol.close();
    kontrol.clear(true);
    kontrol.clearOptions(true);
    kontrol.addOption([["*", semua], ...pilihan].map(([kode, nama]) => ({
      [valueField]: kode, [labelField]: nama
    })));
    kontrol.setValue("*", !berubah);
  }

  function isiKecamatan() {
    const kabupaten = kab.getValue();
    const pilihan = daftarProvinsi
      .filter(baris => kabupaten === "*" || baris.kab === kabupaten)
      .map(baris => [baris.kode, kabupaten === "*" ? baris.kec + " · " + baris.nama_kab : baris.kec]);
    isiPilihan(kec, "Semua kecamatan", pilihan);
  }

  function isiKabupaten() {
    const provinsi = prov.getValue();
    daftarProvinsi = wilayah.filter(baris => provinsi === "*" || baris.prov === provinsi);
    const pilihan = [...new Map(daftarProvinsi.map(baris => [baris.kab, baris.nama_kab]))];
    pilihan.sort((a, b) => a[1].localeCompare(b[1], "id"));
    // Perubahan kabupaten memicu pengisian kecamatan bila pilihan lama ikut direset.
    const kabBerubah = kab.getValue() !== "*";
    isiPilihan(kab, "Semua kabupaten/kota", pilihan);
    if (!kabBerubah) isiKecamatan();
  }

  kab.$input.on("change", isiKecamatan);
  prov.$input.on("change", isiKabupaten);
  isiKabupaten();
});
// Tampilkan rincian yang baru dipilih, termasuk pada layar sempit.
$(document).on("click", "#peta-telusuri", () => {
  document.querySelector(".kendali-tabel")?.scrollIntoView({block:"center"});
});
