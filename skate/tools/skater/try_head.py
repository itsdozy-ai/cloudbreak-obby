import sys, pickle, cv2, numpy as np, hair, gear, save, head
S = sys.argv[1]; g = pickle.load(open(S + '/grid.pkl', 'rb')); nv, nu = g['P'].shape[:2]; uv = np.stack(np.meshgrid((np.arange(nu) * 1023 / (nu - 1) + .5) / 1024, (np.arange(nv) * 1023 / (nv - 1) + .5) / 1024), -1)
h, atlas = hair.make(g); cv2.imwrite(S + '/hair.png', atlas); print('hair triangles', len(h['index']))
parts = [dict(pos=g['P'], nor=np.nan_to_num(g['N'], nan=1.), uv=uv, index=save.grid_index(nv, nu), texture='skin.png', shine=.5), dict(pos=h['pos'], nor=h['nor'], uv=h['uv'], index=h['index'], texture='hair.png', cut=.45, shine=.15)]
for p in gear.make(1.803 + .013): print(p['name'], len(p['index'])); parts.append(dict(pos=p['pos'], nor=p['nor'], index=p['index'], color=p['color'].mean(0).tolist(), shine=2))
save.parts(S, 'h', parts)
