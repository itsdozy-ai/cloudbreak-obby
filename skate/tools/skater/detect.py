import glob, numpy as np, cv2, mediapipe as mp, pickle
from mediapipe.tasks import python as P
from mediapipe.tasks.python import vision as V
from scipy.spatial.transform import Rotation as R
d=V.FaceLandmarker.create_from_options(V.FaceLandmarkerOptions(base_options=P.BaseOptions(model_asset_path='face.task'),output_face_blendshapes=True,output_facial_transformation_matrixes=True,num_faces=1))
im=cv2.imread('/root/.claude/uploads/2b42401c-f784-50ce-905f-b4cbfb4812dd/8021879b-image.jpg'); cv2.imwrite('photo.jpg',im[:,::-1])
out={}
for f in sorted(glob.glob('f[234]/*.jpg'))+['photo.jpg']:
    im=cv2.imread(f)
    r=d.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=cv2.cvtColor(im,cv2.COLOR_BGR2RGB).copy()))
    if not r.face_landmarks: continue
    h,w=im.shape[:2]
    L=np.array([[p.x*w,p.y*h,p.z*w] for p in r.face_landmarks[0]])
    M=np.array(r.facial_transformation_matrixes[0]); e=R.from_matrix(M[:3,:3]).as_euler('YXZ',degrees=True)
    x0,y0=L[:,:2].min(0).clip(0).astype(int); x1,y1=L[:,:2].max(0).astype(int)
    g=cv2.cvtColor(im[y0:y1,x0:x1],cv2.COLOR_BGR2GRAY); s=cv2.Laplacian(cv2.resize(g,(256,320)),cv2.CV_64F).var()
    b={c.category_name:c.score for c in r.face_blendshapes[0]}
    out[f]=dict(L=L,M=M,e=e,s=s,b=b,size=x1-x0)
pickle.dump(out,open('det.pkl','wb'))
for f,o in out.items():
    if f[3:6] and (f=='photo.jpg' or int(f[3:6])%6==1): print(f,'yaw %.0f pitch %.0f roll %.0f'%tuple(o['e']),'sharp %.0f size %d'%(o['s'],o['size']),{k:round(v,1) for k,v in o['b'].items() if v>.3 and k!='_neutral'})
