// Motor de mapas históricos animados: renderAt(t) dibuja el fotograma del segundo t
'use strict';
const C = document.getElementById('c'), g = C.getContext('2d');
const VW = 1920, VH = 1080, N = 16384;
const X = lon => (lon + 180) / 360 * N;
const Y = lat => { const r = lat * Math.PI / 180; return (1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * N; };
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t, 0, 1); return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; };
const easeOut = t => 1 - Math.pow(1 - clamp(t, 0, 1), 3);
let GEO, REL, IMG5, IMG6, TL, SC = {}, POL = [], EMP = {}, EVT = [], CAMK = [], YRK = [], IMGS = {};
const SUBS = Q.get('subs') === '1';

const loadImg = src => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.onerror = () => r(null); i.src = src; });
function pathOf(rings) {
  const p = new Path2D();
  for (const r of rings) { p.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) p.lineTo(r[i], r[i + 1]); p.closePath(); }
  return p;
}
function polyPath(ll, invert) { // polígono lon/lat -> Path2D en píxeles base
  const p = new Path2D();
  if (invert) p.rect(-N, -N, 3 * N, 3 * N);
  ll.forEach(([lo, la], i) => i ? p.lineTo(X(lo), Y(la)) : p.moveTo(X(lo), Y(la))); p.closePath();
  return p;
}
function featRings(y, n) { const f = GEO.years[y][n]; if (!f) { console.warn('falta', y, n); return []; } return f.rings; }
// una parte = rasgo(s) del mapa base, opcionalmente recortado por un polígono (dentro o fuera)
function mkParts(parts) {
  return parts.map(p => {
    const names = Array.isArray(p.n) ? p.n : [p.n];
    return { path: pathOf(names.flatMap(n => featRings(p.y, n))), clip: p.clip ? polyPath(p.clip, p.out) : null, rule: p.out ? 'evenodd' : 'nonzero' };
  });
}
function eachPart(parts, fn) { for (const p of parts) { g.save(); if (p.clip) g.clip(p.clip, p.rule); fn(p.path); g.restore(); } }

// ---------- línea de tiempo ----------
function fallbackTL() { // sin audio: duración estimada por longitud del texto
  let t = 0; const scenes = [];
  for (const s of EP.scenes) { const d = Math.max(4, s.text.length / 14.5 + 1.2) + (s.pad || 0); scenes.push({ id: s.id, start: t, dur: d }); t += d; }
  return { scenes, subs: [], total: t + (EP.tail || 4) };
}
const at = (sid, f = 0) => { const s = SC[sid]; if (!s) throw new Error('escena desconocida ' + sid); return s.start + s.dur * f; };
const tOf = e => Array.isArray(e) ? at(e[0], e[1]) : e;

function build() {
  for (const s of TL.scenes) SC[s.id] = s;
  // cámara
  for (const s of EP.scenes) {
    if (s.cam) CAMK.push({ t: at(s.id, 0), v: s.cam, d: s.cam[3] || 3.5 });
    for (const c of s.cams || []) CAMK.push({ t: at(s.id, c[0]), v: c.slice(1), d: c[4] || 3 });
    if (s.year !== undefined) { const [a, b] = Array.isArray(s.year) ? s.year : [s.year, s.year]; YRK.push({ t0: at(s.id, 0), t1: at(s.id, 1), a, b }); }
  }
  CAMK.sort((a, b) => a.t - b.t);
  // las capas de interfaz (tarjetas, cifras, listas, títulos) siempre por encima de flechas y marcadores
  const UI = { card: 1, stat: 1, list: 1, title: 2, quote: 1 };
  EP.events.sort((a, b) => (UI[a.type] || 0) - (UI[b.type] || 0));
  // estados vecinos
  for (const p of EP.polities) POL.push({ ...p, parts: mkParts(p.parts), t0: tOf(p.show || 0), t1: p.hide ? tOf(p.hide) : Infinity });
  // imperio protagonista
  const E = EP.empire;
  EMP = { ...E, extent: pathOf([].concat(...E.extent.n.map(n => featRings(E.extent.y, n)))),
    blobs: E.blobs.map((b, i) => ({ x: X(b.lon), y: Y(b.lat), r: b.r * 1000 / (156543.03392 * Math.cos(b.lat * Math.PI / 180) / 64), t: tOf([b.s, b.at || 0]), d: b.d || 3, wob: wobble(i) })),
    khan: (E.khanates || []).map(k => ({ ...k, path: pathOf([].concat(...k.n.map(n => featRings(E.extent.y, n)))) })),
    tSplit: E.split ? tOf(E.split) : Infinity, tShow: tOf(E.show || 0) };
  // eventos
  for (const e of EP.events) {
    const ev = { ...e, t: tOf([e.s, e.at || 0]) };
    ev.end = e.until ? tOf(e.until) : ev.t + (e.hold || 7);
    if (e.type === 'arrow') { // curva suave en píxeles base
      const P = e.pts.map(([lo, la]) => [X(lo), Y(la)]), pts = [];
      for (let i = 0; i < P.length - 1; i++) {
        const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
        for (let k = 0; k < 24; k++) {
          const t = k / 24, t2 = t * t, t3 = t2 * t;
          pts.push([0, 1].map(j => 0.5 * (2 * p1[j] + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3)));
        }
      }
      pts.push(P[P.length - 1]);
      const L = [0]; for (let i = 1; i < pts.length; i++) L.push(L[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
      ev.pts = pts; ev.L = L;
    }
    if (e.type === 'card' && IMGS[e.key] === undefined) IMGS[e.key] = null;
    EVT.push(ev);
  }
}

// ---------- cámara ----------
let cam = { x: 0, y: 0, z: 1 };
const spanZ = span => VW / (span / 360 * N);
function camAt(t) {
  let cur = CAMK[0].v, k = 0;
  let state = { x: X(cur[0]), y: Y(cur[1]), s: Math.log(cur[2]) };
  for (k = 1; k < CAMK.length && CAMK[k].t <= t; k++) {
    const K = CAMK[k], nv = { x: X(K.v[0]), y: Y(K.v[1]), s: Math.log(K.v[2]) };
    const next = CAMK[k + 1], endT = Math.min(t, next ? next.t : Infinity);
    const f = ease((endT - K.t) / K.d);
    state = { x: lerp(state.x, nv.x, f), y: lerp(state.y, nv.y, f), s: lerp(state.s, nv.s, f) };
  }
  const drift = 1 - 0.0025 * Math.min(20, t - (CAMK[k - 1] ? CAMK[k - 1].t : 0)); // acercamiento lento
  return { x: state.x, y: state.y, z: spanZ(Math.exp(state.s)) / drift };
}
const sx = x => (x - cam.x) * cam.z + VW / 2, sy = y => (y - cam.y) * cam.z + VH / 2;
function setCam() { g.setTransform(cam.z, 0, 0, cam.z, VW / 2 - cam.x * cam.z, VH / 2 - cam.y * cam.z); }

function drawRelief() {
  const img = cam.z < 0.6 ? IMG5 : IMG6, k = img.width / REL.w;
  const vx0 = cam.x - VW / 2 / cam.z, vy0 = cam.y - VH / 2 / cam.z, vw = VW / cam.z, vh = VH / cam.z;
  const x0 = Math.max(REL.x, vx0), y0 = Math.max(REL.y, vy0), x1 = Math.min(REL.x + REL.w, vx0 + vw), y1 = Math.min(REL.y + REL.h, vy0 + vh);
  if (x1 <= x0 || y1 <= y0) return;
  g.drawImage(img, (x0 - REL.x) * k, (y0 - REL.y) * k, (x1 - x0) * k, (y1 - y0) * k, x0, y0, x1 - x0, y1 - y0);
}
// contorno irregular (suma de senos con semilla) para que la expansión no parezcan círculos
function wobble(seed) {
  let s = seed * 9301 + 49297; const rnd = () => (s = (s * 9301 + 49297) % 233280) / 233280;
  const H = [2, 3, 4, 5, 7, 9].map(k => [k, (0.16 / k) * (0.6 + rnd()), rnd() * 6.28]);
  return [...Array(120)].map((_, i) => { const a = i / 120 * Math.PI * 2; return 1 + H.reduce((acc, [k, am, ph]) => acc + am * Math.sin(k * a + ph), 0); });
}
const alphaIn = (t, t0, t1, fi = 1, fo = 1.2) => clamp((t - t0) / fi, 0, 1) * clamp((t1 - t) / fo, 0, 1);

// ---------- dibujo ----------
let LAND, LAKES, RIVERS, VIG, GRAIN;
function renderAt(t) {
  cam = camAt(t);
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  g.fillStyle = '#0b1016'; g.fillRect(0, 0, VW, VH);
  setCam();
  g.save(); g.clip(LAND); drawRelief(); g.restore();
  // estados vecinos (multiplicar conserva el relieve)
  g.globalCompositeOperation = 'multiply';
  for (const p of POL) {
    const a = alphaIn(t, p.t0, p.t1); if (a <= 0) continue;
    g.globalAlpha = a * (p.alpha || 0.9); g.fillStyle = p.color; eachPart(p.parts, path => g.fill(path));
  }
  g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  // imperio: unión de círculos de conquista recortada a su extensión máxima
  const blobs = new Path2D(); let any = false;
  for (const b of EMP.blobs) {
    const f = easeOut((t - b.t) / b.d); if (f <= 0) continue; any = true; const R = b.r * f, n = b.wob.length;
    for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, q = R * b.wob[i]; i ? blobs.lineTo(b.x + Math.cos(a) * q, b.y + Math.sin(a) * q) : blobs.moveTo(b.x + q, b.y); }
    blobs.closePath();
  }
  const ea = clamp((t - EMP.tShow) / 1, 0, 1);
  if (any && ea > 0) {
    g.save(); g.clip(EMP.extent); g.clip(blobs); g.clip(LAND);
    drawRelief();
    g.globalCompositeOperation = 'multiply';
    const ks = clamp((t - EMP.tSplit) / 2.5, 0, 1);
    g.globalAlpha = ea * (1 - ks); g.fillStyle = EMP.color; g.fill(EMP.extent);
    if (ks > 0) for (const k of EMP.khan) { g.globalAlpha = ks; g.fillStyle = k.color; g.fill(k.path); }
    g.globalCompositeOperation = 'source-over'; g.globalAlpha = ea * 0.9;
    g.strokeStyle = '#ffd2a8'; g.lineWidth = 2.2 / cam.z; g.stroke(EMP.extent);
    if (ks > 0) { g.globalAlpha = ks * 0.8; g.strokeStyle = '#1a0d05'; g.lineWidth = 1.6 / cam.z; for (const k of EMP.khan) g.stroke(k.path); }
    g.restore();
  }
  // fronteras y costas
  g.globalAlpha = 1;
  for (const p of POL) {
    const a = alphaIn(t, p.t0, p.t1); if (a <= 0) continue;
    g.globalAlpha = a * 0.55; g.strokeStyle = '#15110c'; g.lineWidth = 1.4 / cam.z; eachPart(p.parts, path => g.stroke(path));
  }
  g.globalAlpha = 1; g.fillStyle = '#0b1016'; g.fill(LAKES);
  g.globalAlpha = 0.45; g.strokeStyle = '#7f9fb8'; g.lineWidth = 1.3 / cam.z; g.stroke(RIVERS);
  g.globalAlpha = 0.35; g.strokeStyle = '#d9e2ea'; g.lineWidth = 1 / cam.z; g.stroke(LAND); g.stroke(LAKES);
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1;
  // rótulos de estados
  for (const p of POL) {
    if (!p.label) continue; const a = alphaIn(t, p.t0 + 0.4, p.t1); if (a <= 0) continue;
    label(p.name, X(p.label[0]), Y(p.label[1]), p.label[2] || 24, a, p.labelColor);
  }
  for (const L of EMP.labels || []) {
    const a = alphaIn(t, tOf(L.from), L.to ? tOf(L.to) : Infinity); if (a > 0) label(L.text, X(L.lon), Y(L.lat), L.size || 30, a, '#fff4e6');
  }
  if (t > EMP.tSplit) for (const k of EMP.khan) label(k.name, X(k.label[0]), Y(k.label[1]), k.label[2] || 24, clamp((t - EMP.tSplit - 1) / 1.2, 0, 1), '#fff');
  // eventos
  const THUMB = Q.get('thumb') && EP.thumb;
  for (const e of EVT) {
    if (THUMB || t < e.t || t > e.end + 1) continue;
    const a = clamp((t - e.t) / 0.5, 0, 1) * clamp((e.end + 0.8 - t) / 0.8, 0, 1), lt = t - e.t;
    g.save(); g.globalAlpha = a; DRAW[e.type](e, lt, a, t); g.restore();
  }
  // año
  let yr = null;
  for (const k of YRK) if (t >= k.t0 - 0.01) yr = Math.round(lerp(k.a, k.b, ease((t - k.t0) / Math.max(0.1, (k.t1 - k.t0) * 0.85))));
  if (!THUMB && yr !== null && t > (EP.yearFrom ? tOf(EP.yearFrom) : 0)) yearBox(yr, clamp((t - (EP.yearFrom ? tOf(EP.yearFrom) : 0)) / 1, 0, 1));
  if (SUBS) { const s = TL.subs.find(s => t >= s.t && t < s.t + s.d); if (s) subtitle(s.text); }
  g.globalAlpha = 1; g.drawImage(VIG, 0, 0);
  g.globalAlpha = 0.03; g.fillStyle = g.createPattern(GRAIN, 'repeat'); g.translate((t * 977) % 256, (t * 613) % 256); g.fillRect(-256, -256, VW + 512, VH + 512); g.setTransform(1, 0, 0, 1, 0, 0);
  if (Q.get('thumb') && EP.thumb) thumbOverlay(EP.thumb);
  // fundido de entrada y salida
  const fin = clamp(t / 1.2, 0, 1), fout = clamp((TL.total - t) / 1.5, 0, 1);
  if (fin < 1 || fout < 1) { g.globalAlpha = 1 - Math.min(fin, fout); g.fillStyle = '#000'; g.fillRect(0, 0, VW, VH); }
  g.globalAlpha = 1;
}
function thumbOverlay(T) { // miniatura: texto grande sobre el mapa
  g.save(); g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1;
  const grd = g.createLinearGradient(0, 0, 0, VH); grd.addColorStop(0, 'rgba(0,0,0,.55)'); grd.addColorStop(0.45, 'rgba(0,0,0,0)'); g.fillStyle = grd; g.fillRect(0, 0, VW, VH);
  g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round';
  T.lines.forEach((l, i) => { g.font = `900 ${l.size}px Cinzel`; g.letterSpacing = '2px'; g.lineWidth = l.size * 0.2; g.strokeStyle = '#000'; g.strokeText(l.text, VW / 2, l.y); g.fillStyle = l.color || '#fff'; g.fillText(l.text, VW / 2, l.y); });
  g.restore();
}
function label(text, x, y, size, a, col) {
  g.save(); g.globalAlpha = a; g.font = `700 ${size}px Cinzel`; g.letterSpacing = (size * 0.18) + 'px'; g.textAlign = 'center'; g.textBaseline = 'middle';
  const lines = text.split('\n');
  lines.forEach((ln, i) => {
    const yy = sy(y) + (i - (lines.length - 1) / 2) * size * 1.15;
    g.lineWidth = size * 0.22; g.strokeStyle = 'rgba(10,8,6,.75)'; g.lineJoin = 'round'; g.strokeText(ln, sx(x), yy);
    g.fillStyle = col || 'rgba(255,255,255,.92)'; g.fillText(ln, sx(x), yy);
  });
  g.restore();
}
function rr(x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
function yearBox(yr, a) {
  g.save(); g.globalAlpha = a; g.font = '900 64px Cinzel'; g.letterSpacing = '6px'; g.textAlign = 'center'; g.textBaseline = 'middle';
  const w = g.measureText(String(yr)).width + 80;
  g.save(); g.translate(VW / 2, VH - 78); g.scale(w * 1.1, 70); const grd = g.createRadialGradient(0, 0, 0, 0, 0, 1); grd.addColorStop(0, 'rgba(6,6,6,.62)'); grd.addColorStop(1, 'rgba(6,6,6,0)');
  g.fillStyle = grd; g.beginPath(); g.arc(0, 0, 1, 0, 7); g.fill(); g.restore();
  g.lineWidth = 10; g.strokeStyle = 'rgba(0,0,0,.8)'; g.strokeText(String(yr), VW / 2, VH - 78);
  g.fillStyle = '#ffcf4a'; g.fillText(String(yr), VW / 2, VH - 78);
  g.restore();
}
function subtitle(text) {
  g.save(); g.font = '600 34px Inter'; g.textAlign = 'center'; g.textBaseline = 'middle';
  const words = text.split(' '), lines = []; let cur = '';
  for (const w of words) { if (g.measureText(cur + ' ' + w).width > 1300 && cur) { lines.push(cur); cur = w; } else cur = cur ? cur + ' ' + w : w; }
  lines.push(cur);
  lines.forEach((l, i) => { const y = VH - 210 + (i - lines.length + 1) * 44; g.lineWidth = 8; g.strokeStyle = 'rgba(0,0,0,.85)'; g.strokeText(l, VW / 2, y); g.fillStyle = '#fff'; g.fillText(l, VW / 2, y); });
  g.restore();
}
function wrap(text, maxW) {
  const words = text.split(' '), lines = []; let cur = '';
  for (const w of words) { if (g.measureText(cur + ' ' + w).width > maxW && cur) { lines.push(cur); cur = w; } else cur = cur ? cur + ' ' + w : w; }
  lines.push(cur); return lines;
}
const DRAW = {
  arrow(e, lt) {
    const p = easeOut(lt / (e.d || 3)), Lmax = e.L[e.L.length - 1] * p, pts = [];
    let i = 0; for (; i < e.pts.length && e.L[i] <= Lmax; i++) pts.push([sx(e.pts[i][0]), sy(e.pts[i][1])]);
    if (i < e.pts.length && i > 0) { const f = (Lmax - e.L[i - 1]) / (e.L[i] - e.L[i - 1]); pts.push([sx(lerp(e.pts[i - 1][0], e.pts[i][0], f)), sy(lerp(e.pts[i - 1][1], e.pts[i][1], f))]); }
    if (pts.length < 2) return;
    const line = () => { g.beginPath(); pts.forEach((q, k) => k ? g.lineTo(q[0], q[1]) : g.moveTo(q[0], q[1])); };
    const [ax, ay] = pts[pts.length - 1], [bx, by] = pts[Math.max(0, pts.length - 4)], ang = Math.atan2(ay - by, ax - bx);
    g.lineJoin = g.lineCap = 'round';
    if (e.style === 'route') {
      line(); g.setLineDash([14, 10]); g.lineDashOffset = -lt * 30; g.lineWidth = 4; g.strokeStyle = 'rgba(0,0,0,.6)'; g.stroke();
      g.lineWidth = 2.5; g.strokeStyle = e.color || '#f4f1ea'; g.stroke(); g.setLineDash([]);
      g.beginPath(); g.arc(ax, ay, 5, 0, 7); g.fillStyle = e.color || '#f4f1ea'; g.fill(); return;
    }
    const W = e.w || 11;
    line(); g.lineWidth = W + 6; g.strokeStyle = 'rgba(15,8,4,.75)'; g.stroke();
    line(); g.lineWidth = W; g.strokeStyle = e.color || '#ffffff'; g.stroke();
    const head = (s, col) => { g.beginPath(); g.moveTo(ax + Math.cos(ang) * s * 1.6, ay + Math.sin(ang) * s * 1.6); g.lineTo(ax + Math.cos(ang + 2.4) * s * 1.5, ay + Math.sin(ang + 2.4) * s * 1.5); g.lineTo(ax + Math.cos(ang - 2.4) * s * 1.5, ay + Math.sin(ang - 2.4) * s * 1.5); g.closePath(); g.fillStyle = col; g.fill(); };
    head(W * 1.6 + 4, 'rgba(15,8,4,.75)'); head(W * 1.6, e.color || '#fff');
  },
  city(e, lt) {
    const x = sx(X(e.lon)), y = sy(Y(e.lat)), k = easeOut(lt / 0.5);
    if (e.fall && lt > e.fall) { g.beginPath(); g.arc(x, y, 18 + Math.sin(lt * 6) * 3, 0, 7); g.fillStyle = 'rgba(255,80,30,.35)'; g.fill(); }
    g.beginPath(); g.arc(x, y, 7 * k, 0, 7); g.fillStyle = '#fff'; g.fill(); g.lineWidth = 3; g.strokeStyle = '#111'; g.stroke();
    g.font = '600 26px Inter'; g.textBaseline = 'middle'; g.textAlign = e.left ? 'right' : 'left';
    const tx = x + (e.left ? -16 : 16);
    g.lineWidth = 6; g.strokeStyle = 'rgba(0,0,0,.8)'; g.strokeText(e.name, tx, y); g.fillStyle = '#fff'; g.fillText(e.name, tx, y);
  },
  battle(e, lt) {
    const x = sx(X(e.lon)), y = sy(Y(e.lat)), k = easeOut(lt / 0.4) * (1 + 0.25 * Math.exp(-lt * 4) * Math.sin(lt * 20));
    const pr = (lt % 1.6) / 1.6;
    g.beginPath(); g.arc(x, y, 20 + pr * 40, 0, 7); g.strokeStyle = `rgba(255,70,40,${0.7 * (1 - pr)})`; g.lineWidth = 4; g.stroke();
    g.beginPath(); g.arc(x, y, 24 * k, 0, 7); g.fillStyle = '#b3121b'; g.fill(); g.lineWidth = 3; g.strokeStyle = '#fff'; g.stroke();
    g.save(); g.translate(x, y); g.scale(k, k); g.strokeStyle = '#fff'; g.lineCap = 'round';
    for (const s of [-1, 1]) { g.save(); g.rotate(s * Math.PI / 4); g.lineWidth = 3.5; g.beginPath(); g.moveTo(0, -15); g.lineTo(0, 12); g.stroke(); g.lineWidth = 3; g.beginPath(); g.moveTo(-6, 8); g.lineTo(6, 8); g.stroke(); g.restore(); }
    g.restore();
    g.textAlign = 'center'; g.textBaseline = 'top';
    g.font = '700 28px Cinzel'; g.letterSpacing = '2px'; g.lineWidth = 7; g.strokeStyle = 'rgba(0,0,0,.85)'; g.strokeText(e.name, x, y + 34); g.fillStyle = '#fff'; g.fillText(e.name, x, y + 34);
    if (e.year) { g.font = '600 22px Inter'; g.letterSpacing = '0px'; g.strokeText(String(e.year), x, y + 68); g.fillStyle = '#ffcf4a'; g.fillText(String(e.year), x, y + 68); }
  },
  label(e, lt, a) { label(e.text, X(e.lon), Y(e.lat), e.size || 28, a, e.color); },
  card(e, lt) {
    if (e.optional && !IMGS[e.key]) return; // ilustraciones: solo si hay imagen
    const k = easeOut(lt / 0.7), w = 400, h = 520, x = (e.right ? VW - w - 70 : 70) + (1 - k) * (e.right ? 60 : -60), y = 150;
    g.shadowColor = 'rgba(0,0,0,.6)'; g.shadowBlur = 30; rr(x, y, w, h, 14); g.fillStyle = '#14110d'; g.fill(); g.shadowBlur = 0;
    const im = IMGS[e.key];
    g.save(); rr(x + 12, y + 12, w - 24, 360, 8); g.clip();
    if (im) { const s = Math.max((w - 24) / im.width, 360 / im.height); g.drawImage(im, x + 12 + (w - 24 - im.width * s) / 2, y + 12 + (360 - im.height * s) * (e.focusY ?? 0.3), im.width * s, im.height * s); }
    else {
      const grd = g.createLinearGradient(x, y, x + w, y + 380); grd.addColorStop(0, '#3a2a1a'); grd.addColorStop(1, '#120d09'); g.fillStyle = grd; g.fillRect(x, y, w, 400);
      g.font = '900 210px Cinzel'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(255,207,74,.22)'; g.fillText(e.mono || e.name[0], x + w / 2, y + 200);
    }
    g.restore();
    g.strokeStyle = 'rgba(255,207,74,.55)'; g.lineWidth = 2; rr(x + 0.5, y + 0.5, w - 1, h - 1, 14); g.stroke();
    g.textAlign = 'left'; g.textBaseline = 'alphabetic';
    g.font = '700 34px Cinzel'; g.letterSpacing = '1px'; g.fillStyle = '#fff'; g.fillText(e.name, x + 24, y + 425, w - 48);
    g.font = '400 22px Inter'; g.letterSpacing = '0px'; g.fillStyle = '#ffcf4a'; g.fillText(e.sub || '', x + 24, y + 462, w - 48);
    if (e.sub2) { g.fillStyle = 'rgba(255,255,255,.75)'; g.fillText(e.sub2, x + 24, y + 494, w - 48); }
  },
  stat(e, lt) {
    const k = easeOut(lt / 0.8), y = 150 + (1 - k) * 20;
    g.textAlign = 'center'; g.textBaseline = 'middle';
    const grd = g.createRadialGradient(VW / 2, y + 20, 10, VW / 2, y + 20, 520); grd.addColorStop(0, 'rgba(0,0,0,.6)'); grd.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = grd; g.fillRect(VW / 2 - 560, y - 120, 1120, 280);
    g.font = '900 92px Cinzel'; g.letterSpacing = '4px'; g.lineWidth = 10; g.strokeStyle = 'rgba(0,0,0,.8)'; g.strokeText(e.big, VW / 2, y); g.fillStyle = '#ffcf4a'; g.fillText(e.big, VW / 2, y);
    g.font = '600 30px Inter'; g.letterSpacing = '1px'; g.lineWidth = 6; g.strokeText(e.small || '', VW / 2, y + 78); g.fillStyle = '#fff'; g.fillText(e.small || '', VW / 2, y + 78);
  },
  title(e, lt) {
    const grd = g.createLinearGradient(0, 0, 0, VH); grd.addColorStop(0, 'rgba(0,0,0,.25)'); grd.addColorStop(0.5, 'rgba(0,0,0,.65)'); grd.addColorStop(1, 'rgba(0,0,0,.3)');
    g.fillStyle = grd; g.fillRect(0, 0, VW, VH);
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '900 86px Cinzel'; g.letterSpacing = '3px';
    const lines = wrap(e.text, 1500), k = easeOut(lt / 1.2);
    lines.forEach((l, i) => { const y = VH / 2 - 40 + (i - (lines.length - 1) / 2) * 100 + (1 - k) * 30; g.lineWidth = 12; g.strokeStyle = 'rgba(0,0,0,.8)'; g.strokeText(l, VW / 2, y); g.fillStyle = i === lines.length - 1 ? '#ffcf4a' : '#fff'; g.fillText(l, VW / 2, y); });
    if (e.sub) { g.font = '600 32px Inter'; g.letterSpacing = '6px'; g.fillStyle = 'rgba(255,255,255,.85)'; g.fillText(e.sub.toUpperCase(), VW / 2, VH / 2 - 40 + (lines.length - 1) / 2 * 100 + 110); }
  },
  quote(e, lt) {
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = 'italic 600 44px Inter';
    const lines = wrap(e.text, 1300), y0 = e.y || 190;
    const grd = g.createLinearGradient(0, y0 - 90, 0, y0 + lines.length * 56 + 60); grd.addColorStop(0, 'rgba(0,0,0,0)'); grd.addColorStop(0.5, 'rgba(0,0,0,.55)'); grd.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = grd; g.fillRect(0, y0 - 90, VW, lines.length * 56 + 150);
    lines.forEach((l, i) => { g.lineWidth = 8; g.strokeStyle = 'rgba(0,0,0,.8)'; g.strokeText(l, VW / 2, y0 + i * 56); g.fillStyle = '#fff'; g.fillText(l, VW / 2, y0 + i * 56); });
  },
  list(e, lt) { // lista de claves que aparecen una a una
    const x = 90, y0 = 200; g.textAlign = 'left'; g.textBaseline = 'middle';
    g.fillStyle = 'rgba(10,8,6,.88)'; rr(x - 30, y0 - 60, 760, e.items.length * 92 + 80, 16); g.fill();
    e.items.forEach((it, i) => {
      const k = easeOut((lt - (e.step || 2.2) * i) / 0.6); if (k <= 0) return;
      g.globalAlpha = k * g.globalAlpha; const y = y0 + i * 92;
      g.beginPath(); g.arc(x + 14, y, 14, 0, 7); g.fillStyle = '#ff6a1a'; g.fill();
      g.font = '800 22px Inter'; g.fillStyle = '#fff'; g.textAlign = 'center'; g.fillText(String(i + 1), x + 14, y + 1); g.textAlign = 'left';
      g.font = '700 32px Cinzel'; g.fillStyle = '#fff'; g.fillText(it, x + 48 + (1 - k) * 20, y);
      g.globalAlpha = 1;
    });
  }
};

async function boot() {
  GEO = await (await fetch('../data/geo.json')).json();
  REL = await (await fetch('../data/relief/relief.json')).json();
  [IMG5, IMG6] = await Promise.all([loadImg('../data/relief/relief_z5.png'), loadImg('../data/relief/relief_z6.png')]);
  try { const r = await fetch('../out/' + EP.id + '/timeline.json'); TL = r.ok ? await r.json() : fallbackTL(); } catch (e) { TL = fallbackTL(); }
  await Promise.all(['900 64px Cinzel', '700 30px Cinzel', '400 30px Cinzel', '400 22px Inter', '600 26px Inter', '800 22px Inter', 'italic 600 40px Inter'].map(f => document.fonts.load(f)));
  LAND = pathOf(GEO.land); LAKES = pathOf(GEO.lakes);
  RIVERS = new Path2D(); for (const r of GEO.rivers) { RIVERS.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) RIVERS.lineTo(r[i], r[i + 1]); }
  build();
  for (const k of Object.keys(IMGS)) for (const ext of ['jpg', 'png', 'webp']) { const im = await loadImg(`../assets/${EP.id}/${k}.${ext}`); if (im) { IMGS[k] = im; break; } }
  VIG = document.createElement('canvas'); VIG.width = VW; VIG.height = VH;
  const v = VIG.getContext('2d'), rg = v.createRadialGradient(VW / 2, VH / 2, VH * 0.35, VW / 2, VH / 2, VH * 1.05);
  rg.addColorStop(0, 'rgba(0,0,0,0)'); rg.addColorStop(1, 'rgba(0,0,0,.6)'); v.fillStyle = rg; v.fillRect(0, 0, VW, VH);
  GRAIN = document.createElement('canvas'); GRAIN.width = GRAIN.height = 256;
  const gc = GRAIN.getContext('2d'), id = gc.createImageData(256, 256);
  for (let i = 0; i < id.data.length; i += 4) { const n = Math.random() * 255; id.data[i] = id.data[i + 1] = id.data[i + 2] = n; id.data[i + 3] = 255; }
  gc.putImageData(id, 0, 0);
  window.specInfo = { duration: TL.total, title: EP.title, audio: { intensity: EP.intensity || {}, events: EVT.map(e => ({ t: +e.t.toFixed(3), type: e.type, style: e.style, fall: e.fall })) } };
  window.renderAt = renderAt;
  renderAt(0);
  window.ready = true;
}
boot().catch(e => { console.error('ERROR', e.message, e.stack); window.bootError = e.message; });
