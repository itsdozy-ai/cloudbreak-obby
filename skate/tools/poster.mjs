// Pictures for the game's page, taken inside the game: node tests/play.mjs <folder> 1200x630 tools/poster.mjs
export default async ({ page, go, shot }) => {
  await go(.5); await page.evaluate(() => { game.E.setQuality('high'); document.getElementById('load')?.remove(); document.getElementById('ui').style.display = 'none'; const d = document.createElement('div'); d.id = 'art'; d.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:9'; document.body.append(d);
    window.pic = async ({ id, t, pos, yaw, eye, at, fov, art = '', roll = 0 }) => {
      const { quat, v3 } = await import('/js/core/math.js'), { createSkater, loadSkater } = await import('/js/skater/index.js'), g = game; window.sk2 ||= createSkater(g.E, await loadSkater('assets/'));
      g.sim.respawn(0); g.anim.preview(null || g.rules.byId[id], 0); const p = g.anim.preview(g.rules.byId[id], t), q = quat.mul(quat.y(yaw), quat.z(roll)), o = v3.sub(pos, quat.rot(q, p.p[0]));
      const P = { p: p.p.map(x => v3.add(o, quat.rot(q, x))), q: p.q.map(x => quat.mul(q, x)), board: { p: v3.add(o, quat.rot(q, p.board.p)), q: quat.mul(q, p.board.q) } }; window.sk2.setPose(P, 0); window.sk2.nodes.lid1.visible = window.sk2.nodes.lid2.visible = false;
      const world = x => v3.add(pos, quat.rot(quat.y(yaw), x)); g.E.contacts(new Float32Array(0), 0); document.getElementById('art').innerHTML = art; g.E.resize(); for (let i = 0; i < 3; i++) g.E.render({ eye: world(eye), at: world(at), up: [0, 1, 0], fovY: fov, near: .05, far: 600, focus: pos }, .016, 3);
      return 1;
    }; });
  const shots = JSON.parse(process.env.SHOTS); const logo = await page.evaluate(async () => (await import('/js/ui/art.js')).logo());
  for (const s of shots) { console.log(await page.evaluate(a => window.pic(a), { ...s, art: (s.art || '').replace('LOGO', logo) })); await shot(s.name || s.id); }
};
