// Fails if the app's game-data.json drifts from the web game's data.
// Usage: node tools/check_web_parity.mjs "<path to web index.html>"
import fs from 'node:fs'; import {execFileSync} from 'node:child_process'; import assert from 'node:assert/strict';
const here = new URL('..', import.meta.url).pathname;
const web = JSON.parse(execFileSync('node', [here + 'tools/extract_web_data.mjs', process.argv[2]], {encoding: 'utf8'}));
const app = JSON.parse(fs.readFileSync(here + 'BuildABot/Resources/game-data.json', 'utf8'));
assert.deepEqual(app.categories, web.categories, 'categories differ');
assert.deepEqual(app.libraries, web.libraries, 'libraries differ');
assert.deepEqual(app.eigenUsers, web.eigenUsers, 'eigenUsers differ');
for (const wm of web.missions) {
  const am = app.missions.find(m => m.id === wm.id); assert.ok(am, 'missing mission ' + wm.id);
  const {origin, ...rest} = am; assert.equal(origin, 'web'); assert.deepEqual(rest, wm, 'mission differs: ' + wm.id);
}
const ids = new Set(app.libraries.map(l => l.id));
for (const m of app.missions) for (const k of m.expertBuild) assert.ok(ids.has(k), m.id + ': unknown lib ' + k);
console.log(`parity OK: ${app.libraries.length} libraries, ${web.missions.length} web missions identical, ${app.missions.length - web.missions.length} app-only missions`);
