// Pictures of falls, two rows each (from the side, from the front and above):
//   node tests/ragdoll-sheet.mjs out.png flat shoot:0.2:0.15 ...   (name : first picture : seconds between)
import fs from 'node:fs'; const G = new URL('../', import.meta.url).href;
const {testPark}=await import(G+'tests/ragdoll-world.mjs'); const {createWorld}=await import(G+'js/sim/world.js'); const {createRagdoll}=await import(G+'js/sim/ragdoll.js');
const {newPose}=await import(G+'js/core/rig.js'); const {v3,quat}=await import(G+'js/core/math.js'); const {Sheet,riding,posed}=await import(G+'tests/ragdoll-look.mjs');
const solid=testPark(), W=createWorld(solid); const Y=a=>quat.y(a);
const cases={
 flat:{at:[0,0,0],f:Y(0),v:[0,0,5],o:{cause:'slam'}},
 hang:{at:[0,0,0],f:Y(0),v:[0,0,6],o:{cause:'hang'}},
 slide:{at:[0,0,0],f:Y(0),v:[0,0,6],o:{cause:'slide'}},
 shoot:{at:[0,0,0],f:Y(0),v:[0,0,4],o:{cause:'shoot'}},
 stand:{at:[0,0,0],f:Y(0),v:[0,0,0.3],o:{cause:'slam'}},
 high:{at:[0,2.4,0],f:Y(0),v:[0,1,5],o:{cause:'air'}},
 vert:{at:[0,4.6,12.35],f:quat.mul(quat.x(-1.2),Y(0)),v:[0,0,-0.4],o:{cause:'air'}},
 coping:{at:[0,2.6,12.5],f:quat.mul(Y(Math.PI),quat.x(0.5)),v:[0,-0.5,-2.2],o:{cause:'hang'}},
 knees:{at:[0,2.0,12.2],f:quat.mul(quat.x(-1.0),Y(Math.PI)),v:[0,-3,-1.5],o:{cause:'knees'}, },
 stairs:{at:[14.5,1.6,-6.3],f:Y(0),v:[0,1,4.5],o:{cause:'slam'}},
 corner:{cam:[.8,0,.9],at:[-18.0,0.3,-18],f:Y(-2.5),v:[-4,0,-6],o:{cause:'slam'}},
 wall:{cam:[.5,0,.9],at:[-18.3,0.0,-15],f:Y(-1.57),v:[-8,0,0],o:{cause:'wall'}},
 wallrev:{cam:[.5,0,.9],at:[-18.9,0.0,-15],f:Y(-1.57),v:[2,0,0],o:{cause:'wall'}},
 steep:{cam:[1,0,-.3],at:[0,1.7,12.3],f:quat.mul(quat.x(-1.15),Y(0)),v:[0,1,.3],o:{cause:'shoot'}},
 rail:{at:[-4,0.45,0],f:Y(1.57),v:[2.5,0.5,0.2],o:{cause:'slam'}},
 railalong:{at:[-4,0.6,-2],f:Y(0),v:[0,0,4],o:{cause:'shoot'}},
 ledge:{at:[3,0.4,0],f:Y(1.57),v:[4,0,0],o:{cause:'hang'}},
 fast:{at:[0,1,0],f:Y(0),v:[0,-3,13],spin:6,o:{cause:'slam'}},
 bank:{at:[0,0.9,-11.3],f:quat.mul(quat.x(0.52),Y(0.3)),v:[0,0,1],o:{cause:'slide'}},
 out:{at:[0,0.6,0],f:Y(0),v:[0,0,3],o:{cause:'out'}},
};
const [,,out,...names]=process.argv; const cols=10, rows=names.length*2; const sh=new Sheet(cols,rows,200,170);
names.forEach((nm,r)=>{ let [n,t0,dt0]=nm.split(':'); t0=+t0||0; dt0=+dt0||0.13; const c=cases[n]; const R=createRagdoll({world:W,bus:{emit:(e,d)=>console.log(n,R.t.toFixed(2),e,d.v.toFixed(1),d.part)}});
 const p=riding(c.at,c.f,c.crouch||1); R.start(p,c.v,c.spin||0,c.o); const o=newPose(); let k=0; const st=[];
 for(let i=0;i<900&&k<cols;i++){ if(R.t>=t0+k*dt0-1e-4){ R.pose(o); o.board.p[1]=-99; const h=R.root; const dir=c.cam?v3.norm(c.cam):v3.norm(c.v[0]||c.v[2]?[c.v[0],0,c.v[2]]:[0,0,1]), sd=[dir[2],0,-dir[0]];
   for(const [j,e] of [[0,v3.add(v3.mul(sd,3.6),[0,0.7,0])],[1,v3.add(v3.add(v3.mul(sd,-2.2),v3.mul(dir,2.4)),[0,2,0])]]){ const at=[h[0],h[1],h[2]]; sh.view(k,r*2+j,v3.add(at,e),at,0.45); sh.park(solid,at); sh.skater(o);} st.push(R.stage+(R.settled?'*':'')); k++; }
   if(R.settled) R.t+=1/120; else R.step(1/120); }
 console.log(n,st.join(' '),'t',R.t.toFixed(2),JSON.stringify(R.lying.how));
});
fs.writeFileSync(out,sh.png());
