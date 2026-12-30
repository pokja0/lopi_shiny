// Penyesuaian tampilan saja: jarak label grafik mengikuti lebar kartu agar tidak ada yang terpotong.
// Data, urutan, dan isi grafik tidak disentuh.
(function () {
  const kanvas = document.createElement("canvas").getContext("2d");
  const lebar = (t, px) => { kanvas.font = "500 " + px + "px Rubik, Arial"; return kanvas.measureText(t).width; };

  function sankey(c, el, s) {
    const w = el.clientWidth, sempit = w < 620, fs = s.label.fontSize, lh = Math.ceil(fs * 1.3);
    const nilai = {};
    s.links.forEach(l => { nilai[l.source] = (nilai[l.source] || 0) + l.value; nilai[l.target] = (nilai[l.target] || 0) + l.value; });
    const sisi = p => s.data.filter(d => d.label.position === p)
      .map(d => lebar(d.name + " (" + nilai[d.name].toLocaleString("id-ID") + ")", d.label.fontSize || fs));
    const kiri = sisi("left"), kanan = sisi("right");
    const batas = Math.floor(w * (sempit ? .33 : .36));
    const mk = Math.min(Math.ceil(Math.max(0, ...kiri)) + 18, batas), mn = Math.min(Math.ceil(Math.max(0, ...kanan)) + 18, batas);
    const baris = (a, m) => a.map(x => Math.ceil(x / (m - 18) * 1.12 - .12));
    const bk = baris(kiri, mk), bn = baris(kanan, mn), maks = Math.max(1, ...bk, ...bn);
    const n = Math.max(kiri.length, kanan.length), gap = Math.max(s.nodeGap, maks * lh - 2);
    const tinggi = Math.max(el._tinggi, 30 + n * (gap + 12));
    if (!el.closest('[data-full-screen="true"]') && el.offsetHeight !== tinggi) { el.style.height = tinggi + "px"; c.resize(); }
    c.setOption({series: [{left: mk, right: mn, nodeGap: gap, data: s.data.map(d => ({...d, label: {...d.label,
      width: (d.label.position === "left" ? mk : mn) - 14, overflow: "break", lineHeight: lh}}))}]});
  }

  function batang(c, el, o) {
    const w = el.clientWidth, y = o.yAxis, x = o.xAxis, sempit = w < 480;
    if (y && y.type === "category") {
      const kiri = Math.min(o.grid.left, Math.round(w * .37));
      c.setOption({grid: {left: kiri}, yAxis: {axisLabel: {width: kiri - (y.axisLabel.margin || 8) - 2, overflow: "break", fontSize: sempit ? 12 : (y.axisLabel.fontSize || 13)}},
        xAxis: {axisLabel: {hideOverlap: true}}});
    } else if (x && x.type === "category" && o.series.length === 2 && o.series[0].type === "bar") {
      c.setOption({grid: {left: sempit ? 34 : o.grid.left, right: sempit ? 4 : o.grid.right},
        xAxis: {axisLabel: {fontSize: sempit ? 12 : 12.5}},
        series: o.series.map(s => ({barCategoryGap: sempit ? "8%" : "20%", label: {fontSize: sempit ? 10.5 : 12}}))});
    }
  }

  window.lopiLuwes = function (el, x) {
    if (!el._tinggi) el._tinggi = parseInt(el.style.height, 10) || el.offsetHeight;
    el._luwes = function () {
      const c = echarts.getInstanceByDom(el), s = x.opts.series && x.opts.series[0];
      if (!c || !el.clientWidth) return;
      if (x.opts.title && x.opts.title.text) c.setOption({title: {textStyle: {width: el.clientWidth - 24, overflow: "break", lineHeight: 22}}});
      if (!s) return;
      s.type === "sankey" ? sankey(c, el, s) : batang(c, el, x.opts);
    };
    el._luwes();
    if (!el._pantau) {
      let lama = el.clientWidth;
      el._pantau = new ResizeObserver(() => { if (el.clientWidth && el.clientWidth !== lama) { lama = el.clientWidth; requestAnimationFrame(() => el._luwes()); } });
      el._pantau.observe(el);
      if (document.fonts) document.fonts.ready.then(() => el._luwes());
    }
  };

  // Tandai tabel yang masih dapat digeser ke kanan.
  const pilih = ".tabel-geser>div, .tabel-wilayah .rt-table";
  const tandai = e => e.classList.toggle("masih-lanjut", e.scrollWidth - e.clientWidth - e.scrollLeft > 4);
  document.addEventListener("scroll", e => { if (e.target.matches && e.target.matches(pilih)) tandai(e.target); }, true);
  let tunda;
  const semua = () => { clearTimeout(tunda); tunda = setTimeout(() => document.querySelectorAll(pilih).forEach(tandai), 120); };
  window.addEventListener("resize", semua);
  document.addEventListener("DOMContentLoaded", () => new MutationObserver(semua).observe(document.body, {childList: true, subtree: true}));
})();
