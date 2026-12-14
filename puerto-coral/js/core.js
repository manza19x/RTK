// Puerto Coral — núcleo: utilidades, entrada y audio
'use strict';
const G = {
  t: 0, dt: 0, hour: 9.5, money: 0, wanted: 0, lastSeen: 0, paused: true, started: false,
  mission: 0, weapons: { fist: true }, ammo: { pistol: 0, smg: 0 }, weapon: 'fist',
  touch: false, quality: 1
};
const $ = id => document.getElementById(id);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const rand = (a, b) => a + Math.random() * (b - a);
const randi = (a, b) => Math.floor(rand(a, b + 1));
const pick = a => a[Math.floor(Math.random() * a.length)];
const d2 = (ax, az, bx, bz) => (ax - bx) * (ax - bx) + (az - bz) * (az - bz);
const wrapA = a => { while (a > Math.PI) a -= 2 * Math.PI; while (a < -Math.PI) a += 2 * Math.PI; return a; };
const store = {
  get(k) { try { return JSON.parse(localStorage.getItem(k)); } catch (e) { return null; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { } }
};

// ---------- Entrada ----------
const K = {};
const I = { mx: 0, my: 0, fire: false, jx: 0, jy: 0, jump: false, sprint: false, pressed: {}, drag: false };
function took(code) { if (I.pressed[code]) { I.pressed[code] = false; return true; } return false; }
addEventListener('keydown', e => {
  if (!K[e.code]) I.pressed[e.code] = true;
  K[e.code] = true;
  if (['Space', 'ArrowUp', 'ArrowDown', 'Tab'].includes(e.code)) e.preventDefault();
});
addEventListener('keyup', e => { K[e.code] = false; });
addEventListener('blur', () => { for (const k in K) K[k] = false; I.fire = false; });
function lockPointer() {
  const c = $('gl');
  if (G.touch || document.pointerLockElement === c) return;
  try { const p = c.requestPointerLock(); if (p && p.catch) p.catch(() => { G.noLock = true; }); } catch (e) { G.noLock = true; }
}
addEventListener('mousemove', e => {
  if (G.touch) return;
  if (document.pointerLockElement || I.drag || (G.noLock && G.started && !G.paused)) { I.mx += e.movementX || 0; I.my += e.movementY || 0; }
});
$('gl').addEventListener('mousedown', e => {
  if (G.touch || G.paused) return;
  if (e.button === 0) I.fire = true;
  if (!document.pointerLockElement) { I.drag = true; lockPointer(); }
});
addEventListener('mouseup', e => { if (e.button === 0) I.fire = false; I.drag = false; });
addEventListener('contextmenu', e => e.preventDefault());
document.addEventListener('pointerlockerror', () => { G.noLock = true; });
addEventListener('mousedown', e => { if (e.button === 2) I.aim = true; });
addEventListener('mouseup', e => { if (e.button === 2) I.aim = false; });
addEventListener('wheel', e => { I.wheel = Math.sign(e.deltaY); }, { passive: true });

// ---------- Táctil ----------
function setupTouch() {
  G.touch = true; document.body.classList.add('touch');
  $('touch').style.display = 'block';
  const joy = $('joy'), knob = $('knob');
  let jid = null, lid = null, lx = 0, ly = 0;
  const jr = () => joy.getBoundingClientRect();
  joy.addEventListener('touchstart', e => { e.preventDefault(); jid = e.changedTouches[0].identifier; move(e.changedTouches[0]); }, { passive: false });
  function move(t) {
    const r = jr(), cx = r.left + r.width / 2, cy = r.top + r.height / 2;
    let dx = (t.clientX - cx) / (r.width / 2), dy = (t.clientY - cy) / (r.height / 2);
    const l = Math.hypot(dx, dy); if (l > 1) { dx /= l; dy /= l; }
    I.jx = dx; I.jy = dy;
    knob.style.transform = `translate(${dx * 40}px,${dy * 40}px)`;
  }
  addEventListener('touchmove', e => {
    for (const t of e.changedTouches) {
      if (t.identifier === jid) move(t);
      else if (t.identifier === lid) { I.mx += (t.clientX - lx) * 1.6; I.my += (t.clientY - ly) * 1.6; lx = t.clientX; ly = t.clientY; }
    }
  }, { passive: false });
  $('gl').addEventListener('touchstart', e => {
    e.preventDefault();
    const t = e.changedTouches[0];
    if (lid === null) { lid = t.identifier; lx = t.clientX; ly = t.clientY; }
  }, { passive: false });
  const end = e => {
    for (const t of e.changedTouches) {
      if (t.identifier === jid) { jid = null; I.jx = I.jy = 0; knob.style.transform = ''; }
      if (t.identifier === lid) lid = null;
    }
  };
  addEventListener('touchend', end); addEventListener('touchcancel', end);
  const hold = (id, on, off) => {
    const b = $(id);
    b.addEventListener('touchstart', e => { e.preventDefault(); e.stopPropagation(); on(b); }, { passive: false });
    b.addEventListener('touchend', e => { e.preventDefault(); off && off(b); }, { passive: false });
  };
  hold('bS', b => { I.fire = true; b.classList.add('on'); }, b => { I.fire = false; b.classList.remove('on'); });
  hold('bJ', () => { I.jump = true; I.pressed.Space = true; }, () => { I.jump = false; });
  hold('bF', () => { I.pressed.KeyF = true; });
  hold('bR', b => { I.sprint = !I.sprint; b.classList.toggle('on', I.sprint); });
  hold('bP', () => { I.pressed.KeyP = true; });
}

// ---------- Audio (sintetizado) ----------
const A = {
  ctx: null, master: null, eng: null, siren: null, radio: null, amb: null,
  init() {
    if (this.ctx) { if (this.ctx.state === 'suspended') this.ctx.resume().catch(() => { }); return; }
    try {
      const C = window.AudioContext || window.webkitAudioContext; if (!C) return;
      this.ctx = new C();
      this.master = this.ctx.createGain(); this.master.gain.value = 0.55; this.master.connect(this.ctx.destination);
      const n = this.ctx.sampleRate * 2, b = this.ctx.createBuffer(1, n, this.ctx.sampleRate), d = b.getChannelData(0);
      for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
      this.noiseBuf = b;
      // motor
      const o = this.ctx.createOscillator(), o2 = this.ctx.createOscillator(), f = this.ctx.createBiquadFilter(), g = this.ctx.createGain();
      o.type = 'sawtooth'; o2.type = 'square'; f.type = 'lowpass'; f.frequency.value = 400; g.gain.value = 0;
      o.connect(f); o2.connect(f); f.connect(g); g.connect(this.master); o.start(); o2.start();
      this.eng = { o, o2, f, g };
      // sirena
      const so = this.ctx.createOscillator(), sg = this.ctx.createGain(); so.type = 'triangle'; sg.gain.value = 0;
      so.connect(sg); sg.connect(this.master); so.start(); this.siren = { o: so, g: sg };
      // ambiente (olas / ciudad)
      const src = this.ctx.createBufferSource(); src.buffer = b; src.loop = true;
      const af = this.ctx.createBiquadFilter(); af.type = 'lowpass'; af.frequency.value = 500;
      const ag = this.ctx.createGain(); ag.gain.value = 0.05; src.connect(af); af.connect(ag); ag.connect(this.master); src.start();
      this.amb = { f: af, g: ag };
    } catch (e) { this.ctx = null; }
  },
  noise(dur, freq, vol, type = 'lowpass', q = 1) {
    if (!this.ctx) return;
    const c = this.ctx, s = c.createBufferSource(), f = c.createBiquadFilter(), g = c.createGain(), t = c.currentTime;
    s.buffer = this.noiseBuf; f.type = type; f.frequency.value = freq; f.Q.value = q;
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    s.connect(f); f.connect(g); g.connect(this.master); s.start(t, Math.random()); s.stop(t + dur + 0.05);
  },
  tone(freq, dur, vol, type = 'sine', slide = 0, when = 0, dest) {
    if (!this.ctx) return;
    const c = this.ctx, o = c.createOscillator(), g = c.createGain(), t = c.currentTime + when;
    o.type = type; o.frequency.setValueAtTime(freq, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(20, freq * slide), t + dur);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    o.connect(g); g.connect(dest || this.master); o.start(t); o.stop(t + dur + 0.05);
  },
  shot(dist = 0, big = false) {
    const v = clamp(1 - dist / 160, 0.05, 1);
    this.noise(big ? 0.35 : 0.22, big ? 1400 : 2200, 0.9 * v); this.tone(big ? 90 : 140, 0.18, 0.6 * v, 'square', 0.3);
  },
  punch() { this.noise(0.08, 600, 0.5); },
  hit() { this.noise(0.06, 3000, 0.25, 'bandpass', 3); },
  crash(v) { this.noise(0.4, 700, clamp(v / 20, 0.1, 0.9)); this.tone(60, 0.3, clamp(v / 30, 0.05, 0.5), 'square', 0.5); },
  boom() { this.noise(1.6, 300, 1); this.tone(50, 1.2, 0.9, 'sine', 0.3); },
  pickup() { this.tone(880, 0.12, 0.3, 'triangle'); this.tone(1320, 0.2, 0.3, 'triangle', 1, 0.08); },
  pass() { [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.5, 0.25, 'triangle', 1, i * 0.12)); },
  fail() { [392, 330, 262].forEach((f, i) => this.tone(f, 0.6, 0.3, 'sawtooth', 1, i * 0.2)); },
  horn() { this.tone(330, 0.35, 0.25, 'square'); this.tone(415, 0.35, 0.2, 'square'); },
  update(inCar, speed, rpm, sirenOn, nearSea) {
    if (!this.ctx) return;
    const t = this.ctx.currentTime, e = this.eng;
    const f = 40 + rpm * 110;
    e.o.frequency.setTargetAtTime(f, t, 0.05); e.o2.frequency.setTargetAtTime(f * 0.5, t, 0.05);
    e.f.frequency.setTargetAtTime(300 + rpm * 900, t, 0.05);
    e.g.gain.setTargetAtTime(inCar ? 0.07 + rpm * 0.06 : 0, t, 0.1);
    this.siren.g.gain.setTargetAtTime(sirenOn ? 0.045 : 0, t, 0.2);
    this.siren.o.frequency.setTargetAtTime(Math.sin(G.t * 5) > 0 ? 960 : 720, t, 0.03);
    this.amb.f.frequency.setTargetAtTime(nearSea ? 700 + Math.sin(G.t * 0.6) * 300 : 380, t, 0.5);
    this.amb.g.gain.setTargetAtTime(nearSea ? 0.09 + Math.sin(G.t * 0.6) * 0.04 : 0.04, t, 0.5);
    this.music(inCar);
  },
  // Radio Coral: progresión simple mientras conduces
  step: 0, next: 0,
  music(on) {
    if (!on || !this.ctx) return;
    const c = this.ctx, bpm = 104, sp = 60 / bpm / 2;
    if (this.next < c.currentTime) this.next = c.currentTime + 0.05;
    while (this.next < c.currentTime + 0.2) {
      const s = this.step++ % 64, bar = Math.floor(s / 16) % 4, w = this.next - c.currentTime;
      const roots = [57, 53, 48, 55][bar], mt = n => 440 * Math.pow(2, (n - 69) / 12);
      if (s % 4 === 0) this.tone(110, 0.25, 0.22, 'sine', 0.35, w);
      if (s % 4 === 2) this.noiseAt(w, 0.05, 8000, 0.06, 'highpass');
      if (s % 8 === 4) this.noiseAt(w, 0.15, 1800, 0.12, 'bandpass');
      if (s % 2 === 0) this.tone(mt(roots - 24 + (s % 8 === 6 ? 12 : 0)), 0.22, 0.12, 'triangle', 1, w);
      if (s % 16 === 0) [0, 4, 7, 11].forEach(i => this.tone(mt(roots + i), 1.6, 0.035, 'sawtooth', 1, w));
      if (s % 3 === 0 && Math.random() < 0.5) this.tone(mt(roots + 12 + pick([0, 3, 7, 10, 12])), 0.18, 0.04, 'square', 1, w);
      this.next += sp;
    }
  },
  noiseAt(when, dur, freq, vol, type) {
    const c = this.ctx, s = c.createBufferSource(), f = c.createBiquadFilter(), g = c.createGain(), t = c.currentTime + when;
    s.buffer = this.noiseBuf; f.type = type; f.frequency.value = freq;
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    s.connect(f); f.connect(g); g.connect(this.master); s.start(t, Math.random()); s.stop(t + dur + 0.05);
  }
};
