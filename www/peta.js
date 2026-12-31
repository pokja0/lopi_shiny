// Peta Leaflet luring tanpa paket R leaflet/sf: data batas dari data/geojson.
(function () {
  const cache = {};
  const state = new Map();
  let leafletPromise = null;
  function muatLeaflet() {
    if (window.L) return Promise.resolve();
    if (!leafletPromise) {
      leafletPromise = new Promise((resolve, reject) => {
        const css = document.createElement("link");
        css.rel = "stylesheet";
        css.href = "leaflet/leaflet.css";
        document.head.appendChild(css);
        const js = document.createElement("script");
        js.src = "leaflet/leaflet.js";
        js.onload = () => resolve();
        js.onerror = () => reject(new Error("Gagal memuat Leaflet"));
        document.head.appendChild(js);
      });
    }
    return leafletPromise;
  }
  function loadGeo(url) {
    if (!cache[url]) {
      cache[url] = fetch(url).then(r => {
        if (!r.ok) throw new Error("Gagal memuat " + url);
        return r.json();
      });
    }
    return cache[url];
  }
  function initPeta(el) {
    const map = L.map(el, {
      zoomSnap: 0.25, zoomDelta: 0.5, minZoom: 4, maxZoom: 15,
      attributionControl: false, scrollWheelZoom: false
    });
    map.setView([-1.5, 121], 6);
    const st = { el, map, layer: null, provLayer: null, filterKey: null, pending: null };
    state.set(el.id, st);
    const ro = new ResizeObserver(() => {
      if (el.clientWidth > 0 && el.clientHeight > 0) {
        map.invalidateSize();
        if (st.pending) { const m = st.pending; st.pending = null; terapkan(st, m); }
      }
    });
    ro.observe(el);
    return st;
  }
  function terapkan(st, msg) {
    if (!st.el.clientWidth || !st.el.clientHeight) { st.pending = msg; return; }
    st.map.invalidateSize();
    const items = msg.items || {};
    const rebuild = st.filterKey !== msg.filter_key || !st.layer;
    st.filterKey = msg.filter_key;
    const gaya = kode => {
      const it = items[kode];
      return it ? { fillColor: it.warna, fillOpacity: 0.96, color: "#FFFFFF", weight: 0.55, opacity: 1 }
                : { fillOpacity: 0, opacity: 0 };
    };
    const provSet = new Set((msg.provinsi || []).map(s => String(s).toUpperCase()));
    Promise.all([
      loadGeo("geodata/batas_kecamatan.geojson"),
      msg.prov ? loadGeo("geodata/batas_provinsi.geojson") : Promise.resolve(null)
    ]).then(([geo, prov]) => {
      if (!document.body.contains(st.el)) return;
      if (rebuild) {
        if (st.layer) { st.map.removeLayer(st.layer); st.layer = null; }
        st.layer = L.geoJSON(geo, {
          filter: f => !!items[f.properties.kode],
          style: f => gaya(f.properties.kode),
          onEachFeature: (f, layer) => {
            const kode = f.properties.kode;
            const it = items[kode];
            if (it) layer.bindTooltip(it.label, { sticky: true, direction: "auto" });
            layer.on({
              click: () => {
                if (msg.input && window.Shiny) Shiny.setInputValue(msg.input, kode, { priority: "event" });
              },
              mouseover: () => layer.setStyle({ color: "#0B1A3A", weight: 2 }),
              mouseout: () => layer.setStyle({ color: "#FFFFFF", weight: 0.55 })
            });
          }
        }).addTo(st.map);
        const b = st.layer.getBounds();
        if (b.isValid()) st.map.fitBounds(b, { padding: [6, 6] });
      } else {
        st.layer.eachLayer(l => {
          const kode = l.feature.properties.kode;
          l.setStyle(gaya(kode));
          l.unbindTooltip();
          if (items[kode]) l.bindTooltip(items[kode].label, { sticky: true, direction: "auto" });
        });
      }
      if (st.provLayer) { st.map.removeLayer(st.provLayer); st.provLayer = null; }
      if (msg.prov && prov) {
        st.provLayer = L.geoJSON(prov, {
          filter: f => provSet.has(String(f.properties.PROVINSI).toUpperCase()),
          style: { fill: false, color: "#5B7189", weight: 0.8, opacity: 0.75, interactive: false },
          interactive: false
        }).addTo(st.map);
      }
    });
  }
  function tampilkanPeta(msg) {
    const el = document.getElementById(msg.id);
    if (!el) return;
    let st = state.get(msg.id);
    if (!st) st = initPeta(el);
    terapkan(st, msg);
  }
  function pesan(msg) {
    if (!document.getElementById(msg.id)) return;
    if (window.L) {
      tampilkanPeta(msg);
      return;
    }
    muatLeaflet().then(() => tampilkanPeta(msg))
      .catch(err => console.error(err));
  }
  function daftar() {
    if (window.__petaTerdaftar) return;
    if (window.Shiny && Shiny.addCustomMessageHandler) {
      Shiny.addCustomMessageHandler("petaUpdate", pesan);
      window.__petaTerdaftar = true;
    }
  }
  if (window.Shiny) daftar();
  document.addEventListener("DOMContentLoaded", daftar);
  if (window.jQuery) window.jQuery(document).on("shiny:connected", daftar);
})();
