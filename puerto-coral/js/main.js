// Puerto Coral — jugador, cámara, HUD y bucle principal
'use strict';
const PL = {
  x: 0, z: 0, y: 0, vx: 0, vz: 0, vy: 0, h: 0, yaw: 0, pitch: 0.22, hp: 100, armor: 0, inCar: null, dead: false, deadT: 0, speed: 0, ground: true, punch: 0, lastLook: -9,
  gunPos() {
    if (this.inCar) { const c = this.inCar; return new THREE.Vector3(c.x + Math.sin(c.h) * 0.4, c.y + 1.35, c.z + Math.cos(c.h) * 0.4); }
    return this.m.ra.localToWorld(new THREE.Vector3(0, -0.62, 0.3));
  }
};
let headlight, spawnT = 0, hudT = 0, saveT = 0;
const hudC = {};
const setH = (id, v, prop = 'innerHTML') => { if (hudC[id + prop] !== v) { hudC[id + prop] = v; $(id)[prop] = v; } };

function placePlayer(p, h = 0) {
  PL.x = p[0]; PL.z = p[1]; PL.y = groundY(p[0], p[1]); PL.h = h; PL.yaw = h; PL.vx = PL.vz = PL.vy = 0;
  PL.m.g.position.set(PL.x, PL.y, PL.z);
}
function hurtPlayer(n) {
  if (PL.dead || G.god) return;
  const ab = Math.min(PL.armor, n * 0.7); PL.armor -= ab; PL.hp -= n - ab; PL.hurtT = G.t;
  $('dmg').style.boxShadow = 'inset 0 0 140px rgba(255,0,0,.55)'; setTimeout(() => $('dmg').style.boxShadow = '', 160);
  if (PL.hp <= 0) playerDie();
}
function playerDie() {
  PL.dead = true; PL.deadT = 0; PL.hp = 0;
  if (PL.inCar) { const c = PL.inCar; c.driver = null; PL.inCar = null; PL.x = c.x + Math.cos(c.h) * 1.8; PL.z = c.z - Math.sin(c.h) * 1.8; PL.m.g.visible = true; }
  const wasM = STORY.idx >= 0; if (wasM) failMission('Has caído');
  A.fail(); banner('HAS CAÍDO', wasM ? 'Misión fallida · despiertas en el hospital' : 'Despiertas en el hospital', 4);
}
function clearPolice() {
  G.wanted = 0;
  for (const c of CARSL) if (c.type === 'police' && c !== PL.inCar && !c.keep) c.remove();
  for (const p of PEDS) if (p.role === 'cop') p.remove();
  for (let i = CARSL.length - 1; i >= 0; i--) if (CARSL[i].gone) CARSL.splice(i, 1);
  for (let i = PEDS.length - 1; i >= 0; i--) if (PEDS[i].gone) PEDS.splice(i, 1);
}
function respawn() {
  clearPolice();
  const lose = Math.min(500, Math.floor(G.money * 0.1)); G.money -= lose;
  PL.dead = false; PL.hp = 100; PL.armor = 0; PL.m.g.rotation.x = 0; PL.m.g.visible = true;
  placePlayer(LOC.hospital, Math.PI); G.hour = (G.hour + 2) % 24;
  if (lose) feed('Factura del hospital: -$' + lose, '#ff9a9a');
}

// ---------- Coches: subir y bajar ----------
function nearestCar(r) {
  let best = null, bd = r;
  for (const c of CARSL) { if (c.dead) continue; const l = c.local(PL.x, PL.z); const d = Math.max(Math.abs(l.s) - c.c.W / 2, Math.abs(l.f) - c.c.L / 2, 0); if (d < bd) { bd = d; best = c; } }
  return best;
}
function enterCar(c) {
  if (c.driver === 'ai') {
    const lx = Math.cos(c.h), lz = -Math.sin(c.h);
    if (c.type === 'police') { const p = new Ped(c.x + lx * 1.8, c.z + lz * 1.8, { role: 'cop', state: 'attack', hp: 70, weapon: 'pistol', shirt: '#1d2b4f', pants: '#1d2b4f' }); PEDS.push(p); crime(2, 'robo', true); }
    else { const p = new Ped(c.x + lx * 1.8, c.z + lz * 1.8); p.scare(PL.x, PL.z); PEDS.push(p); if (Math.random() < 0.35) crime(1, 'robo', true); }
  }
  c.driver = PL; c.ai = null; c.siren = false; c.hb = false; PL.inCar = c; PL.m.g.visible = false;
  feed(c.type === 'police' ? 'Coche patrulla robado' : 'Coche: ' + ({ sedan: 'Sedán', sport: 'Deportivo', suv: 'Todoterreno', van: 'Furgoneta', taxi: 'Taxi', police: 'Patrulla' })[c.type]);
}
function exitCar() {
  const c = PL.inCar;
  const fast = Math.abs(c.speed) > 12;
  for (const s of [1, -1]) {
    const p = { x: c.x + Math.cos(c.h) * 1.9 * s, z: c.z - Math.sin(c.h) * 1.9 * s };
    pushOut(p, 0.35, 0.5);
    if (walkable(p.x, p.z)) { PL.x = p.x; PL.z = p.z; break; }
  }
  c.driver = null; c.thr = 0; c.hb = true; c.steer = 0; c.boost = false;
  PL.inCar = null; PL.m.g.visible = true; PL.y = groundY(PL.x, PL.z); PL.h = c.h; PL.vx = PL.vz = 0;
  if (fast) { hurtPlayer(Math.min(30, Math.abs(c.speed))); feed('¡Te tiras del coche en marcha!'); }
}
function carPedHits() {
  for (const c of CARSL) {
    const sp = Math.abs(c.speed); if (sp < 3) continue;
    const hit = (x, z) => { const l = c.local(x, z); return Math.abs(l.s) < c.c.W / 2 + 0.3 && Math.abs(l.f) < c.c.L / 2 + 0.3 && l.f * Math.sign(c.speed) > -c.c.L / 2; };
    for (const p of PEDS) {
      if (p.dead || p.role === 'npc' || d2(p.x, p.z, c.x, c.z) > 16) continue;
      if (hit(p.x, p.z)) {
        if (sp > 6) { p.hurt(sp * 7, c.driver === PL ? PL : null); spawnFx('blood', p.x, p.y + 1, p.z, 8); if (c.driver === PL) { shake(0.15); A.crash(8); } }
        const l = c.local(p.x, p.z), sgn = l.s >= 0 ? 1 : -1; p.x += -Math.cos(c.h) * sgn * 0.6; p.z += Math.sin(c.h) * sgn * 0.6;
      }
    }
    if (!PL.inCar && !PL.dead && c !== PL.inCar && d2(PL.x, PL.z, c.x, c.z) < 16 && hit(PL.x, PL.z)) {
      if (sp > 5) hurtPlayer(sp * 2.5);
      const l = c.local(PL.x, PL.z), sgn = l.s >= 0 ? 1 : -1; PL.x += -Math.cos(c.h) * sgn * 0.8; PL.z += Math.sin(c.h) * sgn * 0.8;
    }
  }
}

// ---------- Jugador ----------
function weaponCycle(d) {
  const list = ['fist', 'pistol', 'smg'].filter(w => G.weapons[w]);
  let i = list.indexOf(G.weapon); i = (i + d + list.length) % list.length; G.weapon = list[i];
}
function handleInput() {
  if (took('Escape') || took('KeyP')) { pause(true); return; }
  if (took('Digit1')) G.weapon = 'fist';
  if (took('Digit2') && G.weapons.pistol) G.weapon = 'pistol';
  if (took('Digit3') && G.weapons.smg) G.weapon = 'smg';
  if (I.wheel) { weaponCycle(I.wheel); I.wheel = 0; }
  if (took('KeyH') && PL.inCar) A.horn();
  if ((took('KeyF') || took('KeyE')) && !PL.dead) {
    if (PL.inCar) exitCar();
    else { const c = nearestCar(1.8); if (c) enterCar(c); }
  }
}
function updatePlayer(dt) {
  if (PL.dead) {
    PL.deadT += dt; PL.m.g.rotation.x = -Math.PI / 2 * Math.min(1, PL.deadT * 2.5); PL.m.g.position.y = PL.y + 0.15 * Math.min(1, PL.deadT * 2.5);
    if (PL.deadT > 4) respawn();
    return;
  }
  if (PL.hp < 60 && G.t - (PL.hurtT || 0) > 6) PL.hp = Math.min(60, PL.hp + dt * 4);
  const kb = (a, b) => (K[a] || K[b] ? 1 : 0);
  if (PL.inCar) {
    const c = PL.inCar;
    c.thr = clamp(kb('KeyW', 'ArrowUp') - kb('KeyS', 'ArrowDown') - I.jy * 1.2, -1, 1);
    const st = clamp(kb('KeyA', 'ArrowLeft') - kb('KeyD', 'ArrowRight') - I.jx * 1.2, -1, 1);
    c.steer += clamp(st - c.steer, -dt * 4, dt * 4);
    c.hb = !!(K.Space || I.jump); c.boost = !!(K.ShiftLeft || K.ShiftRight || I.sprint);
    PL.x = c.x; PL.z = c.z; PL.y = c.y; PL.speed = Math.abs(c.speed); PL.h = c.h;
    PL.m.g.position.set(c.x, c.y, c.z);
    return;
  }
  const fwd = clamp(kb('KeyW', 'ArrowUp') - kb('KeyS', 'ArrowDown') - I.jy, -1, 1), str = clamp(kb('KeyD', 'ArrowRight') - kb('KeyA', 'ArrowLeft') + I.jx, -1, 1);
  const fx = Math.sin(PL.yaw), fz = Math.cos(PL.yaw), rx = -fz, rz = fx;
  let dx = fx * fwd + rx * str, dz = fz * fwd + rz * str; const len = Math.hypot(dx, dz); if (len > 1) { dx /= len; dz /= len; }
  const armed = G.weapon !== 'fist', aim = armed && (I.fire || I.aim || fireCd > -0.8);
  const sprint = K.ShiftLeft || K.ShiftRight || I.sprint;
  const sp = (sprint && !aim ? 7.4 : 4.4) * (aim ? 0.65 : 1);
  PL.vx = lerp(PL.vx, dx * sp, Math.min(1, dt * 10)); PL.vz = lerp(PL.vz, dz * sp, Math.min(1, dt * 10));
  if (aim) PL.h += wrapA(PL.yaw - PL.h) * Math.min(1, dt * 14);
  else if (len > 0.1) PL.h += wrapA(Math.atan2(dx, dz) - PL.h) * Math.min(1, dt * 10);
  if (took('Space') && PL.ground) { PL.vy = 5.2; PL.ground = false; }
  const ox = PL.x, oz = PL.z;
  PL.x += PL.vx * dt; PL.z += PL.vz * dt;
  const p = { x: PL.x, z: PL.z }; pushOut(p, 0.35, PL.y); bound(p, ox, oz); PL.x = p.x; PL.z = p.z;
  PL.vy -= 16 * dt; PL.y += PL.vy * dt;
  const gy = groundY(PL.x, PL.z); if (PL.y <= gy) { PL.y = gy; PL.vy = 0; PL.ground = true; }
  PL.speed = Math.hypot(PL.x - ox, PL.z - oz) / dt;
  animHuman(PL.m, dt, PL.speed, aim);
  if (PL.punch > 0) { PL.punch -= dt; PL.m.ra.rotation.x = -1.6 * Math.sin(PL.punch / 0.25 * Math.PI); }
  PL.m.g.position.set(PL.x, PL.y, PL.z); PL.m.g.rotation.y = PL.h;
}

// ---------- Cámara ----------
const camPos = new THREE.Vector3(), camTgt = new THREE.Vector3();
function updateCamera(dt) {
  const sens = G.touch ? 0.005 : 0.0024;
  if (I.mx || I.my) PL.lastLook = G.t;
  PL.yaw -= I.mx * sens; PL.pitch = clamp(PL.pitch + I.my * sens, -0.45, 1.15); I.mx = I.my = 0;
  if (K.KeyQ) { PL.yaw += 2.2 * dt; PL.lastLook = G.t; } if (K.KeyE && !PL.inCar) { PL.yaw -= 2.2 * dt; PL.lastLook = G.t; }
  const c = PL.inCar, aim = !c && G.weapon !== 'fist' && (I.fire || I.aim);
  let dist, tx, ty, tz, fov = 62;
  if (c) {
    if (G.t - PL.lastLook > 1.4) {
      const back = c.speed < -2 ? c.h + Math.PI : c.h;
      PL.yaw += wrapA(back - PL.yaw) * Math.min(1, dt * 2.5);
      PL.pitch += (0.2 - PL.pitch) * Math.min(1, dt * 2);
    }
    dist = 6.8 + clamp(Math.abs(c.speed) * 0.05, 0, 2.5) + (c.type === 'van' ? 1.5 : 0); tx = c.x; ty = c.y + 1.4; tz = c.z;
    fov = 62 + clamp(Math.abs(c.speed) * 0.35, 0, 16);
  } else {
    dist = aim ? 2.7 : 4.3; const sh = aim ? 0.6 : 0.35;
    tx = PL.x - Math.cos(PL.yaw) * sh; ty = PL.y + 1.62; tz = PL.z + Math.sin(PL.yaw) * sh;
    if (PL.dead) { dist = 7; ty = PL.y + 1; }
    fov = aim ? 52 : 62;
  }
  const cp = Math.cos(PL.pitch), dx = Math.sin(PL.yaw) * cp, dy = -Math.sin(PL.pitch), dz = Math.cos(PL.yaw) * cp;
  const wall = rayWall(tx, ty, tz, -dx, -dy, -dz, dist + 0.3); dist = Math.max(0.6, Math.min(dist, wall - 0.35));
  camTgt.set(tx, ty, tz);
  camPos.set(tx - dx * dist, Math.max(ty - dy * dist, groundY(tx, tz) + 0.35), tz - dz * dist);
  if (c) CAM.position.lerp(camPos, Math.min(1, dt * 12)); else CAM.position.copy(camPos);
  if (camShake > 0.001) { CAM.position.x += rand(-1, 1) * camShake * 0.3; CAM.position.y += rand(-1, 1) * camShake * 0.3; camShake *= Math.exp(-dt * 6); }
  CAM.lookAt(camTgt.x + dx * 10, camTgt.y + dy * 10, camTgt.z + dz * 10);
  if (Math.abs(CAM.fov - fov) > 0.1) { CAM.fov += (fov - CAM.fov) * Math.min(1, dt * 6); CAM.updateProjectionMatrix(); }
}

// ---------- Población del mundo ----------
function manageSpawns() {
  const cw = G.quality ? 22 : 13, pw = G.quality ? 30 : 16;
  for (let i = CARSL.length - 1; i >= 0; i--) {
    const c = CARSL[i]; if (c === PL.inCar || c.keep) continue;
    const d = Math.hypot(c.x - PL.x, c.z - PL.z);
    if (d > 300 || (c.dead && d > 110) || (c.driver !== 'ai' && d > 220) || (c.type === 'police' && G.wanted === 0 && d > 160)) { c.remove(); CARSL.splice(i, 1); }
  }
  for (let i = PEDS.length - 1; i >= 0; i--) {
    const p = PEDS[i]; if (p.keep && !p.gone) continue;
    const d = Math.hypot(p.x - PL.x, p.z - PL.z);
    if (p.gone || d > 190 || (p.dead && p.deadT > 30 && d > 25)) { if (!p.gone) p.remove(); PEDS.splice(i, 1); }
  }
  if (CARSL.filter(c => c.driver === 'ai' && !c.siren).length < cw) spawnTraffic(PL.x, PL.z);
  if (PEDS.filter(p => p.role === 'civ' && !p.dead).length < pw) spawnPed(PL.x, PL.z);
}

// ---------- HUD y mapas ----------
function drawMap(ctx, W2, H2, cx, cz, zoom, rot, round) {
  ctx.save(); ctx.clearRect(0, 0, W2, H2);
  if (round) { ctx.beginPath(); ctx.arc(W2 / 2, H2 / 2, W2 / 2, 0, Math.PI * 2); ctx.clip(); }
  ctx.translate(W2 / 2, H2 / 2); ctx.rotate(rot); ctx.scale(zoom, zoom); ctx.translate(-cx - 450, -cz - 450);
  ctx.drawImage(W.map, 0, 0);
  ctx.restore();
  const cs = Math.cos(rot), sn = Math.sin(rot), R2 = W2 / 2;
  const to = (x, z, edge) => {
    let dx = (x - cx) * zoom, dz = (z - cz) * zoom; let sx = dx * cs - dz * sn, sy = dx * sn + dz * cs;
    const l = Math.hypot(sx, sy), lim = R2 - 10; if (l > lim) { if (!edge) return null; sx *= lim / l; sy *= lim / l; }
    return [R2 + sx, H2 / 2 + sy];
  };
  const dot = (x, z, col, r, edge) => { const p = to(x, z, edge); if (!p) return; ctx.beginPath(); ctx.arc(p[0], p[1], r, 0, 7); ctx.fillStyle = col; ctx.fill(); ctx.lineWidth = 2; ctx.strokeStyle = '#000'; ctx.stroke(); };
  for (const p of PICK) if (p.type !== 'cash' || d2(p.x, p.z, cx, cz) < 22500) dot(p.x, p.z, { cash: '#2fbf4f', health: '#ff6b8a', armor: '#4aa3ff', ammo: '#ffc24b', case: '#ffd700' }[p.type], 3, false);
  for (const c of CARSL) if (c.siren) dot(c.x, c.z, Math.sin(G.t * 10) > 0 ? '#3b7bff' : '#ff3b3b', 4, false);
  for (const p of PEDS) if (p.role === 'cop' && !p.dead) dot(p.x, p.z, '#6aa0ff', 3, false);
  for (const b of missionBlips()) dot(b.x, b.z, b.c, b.r, b.edge);
  // jugador
  const pp = to(PL.x, PL.z, true), ang = -(PL.inCar ? PL.inCar.h : PL.h) + rot;
  ctx.save(); ctx.translate(pp[0], pp[1]); ctx.rotate(ang + Math.PI);
  ctx.beginPath(); ctx.moveTo(0, -8); ctx.lineTo(6, 6); ctx.lineTo(0, 3); ctx.lineTo(-6, 6); ctx.closePath(); ctx.fillStyle = '#fff'; ctx.fill(); ctx.strokeStyle = '#000'; ctx.lineWidth = 1.5; ctx.stroke(); ctx.restore();
}
function hud(dt) {
  const mini = $('mini').getContext('2d'), zoom = PL.inCar ? 0.75 + 0.6 * (1 - clamp(Math.abs(PL.inCar.speed) / 40, 0, 1)) : 1.3;
  drawMap(mini, 240, 240, PL.x, PL.z, zoom * 0.9, -PL.yaw + Math.PI, true);
  if (bannerT > 0) { bannerT -= dt; if (bannerT <= 0) $('banner').classList.remove('on'); }
  hudT -= dt; if (hudT > 0) return; hudT = 0.1;
  const hh = Math.floor(G.hour), mm = Math.floor((G.hour % 1) * 60);
  setH('clock', String(hh).padStart(2, '0') + ':' + String(mm).padStart(2, '0'), 'textContent');
  setH('money', '$' + G.money.toLocaleString('es-ES'), 'textContent');
  setH('stars', `<b>${'★'.repeat(G.wanted)}</b>${'★'.repeat(5 - G.wanted)}`);
  $('stars').classList.toggle('flash', G.wanted > 0 && G.t - G.lastSeen > 2);
  const w = WEAP[G.weapon]; setH('wep', w.name + (G.weapon === 'fist' ? '' : ' · ' + G.ammo[G.weapon]), 'textContent');
  $('hp').firstElementChild.style.width = clamp(PL.hp, 0, 100) + '%'; $('ar').firstElementChild.style.width = clamp(PL.armor, 0, 100) + '%';
  $('ar').style.visibility = PL.armor > 0 ? 'visible' : 'hidden';
  const M = MISSIONS[STORY.idx];
  setH('obj', STORY.obj ? (M ? `<small>${M.name}</small>` : '') + STORY.obj : '');
  setH('timer', STORY.timer !== null && STORY.idx >= 0 ? Math.floor(STORY.timer / 60) + ':' + String(Math.max(0, Math.floor(STORY.timer % 60))).padStart(2, '0') : '', 'textContent');
  let hint = '';
  if (!PL.inCar && !PL.dead) { const c = nearestCar(1.8); if (c) hint = G.touch ? 'Toca COCHE para subir' : (c.driver === 'ai' ? 'Pulsa F para robar el coche' : 'Pulsa F para subir'); }
  setH('hint', hint, 'textContent');
  $('cross').style.display = PL.inCar || PL.dead ? 'none' : 'block';
}

// ---------- Pausa y menús ----------
function pause(on) {
  if (!G.started) return;
  G.paused = on; $('pause').classList.toggle('on', on);
  if (on) {
    try { if (document.exitPointerLock && document.pointerLockElement) document.exitPointerLock(); } catch (e) { }
    $('restart').textContent = STORY.idx >= 0 ? 'Reiniciar misión' : MISSIONS[G.mission] ? 'Ir a la siguiente misión' : 'Volver al taller';
    drawMap($('bigmap').getContext('2d'), 600, 600, 0, 0, 600 / 900, 0, false);
    for (const k in K) K[k] = false; I.fire = false;
  } else { lockPointer(); last = performance.now(); }
}
document.addEventListener('pointerlockchange', () => { if (!document.pointerLockElement && G.started && !G.paused && !G.touch && !G.noLock) pause(true); });
$('resume').onclick = () => { A.init(); pause(false); };
$('restart').onclick = () => {
  if (PL.dead) return;
  if (PL.inCar) { PL.inCar.driver = null; PL.inCar = null; PL.m.g.visible = true; }
  clearPolice();
  if (STORY.idx >= 0) { const i = STORY.idx; cleanupMission(); STORY.idx = -1; placePlayer(MISSIONS[i].at); startMission(i); }
  else if (MISSIONS[G.mission]) { const a = MISSIONS[G.mission].at; placePlayer([a[0] + 5, a[1] + (a[1] > 0 ? 5 : -5)]); }
  else placePlayer(LOC.garage);
  pause(false);
};
function startGame(cont) {
  A.init();
  const s = cont && store.get('pc-save');
  if (s) { G.mission = s.mission | 0; G.money = s.money | 0; G.weapons = Object.assign({ fist: true }, s.weapons); G.ammo = Object.assign({ pistol: 0, smg: 0 }, s.ammo); G.hour = +s.hour || 17; placePlayer(LOC.garage, Math.PI); }
  else { G.mission = 0; G.money = 0; G.weapons = { fist: true }; G.ammo = { pistol: 0, smg: 0 }; G.hour = 17.1; placePlayer(LOC.start, 0); }
  G.weapon = 'fist';
  $('title').classList.remove('on'); $('hud').style.display = 'block';
  G.started = true; G.paused = false; last = performance.now();
  for (let i = 0; i < (G.quality ? 14 : 8); i++) spawnTraffic(PL.x, PL.z, null, false, 25);
  for (let i = 0; i < (G.quality ? 18 : 10); i++) spawnPed(PL.x, PL.z, 8);
  if (!s) { startMission(0); save(); }
  lockPointer();
}
$('play').onclick = () => startGame(false);
$('cont').onclick = () => startGame(true);

// ---------- Bucle ----------
let last = performance.now();
function loop(now) {
  requestAnimationFrame(loop);
  const dt = Math.min(0.05, Math.max(0.001, (now - last) / 1000)); last = now;
  if (!G.started) { // fondo del menú: vuelo sobre la ciudad
    G.t += dt; G.hour = 18.2; const a = G.t * 0.04;
    CAM.position.set(Math.cos(a) * 330, 95, Math.sin(a) * 330); CAM.lookAt(0, 25, 0);
    SKY.position.copy(CAM.position); OCEAN.material.uniforms.time.value = G.t; updateDay(0, 0);
    for (const c of CARSL) { aiDrive(c, dt, CARSL); c.update(dt); }
    R.render(S, CAM); return;
  }
  if (G.paused) return;
  if (tick(dt)) R.render(S, CAM);
}
function tick(dt) {
  G.t += dt; G.hour = (G.hour + dt / 60) % 24;
  handleInput();
  if (G.paused) return false;
  updatePlayer(dt);
  playerShoot(dt);
  for (const c of CARSL) { if (c.driver === 'ai' && c.ai) aiDrive(c, dt, CARSL); else if (c.driver !== PL) { c.thr = 0; c.hb = true; } c.update(dt); }
  carCollisions(CARSL); carPedHits();
  for (const p of PEDS) if (!p.gone) p.update(dt);
  updatePolice(dt); updatePickups(dt); updateFx(dt); updateStory(dt);
  spawnT -= dt; if (spawnT < 0) { spawnT = 0.4; manageSpawns(); }
  saveT -= dt; if (saveT < 0) { saveT = 30; save(); }
  updateCamera(dt);
  updateDay(PL.x, PL.z);
  SKY.position.copy(CAM.position); OCEAN.material.uniforms.time.value = G.t;
  const c = PL.inCar;
  if (c && G.night > 0.15) { headlight.intensity = G.night * 5; headlight.position.set(c.x + Math.sin(c.h) * 2.2, c.y + 0.8, c.z + Math.cos(c.h) * 2.2); headlight.target.position.set(c.x + Math.sin(c.h) * 22, 0, c.z + Math.cos(c.h) * 22); }
  else headlight.intensity = 0;
  const nearSea = Math.max(Math.abs(PL.x), Math.abs(PL.z)) > 365;
  A.update(!!c, c ? Math.abs(c.speed) : 0, c ? clamp(Math.abs(c.speed) / c.c.top, 0, 1) * 1.4 + (c.thr ? 0.25 : 0) : 0, CARSL.some(k => k.siren && d2(k.x, k.z, PL.x, PL.z) < 14400), nearSea);
  hud(dt);
  for (const k in I.pressed) I.pressed[k] = false;
  return true;
}

// ---------- Arranque ----------
async function boot() {
  const prog = v => { $('prog').firstElementChild.style.width = Math.round(v * 100) + '%'; };
  if (typeof THREE === 'undefined') { $('title').querySelector('p').textContent = 'No se pudo cargar el motor 3D. Revisa tu conexión y recarga la página.'; return; }
  if (matchMedia('(pointer: coarse)').matches && ('ontouchstart' in window || navigator.maxTouchPoints > 0)) setupTouch();
  prog(0.15);
  try { await Promise.race([document.fonts.load('86px Anton'), new Promise(r => setTimeout(r, 2500))]); } catch (e) { }
  await buildWorld(prog);
  initHumanGeo(); initCarMats(); initFx(); initMarker();
  PL.m = makeHuman({ shirt: '#d94f3d', pants: '#2b3a55', skin: '#c68642', hair: '#1a1a1a' });
  placePlayer(LOC.start, Math.PI); PL.m.g.visible = false;
  headlight = new THREE.SpotLight(0xfff1d6, 0, 70, 0.6, 0.45, 1.2); S.add(headlight); S.add(headlight.target);
  for (const [t, x, z] of [['health', -150, -189.5], ['health', 330, 356], ['health', -228, 131], ['armor', 349.5, -9], ['armor', -228, -111], ['ammo', -252, 131], ['ammo', 160, -205], ['health', 40, 46]]) addPickup(t, x, z, 0, true);
  for (const c of W.cash) addPickup('cash', c.x, c.z, c.v);
  for (let i = 0; i < 16; i++) spawnTraffic(0, 0, null, false, 0);
  prog(0.9);
  updateDay(0, 0); CAM.position.set(330, 95, 0); CAM.lookAt(0, 25, 0);
  R.compile(S, CAM); R.render(S, CAM);
  prog(1);
  $('prog').hidden = true; $('menu').hidden = false;
  if (store.get('pc-save')) $('cont').hidden = false;
  PL.m.g.visible = true;
  last = performance.now(); requestAnimationFrame(loop);
}
boot().catch(e => { console.error(e); $('title').querySelector('p').textContent = 'Error al iniciar: ' + e.message; });
