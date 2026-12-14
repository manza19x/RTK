// Puerto Coral — mundo: render, cielo, océano, ciudad, colisiones
'use strict';
const CELL = 80, HALF_ROAD = 8, NB = 9, ORG = -360, ISLE = 440;
const roadX = k => ORG + CELL * k;
const blockC = i => ORG + CELL / 2 + CELL * i;
let R, S, CAM, SUN, HEMI, SKY, OCEAN, envScene, pmrem, envRT;
const W = { mats: {}, lampMat: null, poolMat: null, facades: [], signs: [], nodes: [], piers: [], cash: [] };

// generador aleatorio con semilla: la ciudad es siempre la misma
let _seed = 20261213;
const srand = () => { _seed |= 0; _seed = _seed + 0x6D2B79F5 | 0; let t = Math.imul(_seed ^ _seed >>> 15, 1 | _seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const sr = (a, b) => a + srand() * (b - a);
const spick = a => a[Math.floor(srand() * a.length)];

// ---------- Texturas procedurales ----------
function cvs(w, h, draw) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); return c; }
function tex(c, srgb = true) {
  const t = new THREE.CanvasTexture(c);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.anisotropy = Math.min(8, R.capabilities.getMaxAnisotropy());
  if (srgb) t.encoding = THREE.sRGBEncoding;
  return t;
}
function noise(g, w, h, amt) {
  const d = g.getImageData(0, 0, w, h), p = d.data;
  for (let i = 0; i < p.length; i += 4) { const n = (Math.random() - 0.5) * amt; p[i] += n; p[i + 1] += n; p[i + 2] += n; }
  g.putImageData(d, 0, 0);
}
const FAC = {
  glass: { tw: 16, th: 14, draw(g, e) {
    for (let y = 0; y < 4; y++) for (let x = 0; x < 4; x++) {
      const l = 18 + Math.random() * 14;
      g.fillStyle = `hsl(${195 + Math.random() * 20},35%,${l}%)`; g.fillRect(x * 64, y * 64, 64, 64);
      const gr = g.createLinearGradient(x * 64, y * 64, x * 64 + 64, y * 64 + 64);
      gr.addColorStop(0, 'rgba(255,255,255,.14)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(x * 64, y * 64, 64, 64);
      if (Math.random() < 0.4) { e.fillStyle = Math.random() < 0.7 ? `rgba(255,214,150,${0.5 + Math.random() * 0.5})` : 'rgba(210,230,255,.8)'; e.fillRect(x * 64 + 3, y * 64 + 3, 58, 58); }
    }
    g.fillStyle = '#8f9aa3'; for (let i = 0; i <= 4; i++) { g.fillRect(i * 64 - 2, 0, 4, 256); g.fillRect(0, i * 64 - 3, 256, 6); }
  } },
  office: { tw: 16, th: 14, draw(g, e) {
    g.fillStyle = '#cfc8bb'; g.fillRect(0, 0, 256, 256); noise(g, 256, 256, 18);
    for (let y = 0; y < 4; y++) {
      g.fillStyle = '#26323e'; g.fillRect(0, y * 64 + 16, 256, 34);
      for (let x = 0; x < 8; x++) {
        g.fillStyle = 'rgba(160,190,210,.25)'; g.fillRect(x * 32 + 3, y * 64 + 18, 12, 30);
        if (Math.random() < 0.35) { e.fillStyle = `rgba(255,220,160,${0.5 + Math.random() * 0.5})`; e.fillRect(x * 32 + 2, y * 64 + 17, 28, 32); }
      }
      g.fillStyle = '#9aa3a8'; for (let x = 0; x <= 8; x++) g.fillRect(x * 32 - 1, y * 64 + 16, 2, 34);
    }
  } },
  deco: { tw: 12, th: 12, draw(g, e) {
    g.fillStyle = '#f6f3ec'; g.fillRect(0, 0, 256, 256); noise(g, 256, 256, 10);
    for (let y = 0; y < 4; y++) {
      g.fillStyle = 'rgba(0,0,0,.08)'; g.fillRect(0, y * 64 + 58, 256, 6);
      for (let x = 0; x < 4; x++) {
        g.fillStyle = '#e9e4da'; g.fillRect(x * 64 + 14, y * 64 + 12, 36, 40);
        g.fillStyle = '#23323c'; g.fillRect(x * 64 + 17, y * 64 + 15, 30, 34);
        g.fillStyle = 'rgba(170,210,230,.3)'; g.fillRect(x * 64 + 17, y * 64 + 15, 12, 34);
        if (Math.random() < 0.4) { e.fillStyle = `rgba(255,210,140,${0.5 + Math.random() * 0.5})`; e.fillRect(x * 64 + 17, y * 64 + 15, 30, 34); }
      }
    }
  } },
  house: { tw: 9, th: 6.4, draw(g, e) {
    g.fillStyle = '#f7f4ee'; g.fillRect(0, 0, 256, 256); noise(g, 256, 256, 14);
    for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++) {
      const X = x * 128 + 34, Y = y * 128 + 34;
      g.fillStyle = '#ffffff'; g.fillRect(X - 5, Y - 5, 70, 66);
      g.fillStyle = '#2a3640'; g.fillRect(X, Y, 60, 56);
      g.fillStyle = '#5c4a3a'; g.fillRect(X - 14, Y, 10, 56); g.fillRect(X + 64, Y, 10, 56);
      if (Math.random() < 0.45) { e.fillStyle = 'rgba(255,200,130,.9)'; e.fillRect(X, Y, 60, 56); }
    }
  } },
  ware: { tw: 16, th: 10, draw(g, e) {
    g.fillStyle = '#d4d6d8'; g.fillRect(0, 0, 256, 256);
    for (let x = 0; x < 256; x += 8) { g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(x, 0, 3, 256); g.fillStyle = 'rgba(255,255,255,.25)'; g.fillRect(x + 4, 0, 2, 256); }
    noise(g, 256, 256, 20);
    g.fillStyle = 'rgba(60,40,20,.25)'; g.fillRect(0, 236, 256, 20);
    g.fillStyle = '#2d3238'; g.fillRect(20, 30, 216, 18);
    e.fillStyle = 'rgba(255,240,200,.6)'; e.fillRect(20, 30, 216, 18);
  } }
};
function makeFacade(type, color) {
  const key = type + color;
  if (W.mats[key]) return W.mats[key];
  if (!FAC[type].tex) {
    let em;
    const c = cvs(256, 256, (g) => { em = cvs(256, 256, (e) => { e.fillStyle = '#000'; e.fillRect(0, 0, 256, 256); FAC[type].draw(g, e); }); });
    FAC[type].tex = tex(c); FAC[type].em = tex(em);
  }
  const glass = type === 'glass';
  const m = new THREE.MeshStandardMaterial({
    map: FAC[type].tex, emissiveMap: FAC[type].em, emissive: 0xffffff, emissiveIntensity: 0,
    color, roughness: glass ? 0.12 : type === 'ware' ? 0.55 : 0.85, metalness: glass ? 0.85 : type === 'ware' ? 0.5 : 0.02
  });
  W.mats[key] = m; W.facades.push(m);
  return m;
}

// ---------- Geometría por lotes ----------
class Batch {
  constructor() { this.p = []; this.n = []; this.u = []; }
  tri(a, b, c, ua, ub, uc) {
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx; const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
    this.p.push(...a, ...b, ...c); for (let i = 0; i < 3; i++) this.n.push(nx, ny, nz);
    this.u.push(...ua, ...ub, ...uc);
  }
  quad(a, b, c, d, u0 = 0, v0 = 0, u1 = 1, v1 = 1) { this.tri(a, b, c, [u0, v0], [u1, v0], [u1, v1]); this.tri(a, c, d, [u0, v0], [u1, v1], [u0, v1]); }
  // caja con paredes en este lote y techo en otro
  box(x, y, z, w, h, d, tw, th, roof, uo = 0) {
    const x0 = x - w / 2, x1 = x + w / 2, z0 = z - d / 2, z1 = z + d / 2, y1 = y + h, vh = h / th, v0 = y / th;
    this.quad([x0, y, z1], [x1, y, z1], [x1, y1, z1], [x0, y1, z1], uo, v0, uo + w / tw, v0 + vh);
    this.quad([x1, y, z0], [x0, y, z0], [x0, y1, z0], [x1, y1, z0], uo, v0, uo + w / tw, v0 + vh);
    this.quad([x1, y, z1], [x1, y, z0], [x1, y1, z0], [x1, y1, z1], uo, v0, uo + d / tw, v0 + vh);
    this.quad([x0, y, z0], [x0, y, z1], [x0, y1, z1], [x0, y1, z0], uo, v0, uo + d / tw, v0 + vh);
    if (roof) roof.quad([x0, y1, z1], [x1, y1, z1], [x1, y1, z0], [x0, y1, z0], x0 / 8, -z1 / 8, x1 / 8, -z0 / 8);
  }
  flat(x0, z0, x1, z1, y, s = 8) { this.quad([x0, y, z1], [x1, y, z1], [x1, y, z0], [x0, y, z0], x0 / s, -z1 / s, x1 / s, -z0 / s); }
  geo() {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(this.n, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(this.u, 2));
    g.computeBoundingSphere(); return g;
  }
  mesh(mat, cast = true, recv = true) {
    if (!this.p.length) return null;
    const m = new THREE.Mesh(this.geo(), mat); m.castShadow = cast; m.receiveShadow = recv; S.add(m); return m;
  }
}
const batches = new Map();
const B = key => { if (!batches.has(key)) batches.set(key, { b: new Batch(), mat: null }); return batches.get(key); };

// ---------- Colisiones ----------
const COL = { cs: 24, map: new Map(), list: [] };
const ckey = (i, j) => i * 10007 + j;
function addCol(c) {
  c.x0 = c.x0 ?? c.x - c.r; c.x1 = c.x1 ?? c.x + c.r; c.z0 = c.z0 ?? c.z - c.r; c.z1 = c.z1 ?? c.z + c.r; c.h = c.h ?? 100;
  COL.list.push(c);
  const m = 4;
  for (let i = Math.floor((c.x0 - m) / COL.cs); i <= Math.floor((c.x1 + m) / COL.cs); i++)
    for (let j = Math.floor((c.z0 - m) / COL.cs); j <= Math.floor((c.z1 + m) / COL.cs); j++) {
      const k = ckey(i, j); if (!COL.map.has(k)) COL.map.set(k, []); COL.map.get(k).push(c);
    }
  return c;
}
const NOCOL = [];
const colsAt = (x, z) => COL.map.get(ckey(Math.floor(x / COL.cs), Math.floor(z / COL.cs))) || NOCOL;
// empuja un círculo fuera de los obstáculos; devuelve normal del choque o null
function pushOut(p, r, y = 0) {
  let hit = null;
  for (const c of colsAt(p.x, p.z)) {
    if (y > c.h || c.off) continue;
    if (c.r !== undefined && c.round) {
      const dx = p.x - c.x, dz = p.z - c.z, d = Math.hypot(dx, dz), rr = r + c.r;
      if (d < rr && d > 1e-4) { p.x += dx / d * (rr - d); p.z += dz / d * (rr - d); hit = { x: dx / d, z: dz / d }; }
      continue;
    }
    const qx = clamp(p.x, c.x0, c.x1), qz = clamp(p.z, c.z0, c.z1), dx = p.x - qx, dz = p.z - qz, dd = dx * dx + dz * dz;
    if (dd >= r * r) continue;
    if (dd > 1e-8) { const d = Math.sqrt(dd); p.x += dx / d * (r - d); p.z += dz / d * (r - d); hit = { x: dx / d, z: dz / d }; }
    else {
      const l = p.x - c.x0, rt = c.x1 - p.x, t = p.z - c.z0, b = c.z1 - p.z, mn = Math.min(l, rt, t, b);
      if (mn === l) { p.x = c.x0 - r; hit = { x: -1, z: 0 }; } else if (mn === rt) { p.x = c.x1 + r; hit = { x: 1, z: 0 }; }
      else if (mn === t) { p.z = c.z0 - r; hit = { x: 0, z: -1 }; } else { p.z = c.z1 + r; hit = { x: 0, z: 1 }; }
    }
  }
  return hit;
}
// no salir al agua: deshace el paso que saca de la isla o del muelle
function bound(p, ox, oz) {
  if (walkable(p.x, p.z)) return null;
  if (walkable(p.x, oz)) { const n = { x: 0, z: -Math.sign(p.z - oz) }; p.z = oz; return n; }
  if (walkable(ox, p.z)) { const n = { x: -Math.sign(p.x - ox), z: 0 }; p.x = ox; return n; }
  const n = { x: -Math.sign(p.x - ox), z: -Math.sign(p.z - oz) }; p.x = ox; p.z = oz; return n;
}
// distancia del rayo a la primera pared (para balas y línea de visión)
function rayWall(ox, oy, oz, dx, dy, dz, max) {
  let best = max; const seen = new Set();
  for (let t = 0; t <= Math.min(max, best) + COL.cs; t += COL.cs * 0.5) {
    for (const c of colsAt(ox + dx * t, oz + dz * t)) {
      if (seen.has(c) || c.off) continue; seen.add(c);
      let t0 = 0, t1 = best;
      const ax = [[ox, dx, c.x0, c.x1], [oy, dy, 0, c.h], [oz, dz, c.z0, c.z1]];
      let ok = true;
      for (const [o, d, a, b] of ax) {
        if (Math.abs(d) < 1e-9) { if (o < a || o > b) { ok = false; break; } continue; }
        let ta = (a - o) / d, tb = (b - o) / d; if (ta > tb) [ta, tb] = [tb, ta];
        t0 = Math.max(t0, ta); t1 = Math.min(t1, tb); if (t0 > t1) { ok = false; break; }
      }
      if (ok && t0 < best) best = t0;
    }
  }
  return best;
}
const onPier = (x, z) => W.piers.some(p => x > p[0] && x < p[2] && z > p[1] && z < p[3]);
const walkable = (x, z) => (Math.abs(x) < ISLE - 2 && Math.abs(z) < ISLE - 2) || onPier(x, z);
function groundY(x, z) {
  if (onPier(x, z)) return 0.6;
  const fx = x - ORG, fz = z - ORG;
  if (fx < 0 || fz < 0 || fx > CELL * NB || fz > CELL * NB) return 0;
  const lx = fx % CELL, lz = fz % CELL;
  return (lx > HALF_ROAD && lx < CELL - HALF_ROAD && lz > HALF_ROAD && lz < CELL - HALF_ROAD) ? 0.15 : 0;
}

// ---------- Render, cielo y océano ----------
function initRenderer() {
  R = new THREE.WebGLRenderer({ canvas: $('gl'), antialias: true, powerPreference: 'high-performance' });
  G.quality = (G.touch || innerWidth < 800) ? 0 : 1;
  R.setPixelRatio(Math.min(devicePixelRatio, G.quality ? 1.5 : 1.25));
  R.setSize(innerWidth, innerHeight, false);
  R.outputEncoding = THREE.sRGBEncoding;
  R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = 0.95;
  R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap;
  S = new THREE.Scene();
  S.fog = new THREE.FogExp2(0xbfd8ee, 0.0026);
  CAM = new THREE.PerspectiveCamera(62, innerWidth / innerHeight, 0.3, 2600);
  HEMI = new THREE.HemisphereLight(0xb8d4f0, 0x7a6a55, 0.7); S.add(HEMI);
  SUN = new THREE.DirectionalLight(0xffffff, 2.4);
  SUN.castShadow = true;
  const sz = G.quality ? 2048 : 1024; SUN.shadow.mapSize.set(sz, sz);
  const sc = SUN.shadow.camera; sc.left = sc.bottom = -70; sc.right = sc.top = 70; sc.near = 1; sc.far = 400;
  SUN.shadow.bias = -0.0004; SUN.shadow.normalBias = 0.04;
  S.add(SUN); S.add(SUN.target);
  pmrem = new THREE.PMREMGenerator(R);
  addEventListener('resize', () => { R.setSize(innerWidth, innerHeight, false); CAM.aspect = innerWidth / innerHeight; CAM.updateProjectionMatrix(); });
}
const skyU = { top: { value: new THREE.Color() }, hor: { value: new THREE.Color() }, sunC: { value: new THREE.Color() }, sunD: { value: new THREE.Vector3(0, 1, 0) }, night: { value: 0 } };
function initSky() {
  const mk = enc => new THREE.ShaderMaterial({
    uniforms: skyU, side: THREE.BackSide, depthWrite: false, fog: false,
    vertexShader: `varying vec3 vW; void main(){ vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz-cameraPosition; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `uniform vec3 top,hor,sunC,sunD; uniform float night; varying vec3 vW;
    void main(){ vec3 d=normalize(vW); float h=max(d.y,0.);
      vec3 c=mix(hor,top,pow(h,0.45));
      float s=max(dot(d,sunD),0.);
      c+=sunC*(pow(s,900.)*30.+pow(s,24.)*0.35+pow(s,4.)*0.08);
      if(d.y<0.) c=mix(hor,hor*0.7,min(-d.y*3.,1.));
      vec3 p=floor(d*420.); float r=fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453);
      c+=vec3(step(0.9975,r)*night*(r-0.9975)*900.)*smoothstep(0.,0.15,d.y);
      gl_FragColor=vec4(c,1.);
      ${enc ? '#include <encodings_fragment>' : ''}
    }`
  });
  SKY = new THREE.Mesh(new THREE.SphereGeometry(1800, 32, 16), mk(false)); SKY.frustumCulled = false; SKY.renderOrder = -1; S.add(SKY);
  // el entorno (reflejos) necesita la codificación de su destino
  envScene = new THREE.Scene(); envScene.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 16), mk(true)));
}
function initOcean() {
  const u = THREE.UniformsUtils.merge([THREE.UniformsLib.fog, { time: { value: 0 }, deep: { value: new THREE.Color(0x0a4a63) }, shallow: { value: new THREE.Color(0x19b5b0) } }]);
  Object.assign(u, { top: skyU.top, hor: skyU.hor, sunC: skyU.sunC, sunD: skyU.sunD, night: skyU.night });
  const mat = new THREE.ShaderMaterial({
    uniforms: u, fog: true,
    vertexShader: `uniform float time; varying vec3 vW; varying vec3 vN;
    #include <fog_pars_vertex>
    void main(){ vec3 p=(modelMatrix*vec4(position,1.)).xyz;
      float a=0.18,b=0.12,c=0.07;
      float w1=sin(p.x*0.06+time*1.1+p.z*0.02), w2=sin(p.z*0.09-time*1.4+p.x*0.03), w3=sin((p.x+p.z)*0.21+time*2.2);
      p.y+=a*w1+b*w2+c*w3;
      float dx=a*0.06*cos(p.x*0.06+time*1.1+p.z*0.02)+b*0.03*cos(p.z*0.09-time*1.4+p.x*0.03)+c*0.21*cos((p.x+p.z)*0.21+time*2.2);
      float dz=a*0.02*cos(p.x*0.06+time*1.1+p.z*0.02)+b*0.09*cos(p.z*0.09-time*1.4+p.x*0.03)+c*0.21*cos((p.x+p.z)*0.21+time*2.2);
      vN=normalize(vec3(-dx,1.,-dz)); vW=p;
      vec4 mvPosition=viewMatrix*vec4(p,1.); gl_Position=projectionMatrix*mvPosition;
      #include <fog_vertex>
    }`,
    fragmentShader: `uniform vec3 top,hor,sunC,sunD,deep,shallow; uniform float night,time; varying vec3 vW; varying vec3 vN;
    #include <fog_pars_fragment>
    void main(){ vec3 v=normalize(cameraPosition-vW);
      vec3 n=normalize(vN+vec3(sin(vW.x*1.3+time*3.)*0.04,0.,cos(vW.z*1.1-time*2.6)*0.04));
      float f=pow(1.-max(dot(n,v),0.),4.);
      vec3 r=reflect(-v,n); vec3 sky=mix(hor,top,pow(max(r.y,0.),0.5));
      vec2 q=abs(vW.xz)-vec2(${ISLE}.); float sd=length(max(q,0.));
      float sh=smoothstep(60.,0.,sd);
      vec3 col=mix(deep,shallow,sh*0.8)*(0.35+0.65*(1.-night*0.85));
      col=mix(col,sky,0.12+0.8*f);
      col+=sunC*pow(max(dot(r,sunD),0.),300.)*6.;
      float foam=smoothstep(6.,0.,sd)*(0.6+0.4*sin(sd*1.5-time*2.));
      col=mix(col,vec3(0.95)*(1.-night*0.7),foam*0.7);
      gl_FragColor=vec4(col,1.);
      #include <fog_fragment>
    }`
  });
  const g = new THREE.PlaneGeometry(5000, 5000, 220, 220); g.rotateX(-Math.PI / 2);
  OCEAN = new THREE.Mesh(g, mat); OCEAN.position.y = -0.55; S.add(OCEAN);
}

// ---------- Ciclo de día ----------
const SKYK = [
  [0, '#03050d', '#0a1226', '#8094c8', 0.32, '#22304d', '#0b0b10', 0.35, 0.0034],
  [5, '#03050d', '#0a1226', '#8094c8', 0.32, '#22304d', '#0b0b10', 0.35, 0.0034],
  [6.3, '#2a3d6e', '#ff9a6b', '#ffb070', 1.0, '#8090b0', '#40302a', 0.5, 0.003],
  [8, '#2f6fc4', '#c3dbef', '#fff1dc', 2.1, '#b8d4f0', '#7a6a55', 0.6, 0.0024],
  [16.5, '#2f6fc4', '#c3dbef', '#fff1dc', 2.1, '#b8d4f0', '#7a6a55', 0.6, 0.0024],
  [18.4, '#3b4c88', '#ff8a55', '#ff9050', 1.5, '#9a8fb5', '#503830', 0.55, 0.0027],
  [19.6, '#121836', '#6a3a5a', '#c06a50', 0.45, '#3a3f60', '#151015', 0.4, 0.003],
  [21, '#03050d', '#0a1226', '#8094c8', 0.32, '#22304d', '#0b0b10', 0.35, 0.0034],
  [24, '#03050d', '#0a1226', '#8094c8', 0.32, '#22304d', '#0b0b10', 0.35, 0.0034]
].map(k => [k[0], ...[1, 2, 3].map(i => new THREE.Color(k[i])), k[4], new THREE.Color(k[5]), new THREE.Color(k[6]), k[7], k[8]]);
let envHour = -9;
function updateDay(px, pz) {
  const h = G.hour; let i = 0; while (SKYK[i + 1][0] < h) i++;
  const a = SKYK[i], b = SKYK[i + 1], t = (h - a[0]) / (b[0] - a[0]);
  skyU.top.value.copy(a[1]).lerp(b[1], t); skyU.hor.value.copy(a[2]).lerp(b[2], t); skyU.sunC.value.copy(a[3]).lerp(b[3], t);
  const ang = (h - 6) / 12 * Math.PI, el = Math.sin(ang);
  const night = clamp((0.08 - el) / 0.25, 0, 1); skyU.night.value = night;
  const dir = el > -0.05 ? new THREE.Vector3(Math.cos(ang), Math.max(el, 0.04), 0.35) : new THREE.Vector3(-Math.cos(ang) * 0.6, Math.max(-el, 0.25), -0.4);
  dir.normalize(); skyU.sunD.value.copy(el > -0.05 ? dir : new THREE.Vector3(Math.cos(ang), el, 0.35).normalize());
  SUN.position.set(px + dir.x * 200, dir.y * 200, pz + dir.z * 200); SUN.target.position.set(px, 0, pz);
  SUN.color.copy(a[3]).lerp(b[3], t); SUN.intensity = lerp(a[4], b[4], t);
  HEMI.color.copy(a[5]).lerp(b[5], t).convertSRGBToLinear(); HEMI.groundColor.copy(a[6]).lerp(b[6], t).convertSRGBToLinear(); HEMI.intensity = lerp(a[7], b[7], t);
  S.fog.color.copy(skyU.hor.value); S.fog.density = lerp(a[8], b[8], t);
  for (const m of W.facades) m.emissiveIntensity = night * 1.3;
  for (const m of W.signs) m.emissiveIntensity = 0.5 + night * 2.2;
  W.lampMat.emissiveIntensity = night * 3;
  W.poolMat.opacity = night * 0.55;
  R.toneMappingExposure = lerp(0.88, 1.25, night);
  G.night = night;
  if (Math.abs(h - envHour) > 0.6 && Math.abs(h - envHour) < 23.4) {
    envHour = h; const old = envRT; envRT = pmrem.fromScene(envScene, 0.04); S.environment = envRT.texture; if (old) old.dispose();
  }
}

// ---------- Ciudad ----------
const DECO = ['#ffc2d1', '#a8e6cf', '#ffe0a3', '#b5d8ff', '#f7f7f2', '#ffb3a7'];
const HOUSE = ['#f5e6c8', '#ffd6c2', '#d6ecff', '#fff4c2', '#e8d9ff', '#ffffff', '#c9f0e4'];
const WARE = ['#8c96a0', '#a8705a', '#5e7c8a', '#b9b2a5'];
const PARKS = ['2,4', '6,6', '4,7'];
function district(i, j) {
  if (PARKS.includes(i + ',' + j)) return 'park';
  if (i === 8 || j === 8) return 'beach';
  if (j <= 1 && i >= 5) return 'ind';
  if (i >= 3 && i <= 5 && j >= 3 && j <= 5) return 'down';
  return 'res';
}
const LOC = {
  start: [-236, 349], garage: [-240, 126], docks: [478, -276], club: [356, 0], vale: [-240, -116],
  ware: [160, -206], mansion: [160, 372], brief: [160, 400], marina: [308, 492], hospital: [-160, -189.5]
};
const palms = [], trees = [], lamps = [], umbrellas = [];
function addTower(b, roof, x, z, w, d, h, type, color) {
  const mat = makeFacade(type, color), bb = B(type + color); bb.mat = mat;
  const uo = Math.floor(sr(0, 4));
  if (type === 'glass' && h > 50 && srand() < 0.6) {
    const h1 = h * sr(0.55, 0.75);
    bb.b.box(x, 0, z, w, h1, d, FAC[type].tw, FAC[type].th, roof, uo);
    const w2 = w * sr(0.6, 0.8), d2_ = d * sr(0.6, 0.8);
    bb.b.box(x, h1, z, w2, h - h1, d2_, FAC[type].tw, FAC[type].th, roof, uo);
    B('misc').b.box(x, h, z, 0.6, sr(6, 14), 0.6, 4, 4, null);
  } else bb.b.box(x, 0, z, w, h, d, FAC[type].tw, FAC[type].th, roof, uo);
  // detalles de azotea
  if (type !== 'house') for (let k = 0; k < 3; k++) if (srand() < 0.7) {
    const s = sr(1.5, 3.5); B('misc').b.box(x + sr(-w / 3, w / 3), h, z + sr(-d / 3, d / 3), s, sr(1, 2.5), s * sr(0.6, 1.2), 4, 4, B('misc').b);
  }
  addCol({ x0: x - w / 2, x1: x + w / 2, z0: z - d / 2, z1: z + d / 2, h });
}
function hipRoof(rb, x0, z0, x1, z1, y, rh) {
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, w = x1 - x0, d = z1 - z0, t = y + rh, s = 4;
  if (w >= d) {
    const xa = x0 + d / 2, xb = x1 - d / 2;
    rb.quad([x0, y, z1], [x1, y, z1], [xb, t, cz], [xa, t, cz], 0, 0, w / s, d / 2 / s);
    rb.quad([x1, y, z0], [x0, y, z0], [xa, t, cz], [xb, t, cz], 0, 0, w / s, d / 2 / s);
    rb.tri([x1, y, z1], [x1, y, z0], [xb, t, cz], [0, 0], [d / s, 0], [d / 2 / s, d / 2 / s]);
    rb.tri([x0, y, z0], [x0, y, z1], [xa, t, cz], [0, 0], [d / s, 0], [d / 2 / s, d / 2 / s]);
  } else {
    const za = z0 + w / 2, zb = z1 - w / 2;
    rb.quad([x1, y, z1], [x1, y, z0], [cx, t, za], [cx, t, zb], 0, 0, d / s, w / 2 / s);
    rb.quad([x0, y, z0], [x0, y, z1], [cx, t, zb], [cx, t, za], 0, 0, d / s, w / 2 / s);
    rb.tri([x0, y, z1], [x1, y, z1], [cx, t, zb], [0, 0], [w / s, 0], [w / 2 / s, w / 2 / s]);
    rb.tri([x1, y, z0], [x0, y, z0], [cx, t, za], [0, 0], [w / s, 0], [w / 2 / s, w / 2 / s]);
  }
}
function sign(text, x, y, z, ry, w, h, fg, bg, glow) {
  const c = cvs(512, 128, g => {
    g.fillStyle = bg; g.fillRect(0, 0, 512, 128);
    g.font = '86px Anton, Impact, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
    if (glow) { g.shadowColor = fg; g.shadowBlur = 24; }
    g.fillStyle = fg; g.fillText(text, 256, 68, 480);
  });
  const t = tex(c); t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping;
  const m = new THREE.MeshStandardMaterial({ map: t, emissiveMap: t, emissive: 0xffffff, emissiveIntensity: 1, roughness: 0.6, transparent: bg === 'rgba(0,0,0,0)' });
  W.signs.push(m);
  const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), m); p.position.set(x, y, z); p.rotation.y = ry; S.add(p);
}
function buildBlock(i, j) {
  const cx = blockC(i), cz = blockC(j), dist = district(i, j), half = CELL / 2 - HALF_ROAD, inner = half - 5;
  const side = B('side'), roof = B('roof').b, lawn = B('grass');
  // acera: bloque elevado
  side.b.box(cx, 0, cz, half * 2, 0.15, half * 2, 4, 4, side.b);
  // farolas en los cuatro lados
  for (const [lx, lz, a] of [[cx, cz - half + 1, Math.PI], [cx, cz + half - 1, 0], [cx - half + 1, cz, -Math.PI / 2], [cx + half - 1, cz, Math.PI / 2]]) lamps.push([lx, lz, a]);
  const key = i + ',' + j;
  if (dist === 'park') {
    lawn.b.flat(cx - inner, cz - inner, cx + inner, cz + inner, 0.17, 6);
    for (let k = 0; k < 26; k++) { const x = cx + sr(-inner + 3, inner - 3), z = cz + sr(-inner + 3, inner - 3); (srand() < 0.5 ? palms : trees).push([x, z]); }
    return;
  }
  if (key === '1,6') { // Taller Chino
    addTower(B, roof, cx, cz - 12, 30, 22, 7, 'ware', '#b9b2a5');
    sign('TALLER CHINO', cx, 5.6, cz - 23.05, Math.PI, 14, 3.5, '#ffd23f', '#1b1b1b', false);
    B('dark').b.box(cx, 0.15, cz - 23.02, 9, 4.6, 0.05, 4, 4, null);
    addTower(B, roof, cx - 14, cz + 16, 18, 16, 9, 'house', '#ffd6c2'); addTower(B, roof, cx + 14, cz + 16, 18, 16, 9, 'house', '#d6ecff');
    return;
  }
  if (key === '2,2') { // hospital
    addTower(B, roof, cx, cz + 4, 44, 34, 26, 'office', '#ffffff');
    sign('HOSPITAL SAN ROQUE', cx, 22, cz - 13.05, Math.PI, 22, 4, '#ffffff', '#c8102e', false);
    sign('+', cx - 18, 14, cz - 13.1, Math.PI, 5, 5, '#ffffff', '#c8102e', false);
    return;
  }
  if (key === '6,1') { // almacén de los Tiburones
    addTower(B, roof, cx, cz - 18, 46, 24, 12, 'ware', '#5e7c8a');
    sign('TIBURÓN IMPORT', cx, 9.5, cz - 5.95, 0, 18, 3.5, '#ffffff', '#20303a', false);
    const ct = B('cont'); ct.mat = ct.mat || new THREE.MeshStandardMaterial({ color: 0xffffff, map: FAC.ware.tex, roughness: 0.6, metalness: 0.4 });
    for (const [x, z, w, d] of [[-14, 8, 12, 2.5], [10, 4, 2.5, 6], [-2, 14, 6, 2.5], [16, 16, 12, 2.5], [-18, 20, 2.5, 6]]) {
      ct.b.box(cx + x, 0.15, cz + z, w, 2.6, d, 6, 2.6, ct.b); addCol({ x0: cx + x - w / 2, x1: cx + x + w / 2, z0: cz + z - d / 2, z1: cz + z + d / 2, h: 2.75 });
    }
    return;
  }
  if (key === '8,4') { // Club Marea
    addTower(B, roof, cx + 8, cz, 30, 40, 14, 'deco', '#ffb3a7');
    sign('CLUB MAREA', cx + 23.1, 11, cz, Math.PI / 2, 20, 5, '#ff4fd8', '#1a0a24', true);
    addTower(B, roof, cx - 16, cz - 14, 16, 22, 22, 'deco', '#b5d8ff'); addTower(B, roof, cx - 16, cz + 14, 16, 22, 18, 'deco', '#a8e6cf');
    return;
  }
  if (dist === 'down') {
    const n = srand() < 0.5 ? 2 : 1;
    if (n === 1) addTower(B, roof, cx, cz, sr(30, 44), sr(30, 44), sr(70, 150), spick(['glass', 'glass', 'office']), spick(['#ffffff', '#d8e6f0', '#e6eef5']));
    else for (const s of [-1, 1]) addTower(B, roof, cx + s * 13.5, cz + sr(-4, 4), sr(20, 24), sr(30, 44), sr(45, 120), spick(['glass', 'office', 'glass']), spick(['#ffffff', '#d8e6f0', '#fff3e0']));
    for (let k = 0; k < 4; k++) palms.push([cx + spick([-1, 1]) * (half - 3), cz + sr(-half + 4, half - 4)]);
    return;
  }
  if (dist === 'ind') {
    addTower(B, roof, cx + sr(-3, 3), cz - 10, sr(36, 50), sr(20, 26), sr(8, 14), 'ware', spick(WARE));
    addTower(B, roof, cx + sr(-6, 6), cz + 16, sr(26, 44), sr(12, 16), sr(6, 10), 'ware', spick(WARE));
    return;
  }
  if (dist === 'beach') {
    const lots = [[-13.5, -13.5], [13.5, -13.5], [-13.5, 13.5], [13.5, 13.5]], dims = [];
    for (const [x, z] of lots) { const w = sr(18, 24), d = sr(18, 24), h = sr(10, 34); dims.push([w, d, h]); addTower(B, roof, cx + x, cz + z, w, d, h, 'deco', spick(DECO)); }
    for (let k = 0; k < 6; k++) palms.push([cx + spick([-1, 1]) * (half - 2.5), cz + sr(-half + 3, half - 3)]);
    if (srand() < 0.7) { const nm = spick(['HOTEL BRISA', 'CORAL INN', 'LAS PALMAS', 'SOL Y MAR', 'HOTEL FLAMINGO', 'OCEAN BLUE']);
      const east = i === 8, dd = east ? dims[1] : dims[3], sh = Math.min(dd[2] - 2, sr(7, 12));
      sign(nm, east ? cx + 13.6 + dd[0] / 2 : cx + 13.5, sh, east ? cz - 13.5 : cz + 13.6 + dd[1] / 2, east ? Math.PI / 2 : 0, 10, 2.5, spick(['#3ff3ff', '#ff6fb5', '#fff3a0']), 'rgba(0,0,0,0)', true); }
    return;
  }
  // residencial: casas en parcelas con jardín
  lawn.b.flat(cx - inner, cz - inner, cx + inner, cz + inner, 0.17, 6);
  const n = 3, lot = inner * 2 / n;
  for (let a = 0; a < n; a++) for (let b = 0; b < n; b++) {
    if (a === 1 && b === 1) { palms.push([cx, cz]); continue; }
    const x = cx - inner + lot * (a + 0.5), z = cz - inner + lot * (b + 0.5), w = sr(9, 13), d = sr(8, 12), h = srand() < 0.3 ? 6.4 : 3.4;
    const col = spick(HOUSE); addTower(B, roof, x, z, w, d, h, 'house', col);
    hipRoof(B('tile').b, x - w / 2 - 0.5, z - d / 2 - 0.5, x + w / 2 + 0.5, z + d / 2 + 0.5, h, 2.2);
    if (srand() < 0.6) palms.push([x + sr(-4, 4), z + (b === 0 ? -d / 2 - 2 : d / 2 + 2)]);
  }
}
function buildRoads() {
  const seg = B('road'), xs = B('cross');
  for (let k = 0; k <= NB; k++) for (let l = 0; l <= NB; l++) {
    const x = roadX(k), z = roadX(l);
    xs.b.quad([x - 8, 0.05, z + 8], [x + 8, 0.05, z + 8], [x + 8, 0.05, z - 8], [x - 8, 0.05, z - 8], 0, 0, 1, 1);
    W.nodes.push({ k, l, x, z });
    if (k < NB) seg.b.quad([x + 8, 0.05, z + 8], [x + 72, 0.05, z + 8], [x + 72, 0.05, z - 8], [x + 8, 0.05, z - 8], 0, 0, 1, 1);
    if (l < NB) seg.b.quad([x - 8, 0.05, z + 8], [x - 8, 0.05, z + 72], [x + 8, 0.05, z + 72], [x + 8, 0.05, z + 8], 0, 0, 1, 1);
  }
}
function groundTex(base, amt, extra) { return tex(cvs(256, 256, (g, w, h) => { g.fillStyle = base; g.fillRect(0, 0, w, h); noise(g, w, h, amt); extra && extra(g); })); }
function buildMaterials() {
  const road = cvs(512, 128, g => {
    g.fillStyle = '#3a3c40'; g.fillRect(0, 0, 512, 128); noise(g, 512, 128, 22);
    g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, 22, 512, 14); g.fillRect(0, 92, 512, 14);
    g.fillStyle = '#e8b622'; g.fillRect(0, 61, 512, 2.5); g.fillRect(0, 65, 512, 2.5);
    g.fillStyle = '#e8e8e8'; for (let x = 0; x < 512; x += 48) { g.fillRect(x, 31, 24, 2); g.fillRect(x, 95, 24, 2); }
    g.fillRect(0, 3, 512, 2); g.fillRect(0, 123, 512, 2);
  });
  const cross = cvs(128, 128, g => {
    g.fillStyle = '#3a3c40'; g.fillRect(0, 0, 128, 128); noise(g, 128, 128, 22); g.fillStyle = '#e8e8e8';
    for (let i = 10; i < 118; i += 9) { g.fillRect(i, 2, 5, 14); g.fillRect(i, 112, 5, 14); g.fillRect(2, i, 14, 5); g.fillRect(112, i, 14, 5); }
  });
  const rt = tex(road), ct = tex(cross);
  B('road').mat = new THREE.MeshStandardMaterial({ map: rt, roughness: 0.92 });
  B('cross').mat = new THREE.MeshStandardMaterial({ map: ct, roughness: 0.92 });
  B('side').mat = new THREE.MeshStandardMaterial({ map: groundTex('#a29d94', 16, g => { g.fillStyle = 'rgba(0,0,0,.18)'; for (let i = 0; i < 256; i += 64) { g.fillRect(i, 0, 2, 256); g.fillRect(0, i, 256, 2); } }), roughness: 0.9 });
  B('grass').mat = new THREE.MeshStandardMaterial({ map: groundTex('#4f7d3a', 40), roughness: 1 });
  B('roof').mat = new THREE.MeshStandardMaterial({ map: groundTex('#8a8781', 30), roughness: 0.95 });
  B('misc').mat = new THREE.MeshStandardMaterial({ color: 0xa9aeb2, roughness: 0.7, metalness: 0.3 });
  B('tile').mat = new THREE.MeshStandardMaterial({ map: groundTex('#b5532f', 30, g => { g.fillStyle = 'rgba(0,0,0,.2)'; for (let i = 0; i < 256; i += 32) g.fillRect(0, i, 256, 4); }), roughness: 0.8 });
  B('dark').mat = new THREE.MeshStandardMaterial({ color: 0x15171a, roughness: 0.6 });
  makeFacade('ware', '#ffffff');
  W.sand = new THREE.MeshStandardMaterial({ map: groundTex('#e3cfa1', 30), roughness: 1 });
  W.wood = new THREE.MeshStandardMaterial({ map: groundTex('#7a5a3c', 30, g => { g.fillStyle = 'rgba(0,0,0,.3)'; for (let i = 0; i < 256; i += 21) g.fillRect(0, i, 256, 2); }), roughness: 0.9 });
  W.lampMat = new THREE.MeshStandardMaterial({ color: 0xfff1d0, emissive: 0xffc77a, emissiveIntensity: 0 });
  const pool = cvs(128, 128, g => { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); gr.addColorStop(0, 'rgba(255,200,120,1)'); gr.addColorStop(1, 'rgba(255,200,120,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); });
  W.poolMat = new THREE.MeshBasicMaterial({ map: tex(pool), transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending });
}
function buildGround() {
  const s = new Batch();
  s.flat(-ISLE, -ISLE, ISLE, ISLE, -0.04, 6);
  // pendiente de playa bajo el agua
  const e = ISLE, o = ISLE + 30;
  s.quad([e, -0.04, e], [o, -3, o], [o, -3, -o], [e, -0.04, -e]); s.quad([-e, -0.04, -e], [-o, -3, -o], [-o, -3, o], [-e, -0.04, e]);
  s.quad([-e, -0.04, e], [-o, -3, o], [o, -3, o], [e, -0.04, e]); s.quad([e, -0.04, -e], [o, -3, -o], [-o, -3, -o], [-e, -0.04, -e]);
  s.mesh(W.sand, false, true);
  const g = new Batch(); g.flat(-ISLE + 14, -ISLE + 14, 368, 368, 0, 6); g.mesh(B('grass').mat, false, true);
  // muelles
  W.piers = [[440, -292, 520, -262], [300, 440, 316, 505], [270, 488, 346, 500]];
  const pb = new Batch();
  for (const [x0, z0, x1, z1] of W.piers) {
    pb.box((x0 + x1) / 2, -1.5, (z0 + z1) / 2, x1 - x0, 2.1, z1 - z0, 4, 4, pb);
    for (let x = x0 + 2; x < x1; x += 8) for (const z of [z0 + 1, z1 - 1]) pb.box(x, -3, z, 0.6, 4.4, 0.6, 2, 2, null);
  }
  pb.mesh(W.wood);
  // grúas y contenedores del puerto
  const ct = B('cont'); ct.mat = ct.mat || new THREE.MeshStandardMaterial({ color: 0xffffff, map: FAC.ware.tex, roughness: 0.6, metalness: 0.4 });
  for (let k = 0; k < 14; k++) { const x = 380 + (k % 4) * 14, z = -330 + Math.floor(k / 4) * 9; ct.b.box(x, 0, z, 12, 2.6 * randi(1, 3), 2.5, 6, 2.6, ct.b); addCol({ x0: x - 6, x1: x + 6, z0: z - 1.25, z1: z + 1.25, h: 8 }); }
}
function buildMansion() {
  const cx = 160, cz = 405, wl = B('house#ffffff'); wl.mat = makeFacade('house', '#ffffff');
  const wall = (x0, z0, x1, z1) => { wl.b.box((x0 + x1) / 2, 0, (z0 + z1) / 2, Math.max(x1 - x0, 0.6), 2.6, Math.max(z1 - z0, 0.6), 9, 6.4, B('roof').b); addCol({ x0, x1, z0, z1, h: 2.6 }); };
  wall(cx - 28, cz - 20, cx - 4, cz - 19.4); wall(cx + 4, cz - 20, cx + 28, cz - 19.4);
  wall(cx - 28, cz - 20, cx - 27.4, cz + 20); wall(cx + 27.4, cz - 20, cx + 28, cz + 20); wall(cx - 28, cz + 19.4, cx + 28, cz + 20);
  addTower(B, B('roof').b, cx, cz + 8, 28, 12, 8, 'glass', '#ffffff');
  addTower(B, B('roof').b, cx - 6, cz + 8, 14, 10, 12, 'house', '#ffffff');
  const pool = new THREE.Mesh(new THREE.PlaneGeometry(14, 6), new THREE.MeshStandardMaterial({ color: 0x2fc6d9, roughness: 0.05, metalness: 0.2, emissive: 0x0a6f88, emissiveIntensity: 0.4 }));
  pool.rotation.x = -Math.PI / 2; pool.position.set(cx + 12, 0.05, cz - 6); S.add(pool);
  for (const [x, z] of [[-22, -14], [22, -14], [-22, 14], [22, 14], [-10, -14], [10, -14]]) palms.push([cx + x, cz + z]);
  sign('VILLA CAPI', cx, 3.6, cz - 20.1, Math.PI, 7, 1.6, '#ffd700', '#111111', false);
}
function buildProps() {
  // palmeras de playa
  for (let z = -420; z < 430; z += 16) { if (z > -345 && z < -250) continue; palms.push([384 + sr(-3, 3), z + sr(-4, 4)]); if (srand() < 0.5) palms.push([420 + sr(-4, 4), z + sr(-4, 4)]); }
  for (let x = -420; x < 360; x += 16) { if (Math.abs(x - 160) < 34) continue; palms.push([x + sr(-4, 4), 384 + sr(-3, 3)]); }
  for (let x = -420; x < 368; x += 22) { palms.push([x + sr(-4, 4), -396 + sr(-6, 6)]); palms.push([-396 + sr(-6, 6), x + sr(-4, 4)]); }
  for (let k = 0; k < 70; k++) umbrellas.push(srand() < 0.6 ? [sr(392, 432), sr(-250, 360)] : [sr(-300, 100), sr(392, 430)]);
  // palmera: tronco + copa (instanciadas)
  const trunkG = new THREE.CylinderGeometry(0.16, 0.3, 9, 7, 4); trunkG.translate(0, 4.5, 0);
  const trunkM = new THREE.MeshStandardMaterial({ map: groundTex('#8a7356', 30, g => { g.fillStyle = 'rgba(0,0,0,.3)'; for (let i = 0; i < 256; i += 16) g.fillRect(0, i, 256, 5); }), roughness: 1 });
  const fr = cvs(64, 256, g => {
    g.translate(32, 0); g.strokeStyle = '#3b6b2a'; g.lineWidth = 3; g.beginPath(); g.moveTo(0, 0); g.lineTo(0, 256); g.stroke();
    for (let y = 6; y < 250; y += 6) { const l = 30 * Math.sin(y / 256 * Math.PI) + 2; g.strokeStyle = `hsl(${95 + Math.random() * 20},${45 + Math.random() * 15}%,${26 + Math.random() * 12}%)`; g.lineWidth = 3; g.beginPath(); g.moveTo(0, y); g.lineTo(-l, y + 14); g.moveTo(0, y); g.lineTo(l, y + 14); g.stroke(); }
  });
  const frT = tex(fr); frT.wrapS = frT.wrapT = THREE.ClampToEdgeWrapping;
  const cb = new Batch();
  for (let f = 0; f < 9; f++) {
    const a = f / 9 * Math.PI * 2 + (f % 2) * 0.2, ca = Math.cos(a), sa = Math.sin(a), L = 4.2, wd = 1.3;
    let px = 0, py = 0, pz = 0;
    for (let s = 0; s < 4; s++) {
      const t0 = s / 4, t1 = (s + 1) / 4, droop = (t) => 0.9 - t * t * 3.2;
      const x1 = ca * L * t1, z1 = sa * L * t1, y1 = droop(t1) + (f % 3) * 0.2;
      const ox = -sa * wd / 2, oz = ca * wd / 2;
      cb.quad([px - ox, py, pz - oz], [px + ox, py, pz + oz], [x1 + ox, y1, z1 + oz], [x1 - ox, y1, z1 - oz], 0, t0, 1, t1);
      px = x1; py = y1; pz = z1;
    }
  }
  const crownM = new THREE.MeshStandardMaterial({ map: frT, alphaTest: 0.5, side: THREE.DoubleSide, roughness: 0.8 });
  const trunks = new THREE.InstancedMesh(trunkG, trunkM, palms.length), crowns = new THREE.InstancedMesh(cb.geo(), crownM, palms.length);
  crowns.customDepthMaterial = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: frT, alphaTest: 0.5 });
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), top = new THREE.Matrix4();
  palms.forEach(([x, z], i) => {
    const s = sr(0.8, 1.25); e.set(sr(-0.12, 0.12), sr(0, 6.28), sr(-0.12, 0.12)); q.setFromEuler(e);
    m.compose(new THREE.Vector3(x, 0, z), q, new THREE.Vector3(s, s, s)); trunks.setMatrixAt(i, m);
    top.makeTranslation(0, 9, 0); top.premultiply(m); crowns.setMatrixAt(i, top);
    addCol({ x, z, r: 0.35 * s, round: true, h: 9 });
  });
  for (const o of [trunks, crowns]) { o.castShadow = true; o.receiveShadow = true; S.add(o); }
  // árboles de parque
  const tg = new THREE.IcosahedronGeometry(2.6, 1); tg.translate(0, 5, 0);
  const tm = new THREE.MeshStandardMaterial({ color: 0x3f6f2f, roughness: 0.9, flatShading: true });
  const ti = new THREE.InstancedMesh(tg, tm, trees.length), tt = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.2, 0.3, 4, 6).translate(0, 2, 0), trunkM, trees.length);
  trees.forEach(([x, z], i) => { const s = sr(0.8, 1.4); m.compose(new THREE.Vector3(x, 0, z), q.setFromEuler(e.set(0, sr(0, 6), 0)), new THREE.Vector3(s, s * sr(0.9, 1.2), s)); ti.setMatrixAt(i, m); tt.setMatrixAt(i, m); ti.setColorAt(i, new THREE.Color().setHSL(sr(0.22, 0.3), 0.5, sr(0.22, 0.32))); addCol({ x, z, r: 0.4, round: true, h: 6 }); });
  for (const o of [ti, tt]) { o.castShadow = true; o.receiveShadow = true; S.add(o); }
  // farolas + charcos de luz
  const poleG = new THREE.CylinderGeometry(0.09, 0.13, 7, 6).translate(0, 3.5, 0);
  const armG = new THREE.BoxGeometry(0.12, 0.12, 2.2).translate(0, 7, 1.1), headG = new THREE.BoxGeometry(0.5, 0.18, 0.9).translate(0, 6.9, 2.1);
  const poleM = new THREE.MeshStandardMaterial({ color: 0x2f3438, metalness: 0.7, roughness: 0.4 });
  const P = [new THREE.InstancedMesh(poleG, poleM, lamps.length), new THREE.InstancedMesh(armG, poleM, lamps.length), new THREE.InstancedMesh(headG, W.lampMat, lamps.length)];
  const poolG = new THREE.PlaneGeometry(11, 11).rotateX(-Math.PI / 2).translate(0, 0.2, 2.6);
  const pools = new THREE.InstancedMesh(poolG, W.poolMat, lamps.length);
  lamps.forEach(([x, z, a], i) => { m.compose(new THREE.Vector3(x, 0.15, z), q.setFromEuler(e.set(0, a, 0)), new THREE.Vector3(1, 1, 1)); P.forEach(p => p.setMatrixAt(i, m)); pools.setMatrixAt(i, m); addCol({ x, z, r: 0.15, round: true, h: 7 }); });
  P.forEach(p => { p.castShadow = true; S.add(p); }); S.add(pools);
  // sombrillas
  const ug = new THREE.ConeGeometry(1.6, 0.7, 10).translate(0, 2.4, 0), um = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8 });
  const ui = new THREE.InstancedMesh(ug, um, umbrellas.length), up = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.04, 0.04, 2.4, 5).translate(0, 1.2, 0), poleM, umbrellas.length);
  umbrellas.forEach(([x, z], i) => { m.makeTranslation(x, 0, z); ui.setMatrixAt(i, m); up.setMatrixAt(i, m); ui.setColorAt(i, new THREE.Color(spick(['#ff5a5f', '#ffc24b', '#00c2b2', '#ffffff', '#4aa3ff']))); });
  ui.castShadow = true; S.add(ui); S.add(up);
}
// mapa base para minimapa (1 px = 1 m)
function buildMapCanvas() {
  W.map = cvs(900, 900, g => {
    const o = 450; g.fillStyle = '#1d5f86'; g.fillRect(0, 0, 900, 900);
    g.fillStyle = '#d9c48f'; g.fillRect(o - ISLE, o - ISLE, ISLE * 2, ISLE * 2);
    g.fillStyle = '#4c7a3c'; g.fillRect(o - ISLE + 14, o - ISLE + 14, ISLE - 14 + 368, ISLE - 14 + 368);
    g.fillStyle = '#7a5a3c'; for (const [x0, z0, x1, z1] of W.piers) g.fillRect(o + x0, o + z0, x1 - x0, z1 - z0);
    g.fillStyle = '#5b5e63'; g.fillRect(o - 368, o - 368, 736, 736);
    for (let i = 0; i < NB; i++) for (let j = 0; j < NB; j++) {
      const d = district(i, j);
      g.fillStyle = { park: '#4f8a3e', beach: '#d8cfc0', ind: '#9aa0a6', down: '#c9ced6', res: '#cfd6c4' }[d];
      g.fillRect(o + blockC(i) - 32, o + blockC(j) - 32, 64, 64);
    }
    g.fillStyle = '#e9e9e9'; g.fillRect(o + 132, o + 385, 56, 40);
  });
}
async function buildWorld(progress) {
  const tick = () => new Promise(r => setTimeout(r, 0));
  initRenderer(); initSky(); initOcean(); progress(0.3); await tick();
  buildMaterials(); buildRoads(); buildGround(); progress(0.45); await tick();
  for (let i = 0; i < NB; i++) for (let j = 0; j < NB; j++) buildBlock(i, j);
  buildMansion(); progress(0.6); await tick();
  for (const [k, v] of batches) { if (!v.mat) v.mat = B('misc').mat; v.b.mesh(v.mat, !['road', 'cross', 'grass'].includes(k), true); }
  buildProps(); buildMapCanvas(); progress(0.75); await tick();
  // dinero escondido por la ciudad
  for (let k = 0; k < 30; k++) { const i = Math.floor(sr(0, NB)), j = Math.floor(sr(0, NB)), s = spick([-1, 1]), ax = srand() < 0.5; W.cash.push({ x: blockC(i) + (ax ? s * 29.5 : sr(-25, 25)), z: blockC(j) + (ax ? sr(-25, 25) : s * 29.5), v: randi(2, 12) * 50 }); }
}
