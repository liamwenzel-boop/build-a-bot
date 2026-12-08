// Pulls the game data (CATS, L, M, EIGEN_USERS) out of the web game's index.html, read-only.
// Usage: node tools/extract_web_data.mjs "<path to index.html>"  -> prints JSON
import fs from 'node:fs';
const html = fs.readFileSync(process.argv[2], 'utf8');
const start = html.indexOf('const CATS=');
const end = html.indexOf('const $=id=>');
if (start < 0 || end < 0) throw new Error('data block not found');
const src = html.slice(start, end) + '\n;({CATS,L,M,EIGEN_USERS})';
const {CATS, L, M, EIGEN_USERS} = (0, eval)('(()=>{' + src.replace(/;\(\{CATS,L,M,EIGEN_USERS\}\)$/, 'return {CATS,L,M,EIGEN_USERS}') + '})()');
const out = {
  categories: Object.entries(CATS).map(([id, [name, color]]) => ({id, name, color})),
  libraries: L.map(r => ({id: r[0], name: r[1], category: r[2], provides: r[3], needs: r[4], gpu: r[5], blurb: r[6]})),
  eigenUsers: EIGEN_USERS,
  missions: M.map(m => ({id: m.id, name: m.n, subtitle: m.sub, gpu: m.gpu, hardware: m.hw,
    steps: m.steps.map(([label, capability, organ]) => ({label, capability, organ})), expertBuild: m.ref, why: m.why})),
};
process.stdout.write(JSON.stringify(out, null, 2) + '\n');
