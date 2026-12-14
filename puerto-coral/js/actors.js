// Puerto Coral — personas, coches y tráfico
'use strict';
const matCache = {};
const matC = (c, r = 0.8, m = 0) => matCache[c + r + m] || (matCache[c + r + m] = new THREE.MeshStandardMaterial({ color: c, roughness: r, metalness: m }));
const HG = {};
function initHumanGeo() {
  HG.mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.78 });
  HG.gun = new THREE.BoxGeometry(0.05, 0.12, 0.28); HG.gun.translate(0, -0.64, 0.1);
}
// une piezas con color por vértice: un solo draw call por parte del cuerpo
function mergeColored(parts) {
  const P = [], N = [], C = [], col = new THREE.Color();
  for (const [g0, c, m] of parts) {
    const g = g0.index ? g0.toNonIndexed() : g0; if (m) g.applyMatrix4(m);
    col.set(c).convertSRGBToLinear();
    const p = g.attributes.position.array, n = g.attributes.normal.array;
    for (let i = 0; i < p.length; i++) { P.push(p[i]); N.push(n[i]); }
    for (let i = 0; i < p.length / 3; i++) C.push(col.r, col.g, col.b);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(C, 3));
  g.computeBoundingSphere(); return g;
}
const bx = (w, h, d, x, y, z) => new THREE.BoxGeometry(w, h, d).translate(x, y, z);
const SKINS = ['#f1c27d', '#e0ac69', '#c68642', '#8d5524', '#ffdbac', '#6b4423'];
const PANTS = ['#2b3a55', '#3b3b3b', '#6b5a3e', '#1f2a44', '#c2b280', '#e9e4d8', '#4a5a3a'];
const HAIR = ['#1a1a1a', '#3b2416', '#6a4a2a', '#c9a15a', '#8a8a8a'];
const SHOES = ['#1a1a1a', '#f2f2f2', '#5a3a22', '#2a2a2a'];
function makeHuman(o = {}) {
  const g = new THREE.Group(), body = new THREE.Group(); g.add(body);
  const shirt = o.shirt || new THREE.Color().setHSL(Math.random(), rand(0.3, 0.7), rand(0.3, 0.65)).getStyle();
  const skin = o.skin || pick(SKINS), pants = o.pants || pick(PANTS), hair = o.hair || pick(HAIR), shoe = o.shoe || pick(SHOES);
  const head = new THREE.SphereGeometry(0.118, 14, 10).scale(1, 1.18, 1.08).translate(0, 1.7, 0);
  const hairG = new THREE.SphereGeometry(0.128, 14, 8, 0, Math.PI * 2, 0, Math.PI * 0.52).translate(0, 1.725, -0.012);
  const torso = new THREE.CylinderGeometry(0.23, 0.19, 0.56, 8, 1).scale(1, 1, 0.58).translate(0, 1.26, 0);
  const bodyG = mergeColored([
    [torso, shirt], [bx(0.36, 0.18, 0.22, 0, 0.93, 0), pants], [bx(0.37, 0.05, 0.23, 0, 1.0, 0), '#2a1d14'],
    [new THREE.CylinderGeometry(0.055, 0.06, 0.1, 8).translate(0, 1.56, 0), skin], [head, skin], [hairG, hair],
    [bx(0.03, 0.05, 0.04, 0, 1.69, 0.12), skin], [bx(0.03, 0.018, 0.01, -0.045, 1.725, 0.118), '#1a1a1a'], [bx(0.03, 0.018, 0.01, 0.045, 1.725, 0.118), '#1a1a1a']
  ]);
  const armG = mergeColored([[bx(0.13, 0.3, 0.14, 0, -0.14, 0), shirt], [bx(0.1, 0.3, 0.11, 0, -0.43, 0), skin], [bx(0.085, 0.11, 0.1, 0, -0.63, 0.01), skin]]);
  const legG = mergeColored([[bx(0.16, 0.8, 0.17, 0, -0.4, 0), pants], [bx(0.13, 0.09, 0.27, 0, -0.84, 0.05), shoe]]);
  const add = (geo, parent = body, m = HG.mat) => { const x = new THREE.Mesh(geo, m); x.castShadow = true; parent.add(x); return x; };
  add(bodyG);
  const piv = (x, y) => { const p = new THREE.Group(); p.position.set(x, y, 0); body.add(p); return p; };
  const la = piv(-0.27, 1.5), ra = piv(0.27, 1.5), ll = piv(-0.1, 0.88), rl = piv(0.1, 0.88);
  add(armG, la); add(armG, ra); add(legG, ll); add(legG, rl);
  const gun = add(HG.gun, ra, matC('#151515', 0.4, 0.6)); gun.visible = false;
  S.add(g);
  return { g, body, la, ra, ll, rl, gun, phase: rand(0, 6), geos: [bodyG, armG, legG] };
}
function animHuman(m, dt, speed, aim) {
  m.phase += dt * (2 + speed * 2.4);
  const a = clamp(speed * 0.3, 0, 0.95), s = Math.sin(m.phase);
  m.ll.rotation.x = s * a; m.rl.rotation.x = -s * a;
  m.la.rotation.x = -s * a * 0.8; m.ra.rotation.x = aim ? -1.5 : s * a * 0.8;
  m.la.rotation.z = -0.06; m.ra.rotation.z = aim ? 0 : 0.06;
  m.body.position.y = Math.abs(Math.cos(m.phase)) * 0.04 * a;
  m.gun.visible = !!aim;
}

// ---------- Peatones y enemigos ----------
class Ped {
  constructor(x, z, o = {}) {
    this.x = x; this.z = z; this.y = groundY(x, z); this.vy = 0; this.h = rand(-3, 3);
    this.role = o.role || 'civ'; this.hp = o.hp || 40; this.maxHp = this.hp; this.name = o.name || '';
    this.m = makeHuman(o); this.state = o.state || 'walk'; this.t = 0; this.cd = rand(0.5, 1.5);
    this.speed = 0; this.dead = false; this.deadT = 0; this.weapon = o.weapon || null; this.group = o.group || null;
    this.acc = o.acc || 0.35; this.dmg = o.dmg || 7; this.home = { x, z }; this.aggro = o.aggro || 40;
    this.bi = Math.floor((x - ORG) / CELL); this.bj = Math.floor((z - ORG) / CELL);
    this.ci = randi(0, 3); this.dir = Math.random() < 0.5 ? 1 : -1;
    this.sync();
  }
  sync() { this.m.g.position.set(this.x, this.y, this.z); this.m.g.rotation.y = this.h; }
  corner(i) { const s = [[-1, -1], [1, -1], [1, 1], [-1, 1]][(i + 4) % 4]; return { x: blockC(this.bi) + s[0] * 29.5, z: blockC(this.bj) + s[1] * 29.5, s }; }
  remove() { S.remove(this.m.g); for (const g of this.m.geos) g.dispose(); this.gone = true; }
  hurt(n, src) {
    if (this.dead) return;
    this.hp -= n; spawnFx('blood', this.x, this.y + 1.3, this.z, 6);
    if (this.hp <= 0) this.die(src);
    else if (this.role === 'civ') this.scare(src ? src.x : this.x, src ? src.z : this.z);
    else this.state = 'attack';
  }
  die(src) {
    this.dead = true; this.state = 'dead'; this.deadT = 0; this.hp = 0;
    this.m.g.rotation.x = 0; this.fall = 0;
    if (src === PL) onKill(this);
  }
  scare(x, z) { if (this.role !== 'civ' || this.dead) return; this.state = 'flee'; this.t = rand(5, 9); this.fx = x; this.fz = z; }
  moveTo(tx, tz, sp, dt) {
    const dx = tx - this.x, dz = tz - this.z, d = Math.hypot(dx, dz);
    if (d < 0.3) { this.speed = 0; return d; }
    const th = Math.atan2(dx, dz); this.h += wrapA(th - this.h) * Math.min(1, dt * 8);
    this.x += Math.sin(this.h) * sp * dt; this.z += Math.cos(this.h) * sp * dt; this.speed = sp;
    return d;
  }
  update(dt) {
    if (this.dead) {
      this.deadT += dt; this.fall = Math.min(1, (this.fall || 0) + dt * 3);
      this.m.g.rotation.x = -Math.PI / 2 * this.fall; this.m.g.position.y = this.y + 0.15 * this.fall;
      animHuman(this.m, 0, 0, false); return;
    }
    this.t -= dt; this.cd -= dt;
    const dp = Math.hypot(PL.x - this.x, PL.z - this.z);
    if (this.role === 'civ') this.civ(dt);
    else if (this.role === 'npc') { this.speed = 0; this.h += wrapA(Math.atan2(PL.x - this.x, PL.z - this.z) - this.h) * Math.min(1, dt * 3); }
    else this.fight(dt, dp);
    const p = { x: this.x, z: this.z }; pushOut(p, 0.35, this.y); bound(p, this.px ?? p.x, this.pz ?? p.z); this.x = this.px = p.x; this.z = this.pz = p.z;
    this.y = lerp(this.y, groundY(this.x, this.z), Math.min(1, dt * 12));
    animHuman(this.m, dt, this.speed, this.aiming);
    this.sync();
  }
  civ(dt) {
    if (this.state === 'flee') {
      const dx = this.x - this.fx, dz = this.z - this.fz, d = Math.hypot(dx, dz) || 1;
      this.moveTo(this.x + dx / d * 5, this.z + dz / d * 5, 5, dt);
      if (this.t < 0) { this.state = 'walk'; this.bi = clamp(Math.floor((this.x - ORG) / CELL), 0, NB - 1); this.bj = clamp(Math.floor((this.z - ORG) / CELL), 0, NB - 1); }
      return;
    }
    const c = this.corner(this.ci);
    if (this.moveTo(c.x, c.z, 1.35, dt) < 0.8) {
      if (Math.random() < 0.25) { // cruzar la calle
        const ax = Math.random() < 0.5, ni = this.bi + (ax ? c.s[0] : 0), nj = this.bj + (ax ? 0 : c.s[1]);
        if (ni >= 0 && nj >= 0 && ni < NB && nj < NB) { this.bi = ni; this.bj = nj; const ns = [ax ? -c.s[0] : c.s[0], ax ? c.s[1] : -c.s[1]]; this.ci = [[-1, -1], [1, -1], [1, 1], [-1, 1]].findIndex(s => s[0] === ns[0] && s[1] === ns[1]); return; }
      }
      this.ci = (this.ci + this.dir + 4) % 4;
    }
  }
  fight(dt, dp) {
    const tx = PL.inCar ? PL.inCar.x : PL.x, tz = PL.inCar ? PL.inCar.z : PL.z;
    if (this.state === 'guard') { this.speed = 0; this.aiming = false; if (dp < this.aggro && !PL.dead) this.state = 'attack'; return; }
    if (PL.dead) { this.aiming = false; this.speed = 0; return; }
    const see = this.canSee(tx, tz);
    this.aiming = see && dp < 45;
    if (dp > (see ? 16 : 3) && dp < 160) this.moveTo(tx, tz, dp > 30 ? 4.2 : 2.6, dt);
    else {
      this.speed = 0; this.h += wrapA(Math.atan2(tx - this.x, tz - this.z) - this.h) * Math.min(1, dt * 6);
      if (this.t < 0) { this.t = rand(1, 2.5); this.sd = rand(-1, 1); }
      const sx = Math.cos(this.h) * this.sd * 1.6 * dt, sz = -Math.sin(this.h) * this.sd * 1.6 * dt; this.x += sx; this.z += sz; if (this.sd) this.speed = 1.6;
    }
    if (this.aiming && this.cd < 0) {
      this.cd = this.weapon === 'smg' ? rand(0.12, 0.2) : rand(0.6, 1.2);
      enemyShoot(this, tx, tz, dp);
    }
  }
  canSee(tx, tz) {
    const dx = tx - this.x, dz = tz - this.z, d = Math.hypot(dx, dz);
    if (d < 1) return true;
    return rayWall(this.x, this.y + 1.5, this.z, dx / d, 0, dz / d, d) >= d - 0.5;
  }
}

// ---------- Coches ----------
const CARS = {
  sedan: { L: 4.6, W: 1.86, H: 1.45, top: 30, acc: 10, colors: ['#c0c4c8', '#1d1f22', '#7a1f1f', '#2c4a7a', '#e8e6df', '#3d5a40', '#8a8f94'] },
  sport: { L: 4.4, W: 1.96, H: 1.18, top: 46, acc: 17, colors: ['#e01b24', '#ffb000', '#0a84ff', '#f2f2f2', '#111111', '#ff4fd8'] },
  suv: { L: 4.9, W: 2.0, H: 1.8, top: 30, acc: 9, colors: ['#1d1f22', '#e8e6df', '#5a5f66', '#3b2a20', '#28465a'] },
  van: { L: 5.3, W: 2.05, H: 2.25, top: 24, acc: 7, colors: ['#f2f2f2', '#d9c9a3', '#5a7d9a'] },
  taxi: { L: 4.6, W: 1.86, H: 1.45, top: 30, acc: 10, colors: ['#f5c400'] },
  police: { L: 4.7, W: 1.9, H: 1.45, top: 40, acc: 14, colors: ['#f4f4f4'] }
};
const CG = {};
function carGeo(t) {
  if (CG[t]) return CG[t];
  const c = CARS[t], L = c.L, W = c.W, H = c.H, b = 0.07, hl = L / 2, wz = hl - 0.85, ar = 0.5;
  const ext = (s, w) => {
    const g = new THREE.ExtrudeGeometry(s, { depth: w - 2 * b, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 2, steps: 1, curveSegments: 10 });
    g.rotateY(-Math.PI / 2); g.translate(w / 2 - b, 0, 0); g.computeVertexNormals(); return g;
  };
  const shp = pts => { const s = new THREE.Shape(); s.moveTo(pts[0][0], pts[0][1]); for (const p of pts.slice(1)) s.lineTo(p[0], p[1]); return s; };
  const belt = t === 'van' ? H * 0.55 : t === 'suv' ? H * 0.6 : H * 0.66, base = 0.3;
  const hood = t === 'van' ? hl - 0.7 : t === 'sport' ? hl - 1.5 : hl - 1.2, rear = t === 'van' || t === 'suv' ? -hl + 0.15 : -hl + 0.95;
  // carrocería con pasos de rueda recortados en el perfil
  const bs = new THREE.Shape(); bs.moveTo(-hl, base + 0.08);
  bs.lineTo(-hl + 0.12, base);
  for (const z of [-wz, wz]) { bs.lineTo(z - ar, base); bs.absarc(z, base, ar, Math.PI, 0, true); }
  bs.lineTo(hl - 0.12, base); bs.lineTo(hl, base + 0.1);
  for (const p of [[hl, belt - 0.22], [hl - 0.25, belt - 0.05], [hood, belt], [rear, belt], [-hl, belt - 0.12]]) bs.lineTo(p[0], p[1]);
  const body = ext(bs, W);
  const roofF = t === 'van' ? hl - 1.1 : t === 'sport' ? hood - 1.1 : hood - 0.85, roofR = t === 'van' || t === 'suv' ? -hl + 0.2 : rear + 0.55;
  const cabin = ext(shp([[hood + 0.05, belt - 0.02], [roofF, H - 0.06], [roofR, H - 0.06], [rear - 0.05, belt - 0.02]]), W - 0.14);
  const roof = ext(shp([[roofF - 0.05, H - 0.1], [roofR + 0.02, H - 0.1], [roofR + 0.05, H], [roofF - 0.1, H]]), W - 0.1);
  const lb = new Batch(), tb = new Batch(), kb = new Batch(), hy = belt - 0.4;
  for (const s of [-1, 1]) {
    lb.box(s * (W / 2 - 0.3), hy, hl + 0.06, 0.4, 0.14, 0.06, 1, 1, lb);
    tb.box(s * (W / 2 - 0.28), belt - 0.36, -hl - 0.06, 0.42, 0.15, 0.06, 1, 1, tb);
    kb.box(s * (W / 2 + 0.06), belt + 0.02, hood - 0.1, 0.12, 0.1, 0.16, 1, 1, kb); // retrovisores
  }
  kb.box(0, hy - 0.02, hl + 0.06, W - 1.1, 0.16, 0.05, 1, 1, kb); // parrilla
  kb.box(0, base + 0.05, -hl - 0.06, W - 0.3, 0.16, 0.06, 1, 1, kb); // parachoques
  kb.box(0, base + 0.05, hl + 0.06, W - 0.3, 0.12, 0.06, 1, 1, kb);
  const wheel = new THREE.CylinderGeometry(0.36, 0.36, 0.25, 18); wheel.rotateZ(Math.PI / 2);
  return CG[t] = { body, cabin, roof, lights: lb.geo(), tails: tb.geo(), trim: kb.geo(), wheel, belt, wz };
}
const CM = {};
function initCarMats() {
  CM.glass = new THREE.MeshStandardMaterial({ color: 0x0c1218, roughness: 0.05, metalness: 0.9 });
  CM.tire = new THREE.MeshStandardMaterial({ color: 0x111111, roughness: 0.9 });
  const rimT = tex(cvs(128, 128, g => {
    g.fillStyle = '#141414'; g.fillRect(0, 0, 128, 128);
    const r = g.createRadialGradient(64, 64, 4, 64, 64, 40); r.addColorStop(0, '#f0f2f4'); r.addColorStop(1, '#8a9096');
    g.fillStyle = r; g.beginPath(); g.arc(64, 64, 40, 0, 7); g.fill();
    g.fillStyle = '#2a2c30'; for (let k = 0; k < 5; k++) { g.save(); g.translate(64, 64); g.rotate(k / 5 * Math.PI * 2); g.beginPath(); g.ellipse(0, 22, 7, 13, 0, 0, 7); g.fill(); g.restore(); }
    g.fillStyle = '#d0d4d8'; g.beginPath(); g.arc(64, 64, 8, 0, 7); g.fill();
  }));
  CM.rim = new THREE.MeshStandardMaterial({ map: rimT, roughness: 0.35, metalness: 0.7 });
  CM.head = new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xfff3d6, emissiveIntensity: 0.4 });
  CM.tail = new THREE.MeshStandardMaterial({ color: 0x550000, emissive: 0xff1a1a, emissiveIntensity: 0.6 });
  CM.burnt = new THREE.MeshStandardMaterial({ color: 0x141210, roughness: 1 });
  CM.red = new THREE.MeshStandardMaterial({ color: 0x300000, emissive: 0xff0000, emissiveIntensity: 0 });
  CM.blue = new THREE.MeshStandardMaterial({ color: 0x000030, emissive: 0x2060ff, emissiveIntensity: 0 });
  CM.black = matC('#111111', 0.5, 0.3);
}
let carId = 0;
class Car {
  constructor(type, x, z, h, color) {
    const c = CARS[type], g = carGeo(type);
    this.id = carId++; this.type = type; this.c = c; this.x = x; this.z = z; this.y = groundY(x, z); this.h = h;
    this.vx = 0; this.vz = 0; this.steer = 0; this.thr = 0; this.brake = 0; this.hb = false; this.hp = 100; this.dead = false; this.fire = 0;
    this.color = color || pick(c.colors); this.driver = null; this.ai = null; this.wheelRot = 0; this.roll = 0; this.pitch = 0;
    const paint = new THREE.MeshStandardMaterial({ color: this.color, roughness: 0.26, metalness: 0.55 });
    this.paint = paint;
    this.g = new THREE.Group(); this.body = new THREE.Group(); this.g.add(this.body);
    const add = (geo, m, p = this.body) => { const o = new THREE.Mesh(geo, m); o.castShadow = true; o.receiveShadow = true; p.add(o); return o; };
    this.meshes = [add(g.body, paint), add(g.cabin, CM.glass), add(g.roof, type === 'police' ? CM.black : paint)];
    add(g.lights, CM.head); add(g.tails, CM.tail); add(g.trim, CM.black);
    this.wheels = [];
    for (const [sx, sz] of [[-1, 1], [1, 1], [-1, -1], [1, -1]]) {
      const w = add(g.wheel, [CM.tire, CM.rim, CM.rim], this.g); w.position.set(sx * (c.W / 2 - 0.15), 0.36, sz * g.wz); this.wheels.push(w);
    }
    if (type === 'police') {
      this.lr = add(new THREE.BoxGeometry(0.5, 0.14, 0.26), CM.red); this.lr.position.set(-0.3, c.H + 0.06, -0.2);
      this.lb = add(new THREE.BoxGeometry(0.5, 0.14, 0.26), CM.blue); this.lb.position.set(0.3, c.H + 0.06, -0.2);
      this.lr.material = CM.red.clone(); this.lb.material = CM.blue.clone();
      const door = add(new THREE.BoxGeometry(0.02, 0.32, 1.6), CM.black); door.position.set(c.W / 2 + 0.01, g.belt - 0.35, 0.1);
      const door2 = door.clone(); door2.position.x = -c.W / 2 - 0.01; this.body.add(door2);
    }
    if (type === 'taxi') { const s = add(new THREE.BoxGeometry(0.6, 0.2, 0.25), matC('#ffffff')); s.position.set(0, c.H + 0.1, -0.2); }
    S.add(this.g); this.sync();
  }
  get speed() { return this.vx * Math.sin(this.h) + this.vz * Math.cos(this.h); }
  sync() {
    this.g.position.set(this.x, this.y, this.z); this.g.rotation.y = this.h;
    this.body.rotation.z = this.roll; this.body.rotation.x = this.pitch;
    for (let i = 0; i < 4; i++) { const w = this.wheels[i]; w.rotation.set(this.wheelRot, i < 2 ? this.steer * 0.5 : 0, 0, 'YXZ'); }
  }
  remove() { S.remove(this.g); this.paint.dispose(); this.gone = true; }
  damage(n) {
    if (this.dead) return;
    this.hp -= n;
    if (this.hp <= 0 && !this.fire) { this.fire = 4.5; }
  }
  explode() {
    this.dead = true; this.fire = 0; this.hp = 0;
    for (const m of this.meshes) m.material = CM.burnt;
    spawnFx('boom', this.x, this.y + 1, this.z, 1); A.boom(); shake(1.2);
    this.vx *= 0.2; this.vz *= 0.2;
    explosionDamage(this.x, this.z, 9, this);
  }
  update(dt) {
    const c = this.c, fx = Math.sin(this.h), fz = Math.cos(this.h), rx = -fz, rz = fx;
    let vf = this.vx * fx + this.vz * fz, vs = this.vx * rx + this.vz * rz;
    const thr = this.dead ? 0 : this.thr, steer = this.dead ? 0 : this.steer;
    const boost = this.boost ? 1.35 : 1;
    if (thr > 0) vf += (vf < -0.5 ? c.acc * 2 : c.acc * boost * (1 - clamp(vf / (c.top * boost), 0, 1))) * thr * dt;
    else if (thr < 0) vf += (vf > 0.5 ? -c.acc * 2.2 : -c.acc * 0.6 * (vf > -10 ? 1 : 0)) * -thr * dt;
    vf -= vf * (thr === 0 ? 0.35 : 0.06) * dt;
    if (this.hb) vf -= Math.sign(vf) * Math.min(Math.abs(vf), 9 * dt);
    if (thr === 0 && Math.abs(vf) < 0.4) vf = 0;
    const grip = this.hb ? 1.2 : 9;
    vs *= Math.exp(-grip * dt);
    const turn = steer * 2.0 * clamp(vf / 6, -1, 1) * (1 - 0.5 * clamp(Math.abs(vf) / c.top, 0, 1)) * (this.hb ? 1.5 : 1);
    this.h += turn * dt;
    this.vx = fx * vf + rx * vs; this.vz = fz * vf + rz * vs;
    const ox = this.x, oz = this.z;
    this.x += this.vx * dt; this.z += this.vz * dt;
    const bp = { x: this.x, z: this.z }, bn = bound(bp, ox, oz);
    if (bn) { this.x = bp.x; this.z = bp.z; if (bn.x) this.vx *= -0.3; if (bn.z) this.vz *= -0.3; }
    // colisión con edificios (dos círculos)
    const off = c.L / 2 - c.W / 2, r = c.W / 2 + 0.05;
    for (const s of [1, -1]) {
      const p = { x: this.x + fx * off * s, z: this.z + fz * off * s }, ox = p.x, oz = p.z;
      const n = pushOut(p, r, 0.5);
      if (n) {
        this.x += p.x - ox; this.z += p.z - oz;
        const imp = -(this.vx * n.x + this.vz * n.z);
        if (imp > 0) {
          this.vx += n.x * imp * 1.25; this.vz += n.z * imp * 1.25;
          if (imp > 5) { this.damage(imp * 1.2); if (this.driver === PL) { A.crash(imp); shake(imp / 25); } }
        }
      }
    }
    this.y = lerp(this.y, groundY(this.x, this.z), Math.min(1, dt * 10));
    this.wheelRot += vf * dt / 0.36;
    this.roll = lerp(this.roll, -turn * Math.abs(vf) * 0.004, Math.min(1, dt * 5));
    this.pitch = lerp(this.pitch, -thr * 0.015 * (Math.abs(vf) < c.top * 0.9 ? 1 : 0), Math.min(1, dt * 4));
    if (this.fire > 0) {
      this.fire -= dt; if (Math.random() < dt * 30) spawnFx('fire', this.x + rand(-1, 1), this.y + 1.2, this.z + rand(-1, 1), 1);
      if (this.fire <= 0) this.explode();
    } else if (this.hp < 40 && !this.dead && Math.random() < dt * 8) spawnFx('smoke', this.x + fx * (c.L / 2 - 0.6), this.y + 1.1, this.z + fz * (c.L / 2 - 0.6), 1);
    if (this.dead && Math.random() < dt * 4) spawnFx('smoke', this.x, this.y + 1.2, this.z, 1);
    if (this.lr) { const on = this.siren && Math.sin(G.t * 14) > 0; this.lr.material.emissiveIntensity = this.siren ? (on ? 4 : 0) : 0; this.lb.material.emissiveIntensity = this.siren ? (on ? 0 : 4) : 0; }
    this.sync();
  }
  // punto en coordenadas locales del coche
  local(x, z) { const dx = x - this.x, dz = z - this.z, fx = Math.sin(this.h), fz = Math.cos(this.h); return { f: dx * fx + dz * fz, s: dx * -fz + dz * fx }; }
}
function carCollisions(cars) {
  for (let i = 0; i < cars.length; i++) for (let j = i + 1; j < cars.length; j++) {
    const a = cars[i], b = cars[j];
    if (d2(a.x, a.z, b.x, b.z) > 49) continue;
    for (const sa of [1, -1]) for (const sb of [1, -1]) {
      const oa = a.c.L / 2 - a.c.W / 2, ob = b.c.L / 2 - b.c.W / 2;
      const ax = a.x + Math.sin(a.h) * oa * sa, az = a.z + Math.cos(a.h) * oa * sa, bx = b.x + Math.sin(b.h) * ob * sb, bz = b.z + Math.cos(b.h) * ob * sb;
      const dx = bx - ax, dz = bz - az, d = Math.hypot(dx, dz), rr = a.c.W / 2 + b.c.W / 2;
      if (d >= rr || d < 1e-4) continue;
      const nx = dx / d, nz = dz / d, pen = (rr - d) / 2;
      a.x -= nx * pen; a.z -= nz * pen; b.x += nx * pen; b.z += nz * pen;
      const rv = (b.vx - a.vx) * nx + (b.vz - a.vz) * nz;
      if (rv < 0) {
        const j2 = -rv * 0.65; a.vx -= nx * j2; a.vz -= nz * j2; b.vx += nx * j2; b.vz += nz * j2;
        if (-rv > 4) { a.damage(-rv); b.damage(-rv); if (a.driver === PL || b.driver === PL) { A.crash(-rv); shake(-rv / 30); } }
        if (a.ai) a.ai.wait = 2; if (b.ai) b.ai.wait = 2;
        if ((a.driver === PL && b.type === 'police') || (b.driver === PL && a.type === 'police')) addWanted(1, true);
      }
    }
  }
}

// ---------- Tráfico (IA sobre la red de calles) ----------
const node = (k, l) => W.nodes[k * (NB + 1) + l];
function nextNode(from, at) {
  const opts = [[1, 0], [-1, 0], [0, 1], [0, -1]].map(([a, b]) => [at.k + a, at.l + b]).filter(([k, l]) => k >= 0 && l >= 0 && k <= NB && l <= NB && !(from && k === from.k && l === from.l));
  const [k, l] = pick(opts.length ? opts : [[from.k, from.l]]); return node(k, l);
}
function laneP(a, b, lane, inset) {
  const dx = Math.sign(b.x - a.x), dz = Math.sign(b.z - a.z), rx = -dz, rz = dx;
  return { s: { x: a.x + rx * lane + dx * inset, z: a.z + rz * lane + dz * inset }, e: { x: b.x + rx * lane - dx * inset, z: b.z + rz * lane - dz * inset } };
}
function setRoute(car, a, b) { const ai = car.ai; ai.a = a; ai.b = b; const p = laneP(a, b, ai.lane, 10); ai.ps = p.s; ai.pe = p.e; ai.phase = 0; }
function aiDrive(car, dt, cars) {
  const ai = car.ai; if (car.dead || !car.driver) { car.thr = 0; car.hb = true; return; }
  car.hb = false;
  let tgt = ai.phase === 0 ? ai.ps : ai.pe;
  if (ai.chase) tgt = ai.chase(car) || tgt;
  const dx = tgt.x - car.x, dz = tgt.z - car.z, dist = Math.hypot(dx, dz);
  if (!ai.chase || ai.useRoad) {
    if (ai.phase === 0 && dist < 5) ai.phase = 1;
    else if (ai.phase === 1 && dist < 6) { const n = ai.pickNext ? ai.pickNext(car) : nextNode(ai.a, ai.b); setRoute(car, ai.b, n); }
  }
  const ang = wrapA(Math.atan2(dx, dz) - car.h);
  car.steer = clamp(ang * 2.2, -1, 1);
  let want = ai.speed * (ai.phase === 0 && !ai.chase ? 0.55 : 1) * (1 - clamp(Math.abs(ang) - 0.3, 0, 0.7));
  // frenar ante obstáculos
  if (!ai.chase) {
    ai.block = false;
    const chk = (x, z, w) => { const l = car.local(x, z); if (l.f > 0 && l.f < 7 + Math.abs(car.speed) * 0.9 && Math.abs(l.s) < w) ai.block = true; };
    for (const o of cars) if (o !== car && d2(o.x, o.z, car.x, car.z) < 600) chk(o.x, o.z, 2.1);
    if (!PL.inCar) chk(PL.x, PL.z, 1.8);
    for (const p of PEDS) if (!p.dead && d2(p.x, p.z, car.x, car.z) < 300) chk(p.x, p.z, 1.6);
    if (ai.block) { want = 0; ai.bt = (ai.bt || 0) + dt; if (ai.bt > 3 && Math.random() < dt * 0.5 && d2(PL.x, PL.z, car.x, car.z) < 900) A.horn(); } else ai.bt = 0;
  }
  if (ai.wait > 0) { ai.wait -= dt; want = Math.min(want, 2); }
  const sp = car.speed;
  car.thr = want > sp + 0.5 ? 1 : want < sp - 1 ? -1 : 0;
  if (want === 0 && Math.abs(sp) < 1) { car.thr = 0; car.vx *= 0.9; car.vz *= 0.9; }
  // atascado: marcha atrás breve
  if (ai.chase) {
    ai.stuck = Math.abs(sp) < 1.5 && car.thr > 0 ? (ai.stuck || 0) + dt : 0;
    if (ai.stuck > 1.2) ai.rev = 1.2;
    if (ai.rev > 0) { ai.rev -= dt; car.thr = -1; car.steer = -car.steer; }
  }
}
function spawnTraffic(px, pz, type, near, minD) {
  for (let tries = 0; tries < 20; tries++) {
    const k = randi(0, NB), l = randi(0, NB), a = node(k, l), b = nextNode(null, a), lane = pick([2.2, 5.8]);
    const p = laneP(a, b, lane, 0), t = rand(0.25, 0.75), x = lerp(p.s.x, p.e.x, t), z = lerp(p.s.z, p.e.z, t);
    const d = Math.hypot(x - px, z - pz);
    if (minD !== undefined ? (d < minD || d > 200) : near ? (d < 60 || d > 140) : (d < 110 || d > 240)) continue;
    if (CARSL.some(c => d2(c.x, c.z, x, z) < 100)) continue;
    const car = new Car(type || pick(['sedan', 'sedan', 'sedan', 'suv', 'suv', 'taxi', 'sport', 'van']), x, z, Math.atan2(b.x - a.x, b.z - a.z));
    car.driver = 'ai'; car.ai = { lane, speed: rand(9, 13) }; setRoute(car, a, b); car.ai.phase = 1;
    car.vx = Math.sin(car.h) * 8; car.vz = Math.cos(car.h) * 8;
    CARSL.push(car); return car;
  }
  return null;
}
function spawnPed(px, pz, minD = 45) {
  for (let tries = 0; tries < 15; tries++) {
    const i = randi(0, NB - 1), j = randi(0, NB - 1), sx = pick([-1, 1]), sz = pick([-1, 1]);
    const along = Math.random() < 0.5, x = blockC(i) + (along ? rand(-29, 29) : sx * 29.5), z = blockC(j) + (along ? sz * 29.5 : rand(-29, 29));
    const d = Math.hypot(x - px, z - pz); if (d < minD || d > 130) continue;
    const p = new Ped(x, z); PEDS.push(p); return p;
  }
}
