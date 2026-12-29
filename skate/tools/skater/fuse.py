import pickle,numpy as np
from scipy.optimize import least_squares
from scipy.sparse import lil_matrix
from scipy.spatial.transform import Rotation as R
D=pickle.load(open('det.pkl','rb'))
def neutral(o):
    b=o['b']; return b['jawOpen']<.12 and b['mouthPucker']<.75 and b['eyeBlinkLeft']<.75
fs=[f for f in D if f[1] in '34' and D[f]['s']>25 and neutral(D[f])]
# even out over the angles
fs.sort(key=lambda f:D[f]['e'][0]); 
bins={}
for f in fs: bins.setdefault((round(D[f]['e'][0]/8),round(D[f]['e'][1]/12)),[]).append(f)
pick=[]
for b in bins.values(): pick+=sorted(b,key=lambda f:-D[f]['s'])[:3]
pick+= [f for f in D if f.startswith('f4') and abs(D[f]['e'][0])>40][::3]
pick=sorted(set(pick)); print(len(pick),[ (f,int(D[f]['e'][0])) for f in pick])
# frame coordinates: x right in the picture, y down, z away -> head space: X left(+), Y up, Z forward
# the person's left is on the picture's right (unmirrored), so X = +x, Y=-y, Z=-z
def three(L): return np.c_[L[:,0],-L[:,1],-L[:,2]]
def align(A,B,w=None): # A->B similarity
    w=np.ones(len(A)) if w is None else w; w=w/w.sum(); a=(A*w[:,None]).sum(0); b=(B*w[:,None]).sum(0)
    H=((A-a)*w[:,None]).T@(B-b); U,S,V=np.linalg.svd(H); d=np.sign(np.linalg.det(V.T@U.T)); Q=V.T@np.diag([1,1,d])@U.T
    s=(S*[1,1,d]).sum()/(((A-a)**2).sum(1)*w).sum(); return s,Q,b-s*Q@a
front=[f for f in pick if abs(D[f]['e'][0])<8 and D[f]['e'][1]<16]
X=three(D[front[0]]['L']); X-=X.mean(0); X/=np.ptp(X[:,1])
for _ in range(10):
    acc=[]
    for f in pick:
        s,Q,t=align(three(D[f]['L']),X); acc.append(s*three(D[f]['L'])@Q.T+t)
    M=np.mean(acc,0); M-=M.mean(0); M/=np.ptp(M[:,1]); X=M
X0=X.copy()
# visible: normal of each point roughly from the centre of the head
C=np.array([0,0,X[:,2].min()-.15]); N=X-C; N/=np.linalg.norm(N,axis=1)[:,None]
W,H=720,1280; F=np.log(1100.)
cam=[];vis=[]
for f in pick:
    L=three(D[f]['L']); s,Q,t=align(X,L); d=np.exp(F)/s
    # camera space: x right, y up, looking down -z ; point = Q X + T
    c=L.mean(0)-s*0*t; m=(X@Q.T).mean(0); 
    T=np.array([(L[:,0].mean()-W/2)/s-m[0],(L[:,1].mean()+H/2)/s-m[1],-d-m[2]])
    cam.append(np.r_[R.from_matrix(Q).as_rotvec(),T]); vis.append(((N@Q.T)[:,2]>.18).astype(float))
cam=np.array(cam);vis=np.array(vis); n=len(pick);m=len(X)
obs=np.array([D[f]['L'][:,:2] for f in pick]); size=np.array([D[f]['size'] for f in pick])
def proj(c,f,X):
    P=np.einsum('nij,mj->nmi',R.from_rotvec(c[:,:3]).as_matrix(),X)+c[:,None,3:]
    k=np.exp(f)/-P[...,2:]; return np.concatenate([W/2+P[...,:1]*k,H/2-P[...,1:2]*k],-1)
def unpack(p): return p[:6*n].reshape(n,6),p[6*n],p[6*n+1:].reshape(m,3)
reg=.35
def res(p):
    c,f,X=unpack(p); r=(proj(c,f,X)-obs)/size[:,None,None]*100*vis[...,None]
    return np.r_[r.ravel(),((X-X0)*100*reg*np.sqrt(n/10)).ravel(),(f-F)*20]
J=lil_matrix((n*m*2+m*3+1,6*n+1+3*m),dtype=np.int8)
for i in range(n):
    J[i*m*2:(i+1)*m*2,i*6:i*6+6]=1
    for j in range(m): J[(i*m+j)*2:(i*m+j)*2+2,6*n+1+3*j:6*n+4+3*j]=1
J[:n*m*2,6*n]=1
for j in range(m*3): J[n*m*2+j,6*n+1+j]=1
J[-1,6*n]=1
p=np.r_[cam.ravel(),F,X0.ravel()]
r=least_squares(res,p,jac_sparsity=J.tocsr(),loss='soft_l1',f_scale=1.0,x_scale='jac',max_nfev=40,verbose=1)
c,f,X=unpack(r.x); e=np.linalg.norm(proj(c,f,X)-obs,axis=-1)/size[:,None]*100
print('focal',np.exp(f),'error % of width',(e*vis).sum()/vis.sum()); print({q:round((e[i]*vis[i]).sum()/vis[i].sum(),2) for i,q in enumerate(pick)})
print('moved',np.abs(X-X0).mean(0))
pickle.dump(dict(X=X,X0=X0,pick=pick,cam=c,f=np.exp(f)),open('fuse.pkl','wb'))
for name,i in dict(noseTip=1,browMid=9,top=10,chin=152,lipUp=0,lipLow=17,earR=234,earL=454,eyeRout=33,eyeRin=133,eyeLin=362,eyeLout=263,noseR=129,noseL=358,mouthR=61,mouthL=291).items(): print(name,X[i].round(3),X0[i].round(3))
