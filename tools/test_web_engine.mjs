// Headless tests for web/engine.js (same cases as the Swift core tests). Run: node tools/test_web_engine.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';
import { makeEngine, dailyFor, checkDaily, newProgress, isUnlocked, record, streak, markDaily } from '../web/engine.js';

const here = new URL('..', import.meta.url).pathname;
const data = JSON.parse(fs.readFileSync(here + 'web/game-data.json', 'utf8'));
const E = makeEngine(data);
let checks = 0;
const ok = (c, msg) => { checks++; assert.ok(c, msg); };
const eq = (a, b, msg) => { checks++; assert.deepEqual(a, b, msg); };

eq(data.libraries.length, 40); eq(data.missions.length, 7);
eq(new Set(data.categories.map(c => c.color)).size, 7);

for (const m of data.missions) {
  const r = E.run(m.expertBuild, m);
  ok(r.passed && r.score === 100 && r.stars === 3, `${m.id} expert build`);
  const e = E.run([], m);
  eq(e.steps[0].tip, 'Nothing plugged in can do this. Try ROS 2.', `${m.id} empty`);
  for (const k of m.expertBuild) if (E.lib(k).category !== 'sim') ok(!E.run(m.expertBuild.filter(x => x !== k), m).passed, `${m.id} passes without ${k}`);
}

const M = id => data.missions.find(m => m.id === id), dock = M('dock'), mug = M('mug');
let r = E.run(['ros2', 'robot_localization', 'slam_toolbox', 'nav2', 'apriltag', 'curobo'], dock);
eq(r.failed.capability, 'decide'); ok(r.notes.includes('cuRobo V2: needs an NVIDIA GPU, so it sits idle on this robot.'));
r = E.run(['ros2', 'robot_localization', 'nav2'], dock);
eq(r.steps.at(-1).tip, 'Nothing plugged in can do this. Try SLAM Toolbox or ORB-SLAM3 or RTAB-Map.');
r = E.run(['ros2', 'robot_localization', 'slam_toolbox', 'nav2', 'sam', 'foundationpose', 'moveit2'], mug);
eq(r.steps.at(-1).tip, "MoveIt 2 is plugged in but can't run yet: it needs OMPL or Tesseract.");
r = E.run(['ros2', 'robot_localization', 'cuvslam'], dock);
eq(r.steps.at(-1).tip, 'cuVSLAM needs an NVIDIA GPU, and this robot has none.');
r = E.run([...dock.expertBuild, 'eigen', 'mujoco'], dock);
ok(r.score === 88 && r.stars === 2); eq(r.notes[0], 'Eigen: already pulled in by robot_localization. No need to add it yourself.');
r = E.run(dock.expertBuild.filter(k => k !== 'gazebo'), dock); ok(r.score === 80 && r.stars === 2);
r = E.run([...dock.expertBuild, 'opencv', 'pcl', 'ceres', 'osqp', 'fcl', 'kdl', 'drake'], dock); ok(r.score === 60 && r.stars === 1);
eq(E.fixCapability(mug, 'arm', ['ros2', 'moveit2']), 'planner');

const seen = new Set();
for (let i = 0; i < 120; i++) {
  const day = new Date(2026, 11, 1 + i), d = dailyFor(day, E);
  seen.add(d.mission.id + '/' + d.rule);
  const b = d.rule === 'lean' ? d.mission.expertBuild.filter(k => E.lib(k).category !== 'sim')
    : d.rule === 'perfect' ? d.mission.expertBuild : E.solve(d.mission, l => l.gpu === 0);
  eq(checkDaily(d, b, E.run(b, d.mission), E), null, `${d.date} ${d.mission.id} ${d.rule}`);
}
ok(seen.size >= 10, 'daily variety');
eq(E.solve(mug, l => l.gpu === 0), null, 'mug has no CPU-only build');

const p = newProgress();
ok(isUnlocked(p, 0, data.missions) && !isUnlocked(p, 1, data.missions));
const res = record(p, E.run(dock.expertBuild, dock), dock);
ok(res.newBest && isUnlocked(p, 1, data.missions)); eq(res.fresh.length, dock.expertBuild.length);
for (let i = 0; i < 3; i++) markDaily(p, new Date(2026, 11, 5 + i));
eq(streak(p, new Date(2026, 11, 8)), 3); eq(streak(p, new Date(2026, 11, 9)), 0); eq(p.bestStreak, 3);

console.log(`ALL PASS (${checks} checks); daily variants: ${seen.size}`);
