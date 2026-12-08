// Game logic: the browser game's working(), why() and run(), unchanged in behaviour,
// plus the app's progress, daily challenge and solver. No DOM here, so node can test it.

export function makeEngine(data) {
  const LIB = Object.fromEntries(data.libraries.map(l => [l.id, l]));
  const lib = k => LIB[k];
  const blocked = (l, m) => l.gpu === 1 && !m.gpu;

  // which plugged-in libraries can actually work on this robot (build order kept)
  function working(build, m) {
    const w = build.filter(k => !blocked(lib(k), m));
    for (let changed = true; changed;) {
      changed = false;
      for (const k of [...w]) {
        if (!w.includes(k)) continue;
        if (lib(k).needs.some(c => !w.some(j => j !== k && lib(j).provides.includes(c)))) {
          w.splice(w.indexOf(k), 1); changed = true;
        }
      }
    }
    return w;
  }

  const options = (c, m, n) => data.libraries.filter(l => l.provides.includes(c) && !blocked(l, m)).slice(0, n).map(l => l.name).join(' or ');

  function why(m, cap, build, w) {
    const cands = build.filter(k => lib(k).provides.includes(cap));
    if (!cands.length) return `Nothing plugged in can do this. Try ${options(cap, m, 3)}.`;
    const l = lib(cands[0]);
    if (blocked(l, m)) return `${l.name} needs an NVIDIA GPU, and this robot has none.`;
    const miss = l.needs.filter(c => !w.some(j => lib(j).provides.includes(c)));
    return `${l.name} is plugged in but can't run yet: it needs ${miss.map(c => options(c, m, 2)).join(', plus ')}.`;
  }

  function run(build, m) {
    const w = working(build, m), used = [];
    const add = k => {
      if (used.includes(k)) return;
      used.push(k);
      for (const c of lib(k).needs) { const j = w.find(x => x !== k && lib(x).provides.includes(c)); if (j) add(j); }
    };
    const steps = []; let failed = null;
    for (const step of m.steps) {
      const k = w.find(x => lib(x).provides.includes(step.capability));
      if (k) { add(k); steps.push({ step, library: k }); }
      else { steps.push({ step, library: null, tip: why(m, step.capability, build, w) }); failed = step; break; }
    }
    const gym = build.find(k => lib(k).category === 'sim' && w.includes(k)) || null;
    if (gym && !used.includes(gym)) used.push(gym);
    const extra = build.filter(k => !used.includes(k));
    const eigenBy = used.filter(k => data.eigenUsers.includes(k));
    const notes = extra.map(k => {
      const l = lib(k);
      if (k === 'eigen' && eigenBy.length) return `Eigen: already pulled in by ${eigenBy.slice(0, 2).map(x => lib(x).name).join(' and ')}. No need to add it yourself.`;
      if (blocked(l, m)) return `${l.name}: needs an NVIDIA GPU, so it sits idle on this robot.`;
      if (l.category === 'sim') return `${l.name}: one practice gym is enough for this score.`;
      return `${l.name}: not needed for this mission.`;
    });
    let score = 0, stars = 0;
    if (!failed) { score = Math.max(60, 80 + (gym ? 20 : 0) - 6 * extra.length); stars = score >= 95 ? 3 : score >= 80 ? 2 : 1; }
    return { steps, failed, used, gym, notes, score, stars, passed: !failed };
  }

  // the capability to add next to fix a failed step (opens the right shelf)
  function fixCapability(m, cap, build) {
    const w = working(build, m);
    const k = build.find(x => lib(x).provides.includes(cap));
    if (!k || blocked(lib(k), m)) return cap;
    return lib(k).needs.find(c => !w.some(j => lib(j).provides.includes(c))) || cap;
  }
  const firstProvider = (cap, m) => data.libraries.find(l => l.provides.includes(cap) && !blocked(l, m));

  // some passing build obeying `allowed`, or null (proves a daily challenge is solvable)
  function solve(m, allowed, maxSize = 12) {
    const pool = data.libraries.filter(l => allowed(l) && !blocked(l, m) && l.category !== 'sim').map(l => l.id);
    const search = build => {
      const r = run(build, m);
      if (r.passed) return build;
      if (build.length >= maxSize) return null;
      const w = working(build, m);
      let missing = [];
      if (r.failed && !w.some(x => lib(x).provides.includes(r.failed.capability))) {
        const stuck = build.find(x => lib(x).provides.includes(r.failed.capability) && !w.includes(x));
        missing = stuck ? lib(stuck).needs.filter(c => !w.some(x => lib(x).provides.includes(c))) : [r.failed.capability];
      }
      const cap = missing[0]; if (!cap) return null;
      for (const k of pool) if (!build.includes(k) && lib(k).provides.includes(cap)) { const f = search([...build, k]); if (f) return f; }
      return null;
    };
    return search([]);
  }

  return { data, lib, working, why, run, fixCapability, firstProvider, solve };
}

// ---------- daily challenge ----------
export const RULES = {
  lean: { title: 'Lean build' },
  cpuOnly: { title: 'CPU only' },
  perfect: { title: 'Perfect run' },
};

export const dayKey = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;

export function dailyFor(date, E) {
  const key = dayKey(date);
  // FNV-1a, so everyone gets the same challenge on the same date
  let h = 0x811c9dc5;
  for (const ch of key) { h ^= ch.charCodeAt(0); h = Math.imul(h, 0x01000193) >>> 0; }
  const ms = E.data.missions, m = ms[h % ms.length];
  const rules = ['lean', 'perfect'];
  if (m.gpu && E.solve(m, l => l.gpu === 0)) rules.push('cpuOnly');
  const rule = rules[(h >>> 16) % rules.length];
  const limit = m.expertBuild.filter(k => E.lib(k).category !== 'sim').length;
  const summary = rule === 'lean' ? `Pass using ${limit} libraries or fewer.`
    : rule === 'cpuOnly' ? 'Pass without any library that needs a GPU.'
    : 'Pass with 3 stars: a practice gym and nothing extra.';
  return { date: key, mission: m, rule, limit, title: RULES[rule].title, summary };
}

// null = rule met, otherwise why not
export function checkDaily(d, build, r, E) {
  if (!r.passed) return 'The mission has to pass first.';
  if (d.rule === 'lean') return build.length <= d.limit ? null : `You used ${build.length} libraries; the limit is ${d.limit}.`;
  if (d.rule === 'cpuOnly') {
    const g = build.map(E.lib).filter(l => l.gpu >= 1);
    return g.length ? `${g.map(l => l.name).join(', ')} leans on a GPU.` : null;
  }
  return r.stars === 3 ? null : `That run earned ${r.stars} stars; you need 3.`;
}

// ---------- progress ----------
export const newProgress = () => ({ stars: {}, discovered: [], runs: 0, dailyDone: [], bestStreak: 0 });

export const isUnlocked = (p, i, missions) => i === 0 || (p.stars[missions[i - 1].id] || 0) > 0;

export function record(p, r, m) {
  p.runs++;
  if (!r.passed) return { newBest: false, fresh: [] };
  let newBest = false;
  if (r.stars > (p.stars[m.id] || 0)) { p.stars[m.id] = r.stars; newBest = true; }
  const fresh = r.used.filter(k => !p.discovered.includes(k));
  p.discovered.push(...fresh);
  return { newBest, fresh };
}

// consecutive days up to today (or yesterday, so the streak survives until you play today)
export function streak(p, today) {
  const done = new Set(p.dailyDone), d = new Date(today);
  if (!done.has(dayKey(d))) d.setDate(d.getDate() - 1);
  let n = 0;
  while (done.has(dayKey(d))) { n++; d.setDate(d.getDate() - 1); }
  return n;
}

export function markDaily(p, date) {
  const k = dayKey(date);
  if (!p.dailyDone.includes(k)) p.dailyDone.push(k);
  p.bestStreak = Math.max(p.bestStreak, streak(p, date));
}
