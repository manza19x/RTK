// Puerto Coral — armas, efectos, policía y objetos
'use strict';
const PEDS = [], CARSL = [], PICK = [];
const WEAP = {
  fist: { name: 'Puños', rate: 0.45, dmg: 14, range: 1.9 },
  pistol: { name: 'Pistola', rate: 0.26, dmg: 30, range: 110, spread: 0.008 },
  smg: { name: 'Subfusil', rate: 0.085, dmg: 17, range: 80, spread: 0.028, auto: true }
};

// ---------- Partículas ----------
const FX = { pool: [], live: [], tr: [] };
let flash, camShake = 0;
function initFx() {
  const soft = tex(cvs(64, 64, g => { const r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(0.4, 'rgba(255,255,255,.6)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); }));
  for (let i = 0; i < 160; i++) {
    const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: soft, transparent: true, depthWrite: false, fog: true }));
    s.visible = false; S.add(s); FX.pool.push(s);
  }
  for (let i = 0; i < 24; i++) {
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, 0, 0, 1], 3));
    const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: 0xffe9a8, transparent: true, opacity: 0 })); l.frustumCulled = false; l.visible = false; S.add(l); FX.tr.push({ l, t: 0 });
  }
  flash = new THREE.PointLight(0xffb060, 0, 14, 2); S.add(flash);
}
const FXT = {
  smoke: { c: 0x555555, add: false, life: [1.6, 2.6], s0: 0.8, s1: 3.5, v: [0.6, 1.8, 0.6], a: 0.5 },
  fire: { c: 0xff7a20, add: true, life: [0.4, 0.8], s0: 1.4, s1: 0.4, v: [0.5, 2.5, 0.5], a: 0.9 },
  blood: { c: 0x7a0000, add: false, life: [0.3, 0.6], s0: 0.25, s1: 0.5, v: [1.5, 1.5, 1.5], a: 0.9, g: -6 },
  spark: { c: 0xffd27a, add: true, life: [0.12, 0.25], s0: 0.25, s1: 0.05, v: [3, 3, 3], a: 1 },
  dust: { c: 0xb0a890, add: false, life: [0.4, 0.8], s0: 0.3, s1: 1.2, v: [0.6, 0.5, 0.6], a: 0.4 },
  muzzle: { c: 0xffc070, add: true, life: [0.05, 0.07], s0: 0.6, s1: 0.2, v: [0, 0, 0], a: 1 }
};
function spawnFx(type, x, y, z, n) {
  if (type === 'boom') {
    for (let i = 0; i < 22; i++) spawnFx('fire', x + rand(-2, 2), y + rand(0, 2), z + rand(-2, 2), 1);
    for (let i = 0; i < 14; i++) spawnFx('smoke', x + rand(-2, 2), y + rand(0, 3), z + rand(-2, 2), 1);
    flash.position.set(x, y + 2, z); flash.intensity = 12; flash.distance = 40; FX.flashT = 0.35; return;
  }
  const T = FXT[type];
  for (let i = 0; i < n; i++) {
    const s = FX.pool.find(p => !p.visible); if (!s) return;
    s.visible = true; s.position.set(x, y, z); s.material.color.setHex(T.c); s.material.blending = T.add ? THREE.AdditiveBlending : THREE.NormalBlending;
    const life = rand(T.life[0], T.life[1]);
    FX.live.push({ s, T, t: life, life, vx: rand(-T.v[0], T.v[0]), vy: rand(0.2, 1) * T.v[1], vz: rand(-T.v[2], T.v[2]) });
  }
}
function tracer(ax, ay, az, bx, by, bz) {
  const t = FX.tr.find(o => o.t <= 0) || FX.tr[0];
  const p = t.l.geometry.attributes.position; p.setXYZ(0, ax, ay, az); p.setXYZ(1, bx, by, bz); p.needsUpdate = true;
  t.t = 0.07; t.l.visible = true; t.l.material.opacity = 0.8;
}
function updateFx(dt) {
  for (let i = FX.live.length - 1; i >= 0; i--) {
    const p = FX.live[i]; p.t -= dt;
    if (p.t <= 0) { p.s.visible = false; FX.live.splice(i, 1); continue; }
    const k = 1 - p.t / p.life;
    p.vy += (p.T.g || 0) * dt;
    p.s.position.x += p.vx * dt; p.s.position.y += p.vy * dt; p.s.position.z += p.vz * dt;
    const sc = lerp(p.T.s0, p.T.s1, k); p.s.scale.set(sc, sc, sc); p.s.material.opacity = p.T.a * (1 - k);
  }
  for (const t of FX.tr) if (t.t > 0) { t.t -= dt; t.l.material.opacity = Math.max(0, t.t / 0.07) * 0.8; if (t.t <= 0) t.l.visible = false; }
  if (FX.flashT > 0) { FX.flashT -= dt; flash.intensity = Math.max(0, FX.flashT) * 30; } else flash.intensity = 0;
}
function shake(n) { camShake = Math.min(1.5, camShake + n); }
function feed(txt, col) { const d = document.createElement('div'); d.textContent = txt; if (col) d.style.color = col; $('feed').prepend(d); setTimeout(() => d.remove(), 3000); }

// ---------- Disparos del jugador ----------
function rayPed(ox, oy, oz, dx, dy, dz, p) {
  // rayo contra un cilindro vertical (r 0.42) de 1.85 m
  const fx = p.x - ox, fz = p.z - oz, a = dx * dx + dz * dz; if (a < 1e-6) return Infinity;
  const t = (fx * dx + fz * dz) / a; if (t < 0) return Infinity;
  const cx = ox + dx * t - p.x, cz = oz + dz * t - p.z; if (cx * cx + cz * cz > 0.42 * 0.42) return Infinity;
  const y = oy + dy * t, py = p.dead ? p.y : p.y; const top = p.dead ? 0.5 : 1.85;
  return (y > py - 0.05 && y < py + top) ? t : Infinity;
}
function rayCar(ox, oy, oz, dx, dy, dz, c) {
  const fx = Math.sin(c.h), fz = Math.cos(c.h), lx = ox - c.x, lz = oz - c.z;
  const o = [lx * -fz + lz * fx, oy - c.y, lx * fx + lz * fz], d = [dx * -fz + dz * fx, dy, dx * fx + dz * fz];
  const bmin = [-c.c.W / 2, 0.2, -c.c.L / 2], bmax = [c.c.W / 2, c.c.H, c.c.L / 2];
  let t0 = 0, t1 = Infinity;
  for (let i = 0; i < 3; i++) {
    if (Math.abs(d[i]) < 1e-9) { if (o[i] < bmin[i] || o[i] > bmax[i]) return Infinity; continue; }
    let a = (bmin[i] - o[i]) / d[i], b = (bmax[i] - o[i]) / d[i]; if (a > b) [a, b] = [b, a];
    t0 = Math.max(t0, a); t1 = Math.min(t1, b); if (t0 > t1) return Infinity;
  }
  return t0;
}
function aimTarget() {
  // en táctil apuntamos al enemigo más cercano frente a la cámara
  const f = new THREE.Vector3(); CAM.getWorldDirection(f);
  let best = null, bs = 0;
  for (const p of PEDS) {
    if (p.dead || p.role === 'npc') continue;
    const dx = p.x - PL.x, dz = p.z - PL.z, d = Math.hypot(dx, dz); if (d > 45 || d < 0.5) continue;
    const dot = (dx * f.x + dz * f.z) / (d * Math.hypot(f.x, f.z)); if (dot < 0.8) continue;
    const sc = dot * 2 - d / 45 + (p.role !== 'civ' ? 2 : 0);
    if (sc > bs && p.canSee(PL.x, PL.z)) { bs = sc; best = p; }
  }
  return best;
}
let fireCd = 0;
function playerShoot(dt) {
  fireCd -= dt;
  const w = WEAP[G.weapon];
  if (!I.fire || fireCd > 0 || PL.dead) return;
  if (!w.auto && G.weapon !== 'fist') I.fire = G.touch ? I.fire : false;
  fireCd = w.rate;
  if (G.weapon === 'fist') { PL.punch = 0.25; A.punch();
    for (const p of PEDS) if (!p.dead && p.role !== 'npc' && Math.hypot(p.x - PL.x, p.z - PL.z) < w.range) {
      const l = Math.atan2(p.x - PL.x, p.z - PL.z); if (Math.abs(wrapA(l - PL.h)) < 0.9) { p.hurt(w.dmg, PL); A.hit(); if (p.role === 'civ') crime(1, 'golpe'); break; }
    }
    return; }
  if (G.ammo[G.weapon] <= 0) { G.weapon = 'fist'; feed('Sin munición'); return; }
  G.ammo[G.weapon]--;
  const gun = PL.gunPos();
  let o = CAM.position.clone(), d = new THREE.Vector3(); CAM.getWorldDirection(d);
  if (G.touch) { const t = aimTarget(); if (t) { o = gun.clone(); d.set(t.x - gun.x, t.y + 1.3 - gun.y, t.z - gun.z).normalize(); } }
  d.x += rand(-w.spread, w.spread); d.y += rand(-w.spread, w.spread); d.z += rand(-w.spread, w.spread); d.normalize();
  const skip = o.distanceTo(gun) * 0.9;
  let best = rayWall(o.x, o.y, o.z, d.x, d.y, d.z, w.range), hit = null;
  if (d.y < -0.001) { const tg = (o.y - 0.05) / -d.y; if (tg < best) best = tg; }
  for (const p of PEDS) { if (p.role === 'npc') continue; const t = rayPed(o.x, o.y, o.z, d.x, d.y, d.z, p); if (t > skip && t < best) { best = t; hit = p; } }
  for (const c of CARSL) { if (c === PL.inCar) continue; const t = rayCar(o.x, o.y, o.z, d.x, d.y, d.z, c); if (t > skip && t < best) { best = t; hit = c; } }
  const hx = o.x + d.x * best, hy = o.y + d.y * best, hz = o.z + d.z * best;
  tracer(gun.x, gun.y, gun.z, hx, hy, hz); spawnFx('muzzle', gun.x, gun.y, gun.z, 1);
  flash.position.copy(gun); FX.flashT = 0.06; flash.distance = 14;
  A.shot(0, G.weapon === 'pistol'); shake(0.05);
  if (hit instanceof Ped) { const head = hy > hit.y + 1.55; hit.hurt(w.dmg * (head ? 2.5 : 1), PL); $('cross').classList.add('hit'); setTimeout(() => $('cross').classList.remove('hit'), 120); }
  else if (hit instanceof Car) { hit.damage(w.dmg * 0.35); spawnFx('spark', hx, hy, hz, 4); if (hit.type === 'police') crime(2, 'policía', true); if (hit.driver === 'ai' && hit.ai && !hit.ai.chase) hit.ai.speed = 22; }
  else spawnFx(best < w.range ? 'dust' : 'spark', hx, hy, hz, 3);
  // los civiles cercanos huyen y alguien llama a la policía
  let wit = false;
  for (const p of PEDS) if (p.role === 'civ' && !p.dead && d2(p.x, p.z, PL.x, PL.z) < 1600) { p.scare(PL.x, PL.z); wit = true; }
  if (wit && !STORY.noHeat) crime(1, 'disparos', true);
}
function enemyShoot(e, tx, tz, dist) {
  const gx = e.x + Math.sin(e.h) * 0.4 + Math.cos(e.h) * 0.3, gz = e.z + Math.cos(e.h) * 0.4 - Math.sin(e.h) * 0.3, gy = e.y + 1.45;
  let p = e.acc * clamp(1.15 - dist / 55, 0.12, 1) * (PL.inCar ? 0.6 : 1) * (PL.speed > 4 ? 0.6 : 1) * (G.diff || 1);
  const hit = Math.random() < p;
  const ty = PL.inCar ? PL.inCar.y + 1 : PL.y + 1.3;
  tracer(gx, gy, gz, tx + (hit ? 0 : rand(-2, 2)), ty + (hit ? 0 : rand(-1, 1.5)), tz + (hit ? 0 : rand(-2, 2)));
  A.shot(dist, e.weapon === 'pistol');
  if (hit) {
    if (PL.inCar) { PL.inCar.damage(e.dmg * 0.7); if (Math.random() < 0.35) hurtPlayer(e.dmg * 0.5); }
    else hurtPlayer(e.dmg);
  }
}
function explosionDamage(x, z, r, src) {
  for (const p of PEDS) { const d = Math.hypot(p.x - x, p.z - z); if (d < r && !p.dead) p.hurt(200 * (1 - d / r) + 30, src && src.driver === PL ? PL : null); }
  for (const c of CARSL) { if (c === src || c.dead) continue; const d = Math.hypot(c.x - x, c.z - z); if (d < r) { c.damage(90 * (1 - d / r)); const k = (1 - d / r) * 8 / (d || 1); c.vx += (c.x - x) * k; c.vz += (c.z - z) * k; } }
  const dp = Math.hypot(PL.x - x, PL.z - z); if (dp < r && !(PL.inCar === src)) hurtPlayer(120 * (1 - dp / r));
  if (PL.inCar === src) hurtPlayer(500);
}

// ---------- Nivel de búsqueda y policía ----------
function crime(n, why, atLeast) {
  if (STORY.noHeat) return;
  const before = G.wanted;
  G.wanted = Math.min(5, atLeast ? Math.max(G.wanted, n) : G.wanted + n);
  if (G.wanted > before) G.lastSeen = G.t;
}
function addWanted(n, atLeast) { crime(n, '', atLeast); }
function onKill(p) {
  if (p.role === 'civ') { crime(G.wanted < 2 ? 1 : 0, 'asesinato'); if (Math.random() < 0.4) dropCash(p.x, p.z, randi(1, 6) * 10); }
  if (p.role === 'cop') crime(Math.max(G.wanted + 1, 3), 'policía', true);
  if (p.role === 'enemy') { feed(p.name ? p.name + ' eliminado' : 'Enemigo eliminado', '#ff8f8f'); if (Math.random() < 0.6) dropCash(p.x, p.z, randi(2, 8) * 25); if (Math.random() < 0.5) addPickup('ammo', p.x + 0.8, p.z, 0); }
}
function policeTarget() { return PL.inCar ? PL.inCar : PL; }
function spawnPolice() {
  const t = policeTarget(), car = spawnTraffic(t.x, t.z, 'police', true);
  if (!car) return;
  car.siren = true; car.ai.speed = 24 + G.wanted * 2; car.ai.useRoad = true; car.cops = true;
  car.ai.pickNext = c => {
    const b = c.ai.b, tt = policeTarget(); let best = null, bd = Infinity;
    for (const [a, bb] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k = b.k + a, l = b.l + bb; if (k < 0 || l < 0 || k > NB || l > NB) continue; const n = node(k, l); const d = d2(n.x, n.z, tt.x, tt.z) * (c.ai.a && n === c.ai.a ? 3 : 1) * rand(0.8, 1.2); if (d < bd) { bd = d; best = n; } }
    return best;
  };
  car.ai.chase = c => { const tt = policeTarget(), d = Math.hypot(tt.x - c.x, tt.z - c.z); return d < 40 ? { x: tt.x, z: tt.z } : null; };
}
function updatePolice(dt) {
  const t = policeTarget();
  const units = CARSL.filter(c => c.type === 'police' && c.siren && !c.dead), cops = PEDS.filter(p => p.role === 'cop' && !p.dead);
  if (G.wanted > 0) {
    const want = Math.min(5, G.wanted + (G.wanted > 2 ? 1 : 0));
    if (units.length < want && Math.random() < dt * 0.8) spawnPolice();
    // salen del coche cuando están cerca
    for (const c of units) {
      const d = Math.hypot(t.x - c.x, t.z - c.z);
      if (c.driver === 'ai' && d < 16 && Math.abs(c.speed) < 6 && (!PL.inCar || Math.abs(PL.inCar.speed) < 4)) {
        c.driver = null; c.thr = 0; c.hb = true;
        for (const s of [-1, 1]) { const p = new Ped(c.x + Math.cos(c.h) * 1.6 * s, c.z - Math.sin(c.h) * 1.6 * s, { role: 'cop', state: 'attack', hp: 70, weapon: G.wanted >= 4 ? 'smg' : 'pistol', shirt: '#1d2b4f', pants: '#1d2b4f', acc: 0.25 + G.wanted * 0.05, dmg: 6 }); PEDS.push(p); }
      }
    }
    let seen = false;
    for (const c of units) if (d2(c.x, c.z, t.x, t.z) < 4900) seen = true;
    for (const p of cops) if (d2(p.x, p.z, t.x, t.z) < 3600 && p.canSee(t.x, t.z)) seen = true;
    if (seen) G.lastSeen = G.t;
    if (G.t - G.lastSeen > 7 + G.wanted * 2.5) { G.wanted = 0; feed('Has perdido a la policía', '#9fd0ff'); }
  } else {
    for (const c of units) { c.siren = false; c.ai.chase = null; c.ai.pickNext = null; c.ai.speed = 11; if (!c.driver) c.driver = null; }
    for (const p of cops) { p.role = 'civ'; p.state = 'walk'; p.aiming = false; p.bi = clamp(Math.floor((p.x - ORG) / CELL), 0, NB - 1); p.bj = clamp(Math.floor((p.z - ORG) / CELL), 0, NB - 1); }
  }
}

// ---------- Objetos recogibles ----------
const PKG = {};
function addPickup(type, x, z, v, persist) {
  if (!PKG.cash) {
    PKG.cash = [new THREE.BoxGeometry(0.5, 0.22, 0.28), new THREE.MeshStandardMaterial({ color: 0x2fbf4f, emissive: 0x1a8f30, emissiveIntensity: 0.8 })];
    PKG.health = [new THREE.BoxGeometry(0.5, 0.5, 0.5), new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xff3030, emissiveIntensity: 0.7 })];
    PKG.armor = [new THREE.BoxGeometry(0.55, 0.6, 0.2), new THREE.MeshStandardMaterial({ color: 0x2060ff, emissive: 0x2050ff, emissiveIntensity: 0.7 })];
    PKG.ammo = [new THREE.BoxGeometry(0.45, 0.3, 0.3), new THREE.MeshStandardMaterial({ color: 0x5a5030, emissive: 0xffc24b, emissiveIntensity: 0.5 })];
    PKG.case = [new THREE.BoxGeometry(0.6, 0.45, 0.15), new THREE.MeshStandardMaterial({ color: 0x3a2a1a, emissive: 0xffd700, emissiveIntensity: 0.5, metalness: 0.4, roughness: 0.3 })];
  }
  const m = new THREE.Mesh(PKG[type][0], PKG[type][1]); m.castShadow = true;
  const y = groundY(x, z); m.position.set(x, y + 0.6, z); S.add(m);
  const p = { type, x, z, y, v, m, persist }; PICK.push(p); return p;
}
function dropCash(x, z, v) { addPickup('cash', x, z, v); }
function updatePickups(dt) {
  for (let i = PICK.length - 1; i >= 0; i--) {
    const p = PICK[i]; p.m.rotation.y += dt * 2; p.m.position.y = p.y + 0.6 + Math.sin(G.t * 3 + i) * 0.12;
    if (PL.dead) continue;
    if (d2(p.x, p.z, PL.x, PL.z) < (PL.inCar ? 9 : 2.2)) {
      if (p.type === 'case') { if (PL.inCar) continue; }
      if (p.type === 'health') { if (PL.hp >= 100) continue; PL.hp = 100; feed('+ Salud', '#ff9a9a'); }
      if (p.type === 'armor') { PL.armor = 100; feed('+ Chaleco', '#9fc4ff'); }
      if (p.type === 'ammo') { if (G.weapons.smg) G.ammo.smg += 40; if (G.weapons.pistol) G.ammo.pistol += 24; feed('+ Munición', '#ffd27a'); }
      if (p.type === 'cash') { G.money += p.v; feed('+$' + p.v, '#7dff9a'); }
      if (p.type === 'case') STORY.flag.case = true;
      A.pickup(); S.remove(p.m); PICK.splice(i, 1);
      if (p.persist) setTimeout(() => addPickup(p.type, p.x, p.z, p.v, true), 60000);
    }
  }
}
