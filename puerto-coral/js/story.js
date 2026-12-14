// Puerto Coral — historia, misiones y diálogos
'use strict';
const STORY = { idx: -1, step: 0, flag: {}, noHeat: false, timer: null, ents: [], talk: [], talkT: 0, obj: '', mk: null, blips: [] };

// ---------- Diálogos ----------
function say(lines) { STORY.talk = lines.slice(); STORY.talkT = 0; showLine(); }
function showLine() {
  const l = STORY.talk[0];
  if (!l) { $('sub').innerHTML = ''; return; }
  $('sub').innerHTML = `<b>${l[0]}:</b> ${l[1]}`;
  STORY.talkT = 1.6 + l[1].length * 0.055;
}
function updateTalk(dt) {
  if (!STORY.talk.length) return;
  STORY.talkT -= dt;
  if (STORY.talkT <= 0 || took('Enter') || took('NumpadEnter')) { STORY.talk.shift(); showLine(); }
}

// ---------- Marcador 3D ----------
function initMarker() {
  const g = new THREE.Group();
  const beam = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, 40, 24, 1, true).translate(0, 20, 0), new THREE.MeshBasicMaterial({ color: 0xffc24b, transparent: true, opacity: 0.22, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false }));
  const ring = new THREE.Mesh(new THREE.TorusGeometry(1, 0.08, 6, 32).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffc24b }));
  g.add(beam, ring); g.visible = false; S.add(g); STORY.mk = { g, beam, ring };
}
function setMarker(p, r, color) {
  const m = STORY.mk; if (!p) { m.g.visible = false; m.p = null; return; }
  m.p = p; m.r = r; m.g.visible = true; m.g.position.set(p[0], groundY(p[0], p[1]) + 0.1, p[1]);
  m.beam.scale.set(r, 1, r); m.ring.scale.set(r, r, r);
  m.beam.material.color.set(color || 0xffc24b); m.ring.material.color.set(color || 0xffc24b);
}

// ---------- Pasos de misión ----------
const near = (p, r) => d2(PL.x, PL.z, p[0], p[1]) < r * r;
const talk = lines => ({ enter() { say(lines); }, done: () => !STORY.talk.length });
const go = (p, txt, o = {}) => ({
  txt, enter() { setMarker(p, o.r || 4); if (o.npc) npc(o.npc); },
  done: () => !PL.dead && near(p, o.r || 4) && (!o.car || PL.inCar) && (!o.foot || !PL.inCar) && (!o.slow || !PL.inCar || Math.abs(PL.inCar.speed) < 6),
  exit() { setMarker(null); }
});
const getCar = txt => ({ txt, done: () => !!PL.inCar && !PL.inCar.dead });
const run = f => ({ enter: f, done: () => true });
const timer = s => run(() => { STORY.timer = s; });
const lose = txt => ({ txt, done: () => G.wanted === 0 });
const kill = (group, txt, spawn) => ({
  txt, enter() { spawn(); },
  update() {
    const g = STORY.ents.filter(e => e.group === group);
    if (g.some(e => e.state === 'attack' || e.hp < e.maxHp)) for (const e of g) if (e.state === 'guard') e.state = 'attack';
  },
  done: () => STORY.ents.filter(e => e.group === group && !e.dead).length === 0
});
const pickCase = (p, txt) => ({ txt, enter() { STORY.flag.case = false; STORY.case = addPickup('case', p()[0], p()[1], 0); setMarker(p(), 2, 0xffd700); }, done: () => STORY.flag.case, exit() { setMarker(null); } });

const NPC = {
  chino: { p: [-243, 131.5], shirt: '#2f2f2f', pants: '#3a5a8a', skin: '#e0ac69', hair: '#111111' },
  vale: { p: [-237, -110.5], shirt: '#ff7aa8', pants: '#1f2a44', skin: '#c68642', hair: '#2a160c' },
  lola: { p: [349.5, 3], shirt: '#b026ff', pants: '#111111', skin: '#8d5524', hair: '#111111' },
  dock: { p: [482, -271], shirt: '#ff8c1a', pants: '#2b3a55', skin: '#ffdbac', hair: '#6a4a2a' }
};
function npc(name) {
  if (STORY.ents.some(e => e.npcName === name)) return;
  const d = NPC[name], p = new Ped(d.p[0], d.p[1], { role: 'npc', ...d, hp: 9999 });
  p.npcName = name; p.keep = true; PEDS.push(p); STORY.ents.push(p);
}
function enemy(x, z, o = {}) {
  const p = new Ped(x, z, { role: 'enemy', state: o.state || 'guard', hp: o.hp || 55, weapon: o.weapon || pick(['pistol', 'pistol', 'smg']), shirt: o.shirt || pick(['#1f6f8b', '#16505f', '#0e3a46']), pants: o.pants || '#1a1a1a', acc: o.acc || 0.24, dmg: o.dmg || 5, group: o.group, name: o.name, aggro: o.aggro || 38 });
  p.keep = true; PEDS.push(p); STORY.ents.push(p); return p;
}

const MISSIONS = [
  { name: 'Libertad', at: LOC.start, steps: [
    talk([['Nico', 'Cinco años dentro. Puerto Coral sigue oliendo a sal y a gasolina.'], ['Vale (teléfono)', '¿Nico? ¿Ya saliste? Tengo un problema serio... los Tiburones vinieron otra vez.'], ['Nico', 'Tranquila, Vale. Paso por el taller de Chino y luego voy a verte.']]),
    go(LOC.garage, 'Camina hasta el <b>Taller Chino</b> (sigue el punto amarillo del mapa)', { npc: 'chino', r: 5 }),
    talk([['Chino', '¡Mira quién volvió del infierno! Ven aquí, hermano.'], ['Chino', 'Escucha... tu hermana le debe cincuenta mil a El Capi. Y El Capi no espera.'], ['Nico', 'Entonces los conseguiré. ¿Tienes trabajo?'], ['Chino', 'Siempre. Pero primero necesito ruedas. Tráeme un coche, el que sea.']])
  ], reward: 200 },
  { name: 'Ruedas prestadas', at: LOC.garage, npc: 'chino', steps: [
    getCar('Consigue un coche: acércate a uno y pulsa <b>F</b>'),
    go(LOC.garage, 'Lleva el coche al <b>Taller Chino</b>', { car: true, npc: 'chino', r: 6, slow: true }),
    talk([['Chino', 'Nada mal para alguien que lleva cinco años sin conducir.'], ['Chino', 'Toma esto. En esta ciudad lo vas a necesitar.'], ['Nico', 'Una pistola... esperaba un abrazo.'], ['Chino', 'El abrazo te lo doy si sigues vivo. Un amigo en los muelles tiene un paquete para el Club Marea.']]),
    run(() => { G.weapons.pistol = true; G.ammo.pistol += 60; G.weapon = 'pistol'; feed('Pistola conseguida · rueda o 2 para equiparla', '#ffd27a'); })
  ], reward: 1000 },
  { name: 'El paquete', at: LOC.docks, npc: 'dock', steps: [
    talk([['Estibador', '¿Tú eres el de Chino? Toma. No lo abras, no lo mires, no preguntes.'], ['Estibador', 'Lola cierra la puerta del Club Marea en noventa segundos. Corre.']]),
    timer(90),
    go(LOC.club, 'Entrega el paquete en el <b>Club Marea</b> antes de que cierre', { npc: 'lola', r: 6 }),
    run(() => { STORY.timer = null; }),
    talk([['Lola', 'Puntual. Eso escasea en Puerto Coral.'], ['Lola', 'Un consejo gratis, guapo: los Tiburones tienen a tu hermana en la mira.'], ['Lola', 'Ve a verla antes de que sea tarde.']])
  ], reward: 2500 },
  { name: 'Dientes de tiburón', at: LOC.vale, npc: 'vale', steps: [
    talk([['Vale', '¡Nico! Quemaron mi coche anoche. Dicen que la próxima vez seré yo.'], ['Nico', 'No habrá próxima vez. ¿Dónde están?'], ['Vale', 'En el almacén Tiburón Import, al norte, junto al puerto. Por favor, ten cuidado.']]),
    go(LOC.ware, 'Ve al almacén de los <b>Tiburones</b>', { r: 7 }),
    kill('ware', 'Elimina a los <b>Tiburones</b> del almacén', () => {
      const cx = 160, cz = -240;
      for (const [x, z] of [[-8, 2], [6, -1], [18, 8], [-22, 14], [0, 21], [12, 23], [-6, 9]]) enemy(cx + x, cz + z, { group: 'ware' });
      STORY.noHeat = true;
    }),
    talk([['Nico', 'Esto es un mensaje para El Capi.'], ['Nico', 'Y un subfusil de regalo. Gracias, chicos.']]),
    run(() => { G.weapons.smg = true; G.ammo.smg += 150; G.weapon = 'smg'; feed('Subfusil conseguido · tecla 3', '#ffd27a'); STORY.noHeat = false; G.wanted = 3; G.lastSeen = G.t; }),
    lose('Las sirenas vienen hacia aquí. <b>Pierde a la policía</b>')
  ], reward: 5000 },
  { name: 'El contador', at: LOC.garage, npc: 'chino', steps: [
    talk([['Chino', 'Malas noticias: El Capi ya sabe quién eres.'], ['Chino', 'Pero tengo un dato. Su contador lleva la llave de la caja fuerte y está cruzando la ciudad ahora mismo.'], ['Chino', 'Un deportivo dorado. Detenlo como sea.']]),
    getCar('Consigue un coche para la persecución (<b>F</b>)'),
    { txt: 'Destruye el deportivo <b>dorado</b> del contador (dispara o embiste)',
      enter() {
        let best = null, bd = 0;
        for (const n of W.nodes) { const d = Math.hypot(n.x - PL.x, n.z - PL.z); if (d > 70 && d < 130 && (!best || Math.abs(d - 95) < bd)) { best = n; bd = Math.abs(d - 95); } }
        best = best || W.nodes[0];
        const nx = nextNode(null, best), c = new Car('sport', best.x, best.z, Math.atan2(nx.x - best.x, nx.z - best.z), '#d4af37');
        c.driver = 'ai'; c.keep = true; c.hp = 130; c.ai = { lane: 2.2, speed: 21 }; setRoute(c, best, nx);
        c.ai.pickNext = car => { const b = car.ai.b; let bn = null, bv = -1; for (const [a, q] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k = b.k + a, l = b.l + q; if (k < 0 || l < 0 || k > NB || l > NB) continue; const n = node(k, l); if (car.ai.a && n === car.ai.a) continue; const v = d2(n.x, n.z, PL.x, PL.z) * rand(0.6, 1.4); if (v > bv) { bv = v; bn = n; } } return bn || car.ai.a; };
        CARSL.push(c); STORY.ents.push(c); STORY.target = c;
      },
      update() { const c = STORY.target; if (c && !c.dead && Math.hypot(c.x - PL.x, c.z - PL.z) > 420) failMission('El contador se escapó'); },
      done: () => STORY.target && STORY.target.dead },
    pickCase(() => [STORY.target.x + 2.5, STORY.target.z], 'Recoge la <b>llave</b> de entre los restos'),
    talk([['Nico', 'La llave de la caja fuerte de El Capi. Esto se pone interesante.']])
  ], reward: 6000 },
  { name: 'La caída de El Capi', at: LOC.garage, npc: 'chino', steps: [
    talk([['Vale', 'Nico, no tienes que hacerlo.'], ['Nico', 'Sí tengo. Mientras El Capi respire, nadie en esta familia estará a salvo.'], ['Chino', 'La villa está en la playa sur. Te espero con una lancha en la marina. Ponte esto.']]),
    run(() => { PL.armor = 100; feed('+ Chaleco antibalas', '#9fc4ff'); if (!G.weapons.smg) { G.weapons.smg = true; G.ammo.smg += 120; } G.ammo.smg = Math.max(G.ammo.smg, 150); }),
    go(LOC.mansion, 'Ve a la <b>Villa Capi</b>, en la playa sur', { r: 6 }),
    kill('villa', 'Asalta la villa y acaba con <b>El Capi</b>', () => {
      const cx = 160, cz = 405; STORY.noHeat = true;
      for (const [x, z] of [[-6, -24], [6, -24], [-15, -12], [15, -12], [-20, -2], [21, 0], [0, -10], [-8, -4], [8, -4], [-24, 15]]) enemy(cx + x, cz + z, { group: 'villa', shirt: '#f2f2f2', pants: '#2b2b2b' });
      enemy(cx, cz - 1, { group: 'villa', name: 'El Capi', hp: 260, weapon: 'smg', shirt: '#ffd700', pants: '#f2f2f2', acc: 0.4, dmg: 9 });
    }),
    pickCase(() => LOC.brief, 'Abre la caja fuerte: coge el <b>maletín</b>'),
    run(() => { STORY.noHeat = false; G.wanted = 4; G.lastSeen = G.t; feed('¡La policía rodea la playa!', '#9fd0ff'); }),
    go(LOC.marina, 'Escapa: corre a la lancha de la <b>marina</b>', { r: 5, foot: false }),
    run(() => { G.wanted = 0; for (const c of CARSL) if (c.type === 'police') c.siren = false; }),
    talk([['Vale', '¿Se acabó?'], ['Nico', 'En Puerto Coral nunca se acaba nada... pero hoy ganamos nosotros.'], ['Chino', 'Cincuenta mil para la deuda. Y el resto... para empezar de nuevo.']])
  ], reward: 50000, final: true }
];

function startMission(i) {
  const M = MISSIONS[i]; if (!M) return;
  STORY.idx = i; STORY.step = -1; STORY.flag = {}; STORY.timer = null; STORY.noHeat = false;
  if (M.npc) npc(M.npc);
  banner(M.name.toUpperCase(), 'Misión ' + (i + 1) + ' de ' + MISSIONS.length, 2.5);
  nextStep();
}
function nextStep() {
  const M = MISSIONS[STORY.idx], prev = M.steps[STORY.step];
  if (prev && prev.exit) prev.exit();
  STORY.step++;
  const s = M.steps[STORY.step];
  if (!s) return passMission();
  STORY.obj = s.txt || STORY.obj;
  if (s.enter) s.enter();
}
function cleanupMission() {
  for (const e of STORY.ents) { if (e === PL.inCar) { e.keep = false; continue; } if (!e.gone) { e.remove(); } }
  for (let i = PEDS.length - 1; i >= 0; i--) if (PEDS[i].gone) PEDS.splice(i, 1);
  for (let i = CARSL.length - 1; i >= 0; i--) if (CARSL[i].gone) CARSL.splice(i, 1);
  if (STORY.case) { S.remove(STORY.case.m); const k = PICK.indexOf(STORY.case); if (k >= 0) PICK.splice(k, 1); STORY.case = null; }
  STORY.ents = []; STORY.target = null; STORY.timer = null; STORY.noHeat = false; STORY.obj = ''; setMarker(null);
}
function passMission() {
  const M = MISSIONS[STORY.idx];
  G.money += M.reward; A.pass();
  if (M.final) banner('FIN', 'Puerto Coral es tuyo · +$' + M.reward.toLocaleString('es') + ' · Sigue jugando libre', 7);
  else banner('MISIÓN SUPERADA', '+$' + M.reward.toLocaleString('es') + ' · ' + M.name, 4);
  cleanupMission();
  G.mission = Math.max(G.mission, STORY.idx + 1); STORY.idx = -1; STORY.cool = 5; save();
}
function failMission(why) {
  if (STORY.idx < 0) return;
  A.fail(); banner('MISIÓN FALLIDA', why + ' · vuelve al marcador para reintentar', 4);
  STORY.talk = []; showLine(); cleanupMission(); STORY.idx = -1;
}
function updateStory(dt) {
  updateTalk(dt);
  if (STORY.idx < 0) {
    STORY.cool = (STORY.cool || 0) - dt;
    const M = MISSIONS[G.mission];
    if (M) {
      if (!STORY.mk.p || STORY.mk.p !== M.at) setMarker(M.at, 3.5, 0x4aa3ff);
      STORY.obj = `Siguiente misión: <b>${M.name}</b> · ve al marcador azul`;
      if (!PL.dead && STORY.cool <= 0 && near(M.at, 3.8) && (!PL.inCar || Math.abs(PL.inCar.speed) < 5)) { setMarker(null); startMission(G.mission); }
    } else STORY.obj = '';
    return;
  }
  const s = MISSIONS[STORY.idx].steps[STORY.step];
  if (STORY.timer !== null) { STORY.timer -= dt; if (STORY.timer <= 0) return failMission('Se acabó el tiempo'); }
  if (s.update) s.update(dt);
  if (STORY.idx >= 0 && s.done()) nextStep();
}
function missionBlips() {
  const b = [];
  if (STORY.mk.p) b.push({ x: STORY.mk.p[0], z: STORY.mk.p[1], c: STORY.idx < 0 ? '#4aa3ff' : '#ffc24b', r: 6, edge: true });
  for (const e of STORY.ents) if (!e.dead && !e.gone && (e.role === 'enemy' || e === STORY.target)) b.push({ x: e.x, z: e.z, c: '#ff4040', r: 4, edge: e === STORY.target });
  return b;
}
let bannerT = 0;
function banner(t, sub, dur) { const b = $('banner'); b.firstElementChild.innerHTML = t + (sub ? `<small>${sub}</small>` : ''); b.classList.add('on'); bannerT = dur; }
function save() { store.set('pc-save', { mission: G.mission, money: G.money, weapons: G.weapons, ammo: G.ammo, hour: G.hour }); }
