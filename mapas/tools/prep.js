// Prepara la geografía: proyecta a Mercator (píxeles de zoom 6), simplifica y guarda data/geo.json
// Uso: node tools/prep.js
const fs = require('fs'), path = require('path');
const topo = require('topojson-client');
const ROOT = path.join(__dirname, '..');
const N = 256 * 64; // ancho del mundo en píxeles a zoom 6
const BB = [-14, 2, 156, 72];
const X = lon => (lon + 180) / 360 * N;
const Y = lat => { const r = Math.max(-85, Math.min(85, lat)) * Math.PI / 180; return (1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * N; };

function rdp(pts, eps) { // Ramer–Douglas–Peucker sobre [[x,y],...]
  if (pts.length < 4) return pts;
  const keep = new Uint8Array(pts.length); keep[0] = keep[pts.length - 1] = 1;
  const st = [[0, pts.length - 1]];
  while (st.length) {
    const [a, b] = st.pop(); let md = 0, mi = -1;
    const [ax, ay] = pts[a], [bx, by] = pts[b], dx = bx - ax, dy = by - ay, L = Math.hypot(dx, dy);
    for (let i = a + 1; i < b; i++) { const d = L > 1e-6 ? Math.abs((pts[i][0] - ax) * dy - (pts[i][1] - ay) * dx) / L : Math.hypot(pts[i][0] - ax, pts[i][1] - ay); if (d > md) { md = d; mi = i; } }
    if (md > eps) { keep[mi] = 1; st.push([a, mi], [mi, b]); }
  }
  return pts.filter((_, i) => keep[i]);
}
function ringOut(ring) {
  const p = rdp(ring.map(([lon, lat]) => [X(lon), Y(lat)]), 0.5);
  if (p.length < 3) return null;
  const xs = p.map(q => q[0]), ys = p.map(q => q[1]);
  if (Math.max(...xs) < X(BB[0]) || Math.min(...xs) > X(BB[2]) || Math.max(...ys) < Y(BB[3]) || Math.min(...ys) > Y(BB[1])) return null;
  return p.flatMap(q => [Math.round(q[0] * 10) / 10, Math.round(q[1] * 10) / 10]);
}
function polys(geom) {
  if (!geom) return [];
  const P = geom.type === 'Polygon' ? [geom.coordinates] : geom.type === 'MultiPolygon' ? geom.coordinates : [];
  const out = [];
  for (const poly of P) for (const ring of poly) { const r = ringOut(ring); if (r) out.push(r); }
  return out;
}
const land = topo.feature(JSON.parse(fs.readFileSync(path.join(ROOT, 'node_modules/world-atlas/land-50m.json'))), 'land');
const geo = { N, land: land.features.flatMap(f => polys(f.geometry)), years: {} };
for (const y of [1200, 1279, 1300]) {
  const d = JSON.parse(fs.readFileSync(path.join(ROOT, `data/raw/world_${y}.geojson`)));
  const by = {};
  for (const f of d.features) {
    const name = f.properties.NAME; if (!name) continue;
    const r = polys(f.geometry); if (!r.length) continue;
    (by[name] = by[name] || { sub: f.properties.SUBJECTO, rings: [] }).rings.push(...r);
  }
  geo.years[y] = by;
}
// lagos (el Aral se dibuja con su extensión histórica) y ríos principales
const lakes = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/raw/ne_50m_lakes.geojson')));
geo.lakes = lakes.features.filter(f => !/Aral/.test(f.properties.name || '') && (f.properties.scalerank ?? 9) <= 6).flatMap(f => polys(f.geometry));
const ARAL = [[58.3, 44.5], [58.7, 45.5], [59.5, 46.1], [60.5, 46.6], [61.3, 46.75], [61.9, 46.3], [61.6, 45.5], [61.0, 44.8], [60.5, 44.0], [59.9, 43.6], [59.0, 43.55], [58.5, 43.9], [58.3, 44.5]];
geo.lakes.push(ringOut(ARAL));
const riv = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/raw/ne_50m_rivers_lake_centerlines.geojson')));
geo.rivers = [];
for (const f of riv.features) {
  if ((f.properties.scalerank ?? 9) > 5 || !f.geometry) continue;
  const L = f.geometry.type === 'LineString' ? [f.geometry.coordinates] : f.geometry.coordinates;
  for (const l of L) { const p = rdp(l.map(([lo, la]) => [X(lo), Y(la)]), 0.8); if (p.length > 1 && p.some(q => q[0] > X(BB[0]) && q[0] < X(BB[2]) && q[1] > Y(BB[3]) && q[1] < Y(BB[1]))) geo.rivers.push(p.flatMap(q => [Math.round(q[0] * 10) / 10, Math.round(q[1] * 10) / 10])); }
}
fs.writeFileSync(path.join(ROOT, 'data/geo.json'), JSON.stringify(geo));
console.log('lagos', geo.lakes.length, 'ríos', geo.rivers.length);
console.log('geo.json', (fs.statSync(path.join(ROOT, 'data/geo.json')).size / 1e6).toFixed(1), 'MB · tierra', geo.land.length, 'anillos');
