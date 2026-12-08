// Build-a-Bot PWA: screens, robot, run sequence, feel. Logic lives in engine.js; data in game-data.json.
import { makeEngine, dailyFor, checkDaily, newProgress, isUnlocked, record, streak, markDaily, dayKey } from './engine.js';

const $ = (s, el = document) => el.querySelector(s);
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const sleep = ms => new Promise(r => setTimeout(r, matchMedia('(prefers-reduced-motion: reduce)').matches ? Math.min(ms, 80) : ms));
const params = new URLSearchParams(location.search);
if (params.has('still')) document.documentElement.classList.add('still');

const data = await (await fetch('game-data.json')).json();
const E = makeEngine(data);
const CAT = Object.fromEntries(data.categories.map(c => [c.id, c]));
const color = k => CAT[E.lib(k).category].color;
const SHORT = { nerves: 'Nerves', orchestration: 'Brain', perception: 'Eyes', slam: 'Place', motion: 'Arm', control: 'Muscles', math: 'Math', sim: 'Gym' };
const ORGAN = { nerves: 'nerves', orchestration: 'brain', perception: 'eyes', slam: 'place', motion: 'arm', control: 'muscle', math: 'math', sim: 'gym' };
const CAP = { comms: 'talk between parts', decide: 'decide what to do next', stages: 'chain task stages', planner: 'path-planning algorithms', arm: 'plan arm motion', smooth: 'smooth trajectories', fuse: 'blend odometry and IMU', localize: 'know where it is', map3d: '3D map', backend: 'SLAM back-end solver', navigate: 'drive to a goal', vision: 'image processing', marker: 'fiducial marker pose', surface: 'point-cloud surfaces', mask: 'object masks', objpose: '6D object pose', accel: 'GPU-accelerated ROS 2', joints: 'drive the motors', model: 'kinematics and dynamics', optbuild: 'build optimisation problems', mpc: 'model predictive control', linalg: 'linear algebra', lsq: 'least squares', qp: 'quadratic programs', collide: 'collision checks', practice: 'practice in simulation' };
const NOTE = 'A simplified illustration, not a design tool: real robots wire these libraries together with far more choices and glue code, and many builds can work. Library roles follow each project\'s own docs. Not affiliated with any of the projects named. Made with Claude Opus 5.5.';
const CHANNEL = 'https://www.youtube.com/@wenzelrobotics';
const episodeURL = l => `${CHANNEL}/search?query=${encodeURIComponent(l.name + ' Robot Toolbox')}`;

// ---------- state ----------
const KEY = 'bab-app-progress', SKEY = 'bab-app-settings';
const load = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) || d; } catch { return d; } };
if (params.has('fresh')) { localStorage.removeItem(KEY); localStorage.removeItem(SKEY); }
let P = { ...newProgress(), ...load(KEY, {}) };
const S = { sound: true, haptics: true, seenHowTo: false, ...load(SKEY, {}) };
if (params.has('unlockAll')) for (const m of data.missions) P.stars[m.id] ??= 1;
const save = () => { localStorage.setItem(KEY, JSON.stringify(P)); localStorage.setItem(SKEY, JSON.stringify(S)); };
const today = () => dailyFor(new Date(), E);
const dailyDone = () => P.dailyDone.includes(today().date);

// ---------- feel: synthesised sound + vibration ----------
let ac;
const NOTES = { snap: [[880, .035], [1320, .05]], unsnap: [[660, .04], [440, .05]], tap: [[1200, .025]], step: [[988, .06]],
  fail: [[220, .12], [165, .22]], star: [[1568, .09]], win: [[523, .08], [659, .08], [784, .08], [1047, .2]] };
function play(name) {
  if (!S.sound) return;
  try {
    ac ??= new (window.AudioContext || window.webkitAudioContext)();
    if (ac.state === 'suspended') ac.resume();
    let t = ac.currentTime;
    for (const [f, d] of NOTES[name]) {
      const o = ac.createOscillator(), g = ac.createGain();
      o.type = 'triangle'; o.frequency.value = f;
      g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.18, t + 0.005); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
      o.connect(g).connect(ac.destination); o.start(t); o.stop(t + d + 0.02); t += d;
    }
  } catch { /* audio not available */ }
}
const buzz = p => { if (S.haptics && navigator.vibrate) navigator.vibrate(p); };
function toast(msg) { const t = document.createElement('div'); t.className = 'toast'; t.textContent = msg; document.body.append(t); setTimeout(() => t.remove(), 1800); }

// ---------- install (add to home screen) ----------
let deferredInstall = null;
addEventListener('beforeinstallprompt', e => { e.preventDefault(); deferredInstall = e; if (route().name === 'home') render(); });
const standalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone;
const isIOS = /iPhone|iPad|iPod/.test(navigator.userAgent);
if ('serviceWorker' in navigator && location.protocol !== 'file:') navigator.serviceWorker.register('sw.js').catch(() => {});

// ---------- routing ----------
function route() {
  const h = location.hash.replace(/^#\/?/, '').split('/');
  if (h[0] === 'm' && E.data.missions.some(m => m.id === h[1])) return { name: 'mission', id: h[1] };
  if (h[0] === 'daily') return { name: 'daily' };
  if (h[0] === 'codex') return { name: 'codex' };
  return { name: 'home' };
}
const go = hash => { location.hash = hash; };
addEventListener('hashchange', () => render());

let view = null; // current mission view state
function render() {
  closeSheet();
  const r = route();
  if (view?.cancel) view.cancel();
  view = null;
  if (r.name === 'mission') {
    const i = data.missions.findIndex(m => m.id === r.id);
    if (!isUnlocked(P, i, data.missions)) return go('/');
    return renderMission(data.missions[i], null);
  }
  if (r.name === 'daily') { const d = today(); return renderMission(d.mission, d); }
  if (r.name === 'codex') return renderCodex();
  renderHome();
}

// ---------- home ----------
const starStr = n => `<span class="stars" aria-label="${n} of 3 stars">${'★'.repeat(n)}<span class="off">${'★'.repeat(3 - n)}</span></span>`;
function renderHome() {
  const d = today(), total = Object.values(P.stars).reduce((a, b) => a + b, 0);
  const installCard = standalone() ? '' : deferredInstall
    ? `<div class="card install"><p><b>Play it like an app.</b> Install Build-a-Bot on your home screen; it works offline.</p><button class="btn" id="install">Install</button></div>`
    : isIOS ? `<div class="card install"><p><b>Play it like an app:</b> tap <b>Share</b> then <b>Add to Home Screen</b>. It works offline.</p></div>` : '';
  $('#app').innerHTML = `<main class="home">
    <a class="logo" href="${CHANNEL}" target="_blank" rel="noopener"><i></i>WENZEL ROBOTICS</a>
    <h1>Build-a-Bot</h1>
    <p class="lede">Robot Toolbox · Plug open-source libraries into a home helper robot and see which step works.</p>
    <div class="stats">
      <div class="stat"><b><span style="color:var(--gold)">★</span> ${total}/${data.missions.length * 3}</b><small>stars</small></div>
      <div class="stat"><b><span style="color:var(--red)">🔥</span> ${streak(P, new Date())}</b><small>day streak</small></div>
      <button class="stat" id="codex"><b><span style="color:#9575ff">▦</span> ${P.discovered.length}/${data.libraries.length}</b><small>codex</small></button>
    </div>
    ${S.seenHowTo ? '' : `<section class="card"><h3>How to play <button id="howto-x" aria-label="Dismiss" style="padding:6px">✕</button></h3><ul class="bul">
      <li>Pick a mission. Each robot has its own hardware: some have an NVIDIA GPU, some are CPU only.</li>
      <li>Tap libraries in the toolbox to plug them in. Press and hold one to read what it does.</li>
      <li>Press Run. Every step needs a library that can actually run; red lines tell you what's missing.</li>
      <li>Extra libraries cost points. A practice gym (simulator) earns a bonus.</li></ul></section>`}
    ${installCard}
    <button class="card daily" id="daily"><span class="ic">${dailyDone() ? '✓' : '◷'}</span><span style="flex:1">
      <small>Daily challenge · ${esc(d.date)}</small><b>${esc(d.mission.name)} · ${d.title}</b>
      <p>${dailyDone() ? 'Done for today. Come back tomorrow to keep your streak.' : esc(d.summary)}</p></span><span class="dim">›</span></button>
    <h2>Campaign</h2>
    <ol class="path">${data.missions.map((m, i) => {
      const open = isUnlocked(P, i, data.missions), st = P.stars[m.id] || 0, last = i === data.missions.length - 1;
      return `<li><div class="node"><span class="dot ${st ? 'won' : open ? 'open' : ''}">${open ? i + 1 : '🔒'}</span>${last ? '' : `<span class="wire ${st ? 'won' : ''}"></span>`}</div>
        <button class="mis" data-m="${m.id}" ${open ? '' : 'disabled'}><span><b>${esc(m.name)}</b><small>${esc(m.subtitle)} · ${m.gpu ? 'GPU on board' : 'CPU only'}</small>
        ${open ? '' : `<small><b>Earn a star on mission ${i} to unlock</b></small>`}</span>${open ? starStr(st) : ''}</button></li>`;
    }).join('')}</ol>
    <p class="note">${NOTE} Every library has its own episode in the Robot Toolbox series on <a href="${CHANNEL}" target="_blank" rel="noopener">youtube.com/@wenzelrobotics</a>.</p>
    <button class="linkbtn" id="about">About and settings</button>
  </main>`;
  $('#codex').onclick = () => go('/codex');
  $('#daily').onclick = () => go('/daily');
  $('#about').onclick = openAbout;
  $('#howto-x')?.addEventListener('click', () => { S.seenHowTo = true; save(); renderHome(); });
  $('#install')?.addEventListener('click', async () => { deferredInstall.prompt(); await deferredInstall.userChoice; deferredInstall = null; renderHome(); });
  for (const b of document.querySelectorAll('.mis[data-m]')) b.onclick = () => { play('tap'); go('/m/' + b.dataset.m); };
}

// ---------- robot ----------
function robotSVG(m) {
  const P = {
    dock: `<rect x="432" y="200" width="34" height="80" rx="6" fill="#6b7280"/>${tag(437, 208, 24)}
      <path class="when-done" d="M452 240 444 256h7l-5 16 12-20h-7z" fill="#ffd60a" style="filter:drop-shadow(0 0 6px #00a862)"/>`,
    map: `<rect x="352" y="18" width="110" height="76" rx="6" fill="var(--card)" stroke="#9ca3af" stroke-opacity=".5"/>
      ${[[358, 24, 46, 30], [408, 24, 48, 30], [358, 58, 30, 30], [392, 58, 64, 30]].map(([x, y, w, h], i) => `<rect class="room" data-i="${i}" x="${x}" y="${y}" width="${w}" height="${h}" fill="none" stroke="#00bfa5" stroke-width="2.5"/>`).join('')}`,
    drawer: `<rect x="436" y="120" width="40" height="140" rx="4" fill="#6b7280"/><g class="drawer"><rect x="436" y="150" width="40" height="30" rx="3" fill="#9ca3af"/><rect x="430" y="162" width="8" height="6" rx="2" fill="#374151"/>${tag(456, 155, 12)}</g>`,
    stack: `<rect x="395" y="200" width="85" height="5" fill="#6b7280"/>
      <g class="when-todo">${['#ff8a00', '#409cff', '#00bfa5'].map((c, i) => `<rect x="${405 + i * 24}" y="182" width="18" height="18" rx="3" fill="${c}"/>${tag(410 + i * 24, 187, 8)}`).join('')}</g>
      <g class="when-done">${['#ff8a00', '#409cff', '#00bfa5'].map((c, i) => `<rect x="445" y="${182 - i * 18}" width="18" height="18" rx="3" fill="${c}"/>${tag(450, 187 - i * 18, 8)}`).join('')}</g>`,
    wipe: `<rect x="380" y="178" width="100" height="7" fill="#6b7280"/><rect x="466" y="185" width="6" height="90" fill="#6b7280"/>
      <g class="when-todo">${[[398, 14], [424, 10], [448, 16]].map(([x, w]) => `<ellipse cx="${x + w / 2}" cy="174" rx="${w / 2}" ry="2.5" fill="#a16207" opacity=".8"/>`).join('')}</g>
      <g class="when-done">${[[404, 160], [438, 152], [462, 160]].map(([x, y], i) => `<path class="sparkle" style="animation-delay:${i * .3}s" d="M${x} ${y - 6}v12M${x - 6} ${y}h12" stroke="#38bdf8" stroke-width="2" stroke-linecap="round"/>`).join('')}</g>`,
    mug: `<rect x="420" y="196" width="58" height="6" fill="#6b7280"/><rect x="466" y="202" width="6" height="76" fill="#6b7280"/><g class="when-todo">${mug(446, 182)}</g>`,
    clutter: `<g fill="#6b7280"><rect x="410" y="236" width="30" height="6"/><rect x="434" y="208" width="6" height="34"/><rect x="412" y="242" width="4" height="30"/><rect x="434" y="242" width="4" height="30"/></g>
      <rect x="448" y="248" width="26" height="30" rx="7" fill="#7c3aed" opacity=".7"/>
      <path class="when-done route" d="M360 285C450 300 400 190 476 200" fill="none" stroke="#00a862" stroke-width="3"/>`,
  }[m.id] || '';
  return `<svg class="stage" id="robot" viewBox="0 0 480 300" role="img" aria-label="Robot for ${esc(m.name)}">
  <g class="org" id="o-gym" style="--g:#00c853"><rect x="24" y="40" width="110" height="74" rx="10" fill="none" stroke="#00c853" stroke-width="4" stroke-dasharray="6 5"/><path d="M48 96l18-22 14 14 12-10 18 18" stroke="#00c853" stroke-width="4" fill="none"/><text x="79" y="134" font-size="13" text-anchor="middle" font-weight="700" fill="#00c853">practice in sim</text></g>
  ${P}
  <g id="rbob"><g id="rbody">
   <g class="org" id="o-place" style="--g:#00bfa5"><rect x="150" y="205" width="200" height="50" rx="12" fill="#00bfa5"/><rect x="232" y="190" width="36" height="16" rx="6" fill="#00897b"/>
    ${[185, 315].map(cx => `<g class="wheel"><circle cx="${cx}" cy="262" r="18" fill="#222"/><path d="M${cx - 11} 262h22M${cx} 251v22" stroke="#888" stroke-width="2.5"/></g>`).join('')}</g>
   <g class="org" id="o-nerves" style="--g:#ff4081"><path d="M250 205V110M250 150h50M250 120h-35" stroke="#ff4081" stroke-width="5" fill="none" stroke-linecap="round"/><path class="flow" d="M250 205V110M250 150h50M250 120h-35" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" stroke-dasharray="0 999"/></g>
   <rect x="238" y="95" width="24" height="112" rx="6" fill="#9aa1ad" opacity=".6"/>
   <g class="org" id="o-brain" style="--g:#ff4081"><rect x="222" y="128" width="56" height="34" rx="8" fill="#ff4081"/><path d="M232 145h36M240 136v18M260 136v18" stroke="#fff" stroke-width="3"/></g>
   <g class="org" id="o-eyes" style="--g:#9575ff"><rect x="208" y="62" width="84" height="38" rx="12" fill="#9575ff"/>
    <g class="wink"><circle cx="232" cy="81" r="10" fill="#fff"/><circle cx="268" cy="81" r="10" fill="#fff"/><circle class="pupil" cx="232" cy="81" r="4" fill="#111"/><circle class="pupil" cx="268" cy="81" r="4" fill="#111"/></g></g>
   <g class="org" id="o-arm" style="--g:#ff8a00"><path d="M290 150L360 112L410 150" stroke="#ff8a00" stroke-width="16" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M410 150l18 10M410 150l6 20" stroke="#ff8a00" stroke-width="7" stroke-linecap="round"/>
    ${m.id === 'mug' ? `<g class="when-done">${mug(418, 158)}</g>` : ''}</g>
   <g class="org" id="o-muscle" style="--g:#409cff"><circle cx="290" cy="150" r="10" fill="#409cff"/><circle cx="360" cy="112" r="10" fill="#409cff"/><circle cx="410" cy="150" r="8" fill="#409cff"/></g>
   <g class="org" id="o-math" style="--g:#a4b000"><rect x="170" y="215" width="44" height="22" rx="5" fill="#cddc39"/><text x="192" y="231" font-size="12" text-anchor="middle" font-weight="800" fill="#333">Ax=b</text></g>
  </g></g></svg>`;
}
function tag(x, y, s) { const q = s / 4; return `<rect x="${x}" y="${y}" width="${s}" height="${s}" fill="#fff"/><rect x="${x + q / 2}" y="${y + q / 2}" width="${s - q}" height="${s - q}" fill="#000"/><rect x="${x + q * 1.3}" y="${y + q * 1.3}" width="${q}" height="${q}" fill="#fff"/><rect x="${x + q * 2.2}" y="${y + q * 2}" width="${q * .8}" height="${q * .8}" fill="#fff"/>`; }
function mug(x, y) { return `<rect x="${x - 9}" y="${y - 10}" width="18" height="20" rx="3" fill="#d0021b"/><ellipse cx="${x + 10.5}" cy="${y}" rx="4.5" ry="5" fill="none" stroke="#d0021b" stroke-width="3"/>`; }

function animate(svg, cls, ms) { svg.classList.remove(cls); void svg.getBBox(); svg.classList.add(cls); setTimeout(() => svg.classList.remove(cls), ms); }

// ---------- mission ----------
function renderMission(m, daily) {
  const v = view = { m, daily, build: [], shown: [], current: -1, running: false, shelf: data.categories[0].id, result: null, expert: false, cancelled: false,
    cancel() { this.cancelled = true; } };
  $('#app').innerHTML = `<main class="mission">
    <header class="bar"><button class="iconbtn" id="back" aria-label="Back to missions">‹</button><h1>${daily ? 'Daily: ' : ''}${esc(m.name)}</h1>${starStr(P.stars[m.id] || 0)}</header>
    <div class="stagewrap">${robotSVG(m)}<span class="badge" id="count">0 plugged in</span></div>
    <div class="scroll" id="scroll"></div>
    <section class="toolbox" aria-label="Toolbox"><div class="tabs" role="tablist" id="tabs"></div><div class="shelfname" id="shelfname"></div><div class="shelf" id="shelf"></div>
      <div class="actions">${daily ? '' : '<button class="btn ghost" id="expert" aria-label="Show an expert build">💡</button>'}<button class="btn red" id="run">▶ Run mission</button></div></section>
  </main>`;
  $('#back').onclick = () => go('/');
  $('#run').onclick = () => run(v);
  $('#expert')?.addEventListener('click', () => { if (v.running) return; resetRun(v); v.build = [...m.expertBuild]; v.expert = true; play('snap'); buzz(15); redraw(v); });
  redraw(v);
  if (params.get('autoplay')?.startsWith(m.id + ':') && !daily) autoplay(v, params.get('autoplay').endsWith(':pass'));
}

function redraw(v) {
  const { m, daily } = v, svg = $('#robot');
  const on = new Set(v.build.map(k => ORGAN[E.lib(k).category]));
  for (const g of svg.querySelectorAll('.org')) g.classList.toggle('on', on.has(g.id.slice(2)));
  svg.classList.toggle('r-on', on.size > 0);
  $('#count').textContent = `${v.build.length} plugged in`;
  for (const r of svg.querySelectorAll('.room')) r.classList.toggle('on', svg.classList.contains('done') || +r.dataset.i < Math.floor(v.shown.filter(s => s.library).length / m.steps.length * 4));
  const fixBtn = '<br><button class="fixbtn" data-fix="1">Open the right shelf</button>';
  $('#scroll').innerHTML = `
    ${daily ? `<div class="banner"><b>Daily challenge · ${daily.title} ${dailyDone() ? '✓' : ''}</b><span>${esc(daily.summary)}</span></div>` : ''}
    <div class="hw"><span class="pill ${m.gpu ? 'gpu' : ''}">${m.gpu ? '⚡ GPU on board' : '▣ CPU only'}</span>${esc(m.subtitle)}</div>
    <p class="hwtext">${esc(m.hardware)}</p>
    ${v.expert ? `<div class="expert"><b>💡 One expert build (others work too)</b>${esc(m.why)}<br><b style="margin-top:6px">Press Run to watch it.</b></div>` : ''}
    <h3 class="sec">Mission steps</h3>
    <ol class="steps">${m.steps.map((s, i) => {
      const o = v.shown[i], cls = o ? (o.library ? 'ok' : 'bad') : v.current === i ? 'run' : '';
      const sub = o ? (o.library ? `<small style="color:${color(o.library)}">✓ ${esc(E.lib(o.library).name)}</small>` : `<small>${esc(o.tip)}</small>${fixBtn}`) : v.current === i ? '<small class="dim">checking…</small>' : '';
      return `<li class="${cls}" id="step${i}"><span class="n">${o ? (o.library ? '✓' : '✕') : i + 1}</span><span>${esc(s.label)}${sub}</span></li>`;
    }).join('')}</ol>
    <h3 class="sec">Plugged into the robot ${v.build.length && !v.running ? '<button class="linkbtn" id="clear">Clear</button>' : ''}</h3>
    <div class="tray">${v.build.length ? v.build.map(k => chip(k, '', true)).join('') : '<div class="empty">Nothing yet. Tap a library in the toolbox below to plug it in. Press and hold one to read what it does.</div>'}</div>
    <p class="note">${NOTE}</p>`;
  $('#clear')?.addEventListener('click', () => { resetRun(v); v.build = []; v.expert = false; play('unsnap'); redraw(v); });
  $('#scroll .fixbtn')?.addEventListener('click', () => openFix(v));
  bindChips($('#scroll .tray'), v);
  // toolbox
  $('#tabs').innerHTML = data.categories.map(c => {
    const n = v.build.filter(k => E.lib(k).category === c.id).length;
    return `<button class="tab" role="tab" style="--c:${c.color}" data-c="${c.id}" aria-selected="${v.shelf === c.id}">${SHORT[c.id]}${n ? `<span class="k">${n}</span>` : ''}</button>`;
  }).join('');
  for (const t of document.querySelectorAll('.tab')) t.onclick = () => { v.shelf = t.dataset.c; play('tap'); redraw(v); $('#shelf').scrollTop = 0; };
  $(`.tab[data-c="${v.shelf}"]`).scrollIntoView({ inline: 'center', block: 'nearest' });
  $('#shelfname').textContent = CAT[v.shelf].name;
  $('#shelf').innerHTML = data.libraries.filter(l => l.category === v.shelf).map(l => chip(l.id, v.build.includes(l.id) ? ' in' : '')).join('');
  bindChips($('#shelf'), v);
  $('#run').disabled = v.running;
  $('#run').textContent = v.running ? '⏳ Running…' : '▶ Run mission';
  if ($('#expert')) $('#expert').disabled = v.running;
}

function chip(k, extra = '', tray = false) {
  const l = E.lib(k);
  return `<button class="chip${extra}" style="--c:${color(k)}" data-k="${k}" aria-label="${esc(l.name)}${l.gpu === 1 ? ', needs an NVIDIA GPU' : ''}${tray ? ', tap to unplug' : ''}">${esc(l.name)}${l.gpu === 1 ? '<span class="g">GPU</span>' : ''}</button>`;
}

// tap toggles; press-and-hold opens the library page
function bindChips(root, v) {
  for (const c of root.querySelectorAll('.chip')) {
    let timer, held = false;
    c.addEventListener('pointerdown', () => { held = false; timer = setTimeout(() => { held = true; buzz(10); openLibrary(c.dataset.k); }, 450); });
    for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) c.addEventListener(ev, () => clearTimeout(timer));
    c.addEventListener('contextmenu', e => e.preventDefault());
    c.addEventListener('click', () => { if (!held) toggle(v, c.dataset.k); });
  }
}

function toggle(v, k) {
  if (v.running) return;
  resetRun(v);
  const i = v.build.indexOf(k);
  if (i >= 0) { v.build.splice(i, 1); play('unsnap'); buzz(8); }
  else {
    v.build.push(k); play('snap'); buzz(15);
    const g = $('#o-' + ORGAN[E.lib(k).category]);
    if (g) { g.classList.remove('snap'); void g.getBBox(); g.classList.add('snap'); }
  }
  redraw(v);
}

function resetRun(v) {
  v.shown = []; v.current = -1; v.result = null;
  const svg = $('#robot'); svg.classList.remove('done');
  for (const g of svg.querySelectorAll('.org')) g.classList.remove('go', 'fail');
  closeSheet();
}

function openFix(v) {
  const step = v.result?.failed; if (!step) return;
  const l = E.firstProvider(E.fixCapability(v.m, step.capability, v.build), v.m);
  closeSheet();
  if (l) { v.shelf = l.category; redraw(v); buzz(10); }
}

async function run(v) {
  if (v.running) return;
  resetRun(v); v.expert = false; v.running = true;
  const r = E.run(v.build, v.m), svg = $('#robot');
  buzz(20); redraw(v);
  for (const [i, o] of r.steps.entries()) {
    v.current = i; redraw(v);
    $('#step' + i)?.scrollIntoView({ block: 'center', behavior: 'smooth' });
    const organ = o.step.organ;
    animate(svg, 'act-' + organ, 600);
    await sleep(620);
    if (v.cancelled) return;
    v.shown.push(o);
    $('#o-' + organ)?.classList.add(o.library ? 'go' : 'fail');
    if (o.library) { play('step'); buzz(10); } else { play('fail'); buzz([40, 60, 80]); animate(svg, 'shake', 500); }
  }
  v.current = -1;
  if (r.gym) $('#o-gym').classList.add('go');
  if (r.passed) { svg.classList.add('done'); animate(svg, 'hop', 900); play('win'); buzz([20, 40, 20, 40, 60]); }
  const rec = record(P, r, v.m);
  let dailyMsg = null;
  if (v.daily) { const why = checkDaily(v.daily, v.build, r, E); dailyMsg = why ?? ''; if (!why) markDaily(P, new Date()); }
  save();
  v.result = r; v.running = false;
  redraw(v);
  if (r.passed) svg.classList.add('done');
  for (const g of ['go', 'fail']) r.steps.forEach(o => { if ((o.library ? 'go' : 'fail') === g) $('#o-' + o.step.organ)?.classList.add(g); });
  await sleep(r.passed ? 450 : 250);
  if (!v.cancelled) showResult(v, r, rec, dailyMsg);
}

function showResult(v, r, rec, dailyMsg) {
  const next = data.missions[data.missions.indexOf(v.m) + 1];
  const html = r.passed ? `
    <div class="score"><div class="bigstars" id="bigstars"><span>★</span><span>★</span><span>★</span></div><b>${r.score}</b></div>
    <p>Mission complete with ${r.used.length} libraries.${r.gym ? ' Practised in simulation first: +20.' : ' Tip: add a practice gym (simulator) for +20.'}</p>
    ${rec.newBest ? '<div class="gold">New best for this mission!</div>' : ''}
    ${r.notes.length ? `<ul class="notes">${r.notes.map(n => `<li>${esc(n)}</li>`).join('')}</ul>` : ''}`
    : `<p class="big">Mission stopped</p><p>The robot got stuck at “${esc(r.failed.label)}”.</p><div class="tip">💡 ${esc(r.steps.at(-1).tip)}</div>`;
  // on a failed run the later steps never ran, so "not needed" notes would mislead: shown only on a pass
  const fresh = rec.fresh.length ? `<div class="dim" style="font-size:12px;font-weight:800">New in your codex</div><div class="newlibs">${rec.fresh.map(k => chip(k)).join('')}</div>` : '';
  const daily = v.daily && dailyMsg !== null ? `<div class="dailyres" style="color:${dailyMsg ? 'var(--dim)' : 'var(--red)'}">${dailyMsg ? 'Daily rule not met: ' + esc(dailyMsg) : `🔥 Daily challenge done! Streak: ${streak(P, new Date())}`}</div>` : '';
  const primary = !r.passed ? '<button class="btn" id="r-fix">🔧 Open the right shelf</button>'
    : v.daily ? '<button class="btn" id="r-home">Back to missions</button>'
    : next ? `<button class="btn" id="r-next">Next: ${esc(next.name)} →</button>` : '<button class="btn" id="r-home">🏆 Campaign complete!</button>';
  openSheet(`${html}${fresh}${daily}<div class="row"><button class="btn ghost" id="r-close">${r.passed ? 'Tweak build' : 'Close'}</button>${primary}</div>`, { scrim: false });
  $('#r-close').onclick = closeSheet;
  $('#r-fix')?.addEventListener('click', () => openFix(v));
  $('#r-next')?.addEventListener('click', () => go('/m/' + next.id));
  $('#r-home')?.addEventListener('click', () => go('/'));
  if (r.passed) (async () => {
    const s = document.querySelectorAll('#bigstars span');
    for (let i = 0; i < r.stars; i++) { await sleep(i ? 260 : 150); s[i]?.classList.add('on'); play('star'); buzz(10); }
  })();
}

async function autoplay(v, pass) { // ?autoplay=dock:pass|fail (screenshots and demos)
  let b = [...v.m.expertBuild];
  if (!pass) { const r = E.run(b, v.m), k = r.steps[Math.floor(r.steps.length / 2)].library; b = b.filter(x => x !== k); }
  await sleep(500);
  for (const k of b) { if (v.cancelled) return; toggle(v, k); await sleep(110); }
  await sleep(350); run(v);
}

// ---------- sheets ----------
function openSheet(html, { scrim = true } = {}) {
  closeSheet();
  $('#sheet-root').innerHTML = `${scrim ? '<div class="scrim" id="scrim"></div>' : ''}<div class="sheet" role="dialog" aria-modal="${scrim}"><div class="grab"></div>${html}</div>`;
  $('#scrim')?.addEventListener('click', closeSheet);
}
function closeSheet() { $('#sheet-root').innerHTML = ''; }

function openLibrary(k) {
  const l = E.lib(k), c = CAT[l.category];
  const inM = data.missions.filter(m => m.expertBuild.includes(k)).map(m => m.name);
  const hw = l.gpu === 1 ? 'Needs an NVIDIA GPU' : l.gpu === 2 ? 'Runs best on a GPU (strongly recommended)' : 'Runs on a CPU';
  openSheet(`<div class="libsheet"><div class="cat" style="--c:${c.color};margin:0"><i></i><span class="dim">${esc(c.name)}</span></div>
    <h2>${esc(l.name)}</h2><p>${esc(l.blurb)}</p>
    <dl class="kv"><dt>Gives the robot</dt><dd>${l.provides.map(x => CAP[x] || x).join(', ')}</dd>
    ${l.needs.length ? `<dt>Needs first</dt><dd>${l.needs.map(x => CAP[x] || x).join(', ')}</dd>` : ''}
    <dt>Hardware</dt><dd>${hw}</dd>${inM.length ? `<dt>In the expert build for</dt><dd>${inM.map(esc).join(', ')}</dd>` : ''}</dl>
    <a class="btn red" style="width:100%;text-decoration:none" href="${episodeURL(l)}" target="_blank" rel="noopener">▶ Find its Robot Toolbox episode</a>
    <p class="note">Opens youtube.com/@wenzelrobotics. ${esc(l.name)} is not affiliated with Wenzel Robotics.</p></div>`);
}

function openAbout() {
  openSheet(`<a class="logo" href="${CHANNEL}" target="_blank" rel="noopener"><i></i>WENZEL ROBOTICS</a>
    <p>Build-a-Bot is a puzzle game from the Robot Toolbox series, a set of explainers on open-source robotics libraries: <a href="${CHANNEL}" target="_blank" rel="noopener">youtube.com/@wenzelrobotics</a>.</p>
    <div class="settings"><label>Sound <input type="checkbox" id="s-sound" ${S.sound ? 'checked' : ''}></label>
    <label>Vibration (Android) <input type="checkbox" id="s-hap" ${S.haptics ? 'checked' : ''}></label>
    <label>Show how to play <input type="checkbox" id="s-how" ${S.seenHowTo ? '' : 'checked'}></label></div>
    <p class="note">${NOTE} Library names belong to their projects. The robot, missions and scores are a simplified illustration and say nothing about how well any library performs. Progress is saved only on this device.</p>
    <button class="danger" id="reset">Reset progress</button>`);
  $('#s-sound').onchange = e => { S.sound = e.target.checked; save(); };
  $('#s-hap').onchange = e => { S.haptics = e.target.checked; save(); };
  $('#s-how').onchange = e => { S.seenHowTo = !e.target.checked; save(); renderHome(); openAbout(); };
  $('#reset').onclick = () => { if (confirm('Reset all stars, codex and streak?')) { P = newProgress(); save(); closeSheet(); renderHome(); toast('Progress reset'); } };
}

// ---------- codex ----------
function renderCodex() {
  const n = P.discovered.length;
  $('#app').innerHTML = `<main class="codex"><header class="bar"><button class="iconbtn" id="back" aria-label="Back">‹</button><h1>Codex ${n}/${data.libraries.length}</h1><span style="width:44px"></span></header>
    <div class="scroll"><p class="dim" style="font-size:13px;margin:0">Use a library in a passing run to unlock its page. Every library here has its own Robot Toolbox episode.</p>
    <div class="meter"><i style="width:${n / data.libraries.length * 100}%"></i></div>
    ${data.categories.map(c => `<div class="cat" style="--c:${c.color}"><i></i>${esc(c.name)}</div><div class="grid">${data.libraries.filter(l => l.category === c.id).map(l => {
      const known = P.discovered.includes(l.id);
      return `<button class="entry ${known ? '' : 'locked'}" style="--c:${c.color}" data-k="${l.id}" ${known ? '' : `aria-label="Undiscovered ${esc(c.name)} library"`}><b>${known ? esc(l.name) : '???'}</b><small>${known ? esc(l.blurb) : 'Not discovered yet'}</small></button>`;
    }).join('')}</div>`).join('')}
    <p class="note">${NOTE}</p></div></main>`;
  $('#back').onclick = () => go('/');
  for (const b of document.querySelectorAll('.entry')) b.onclick = () => { if (!b.classList.contains('locked')) openLibrary(b.dataset.k); else buzz(8); };
}

render();
if (params.get('autoplay') && route().name === 'home') { const id = params.get('autoplay').split(':')[0]; go('/m/' + id); }
