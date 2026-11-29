exec(open('work/importhero.py',encoding='utf-8-sig').read().split('par=np.arange')[0])
q,inv=np.unique(np.round(v,5),axis=0,return_inverse=True);ee=inv[e]
# Link neighboring vertices over short horizontal slices to identify cloth shells, sleeves and toes
def groups(dz):
 band=np.floor(q[:,2]/dz).astype(int);a,b=ee.T;k=band[a]==band[b];a,b=a[k],b[k];p=np.arange(len(q),dtype=np.int32)
 while 1:
  u,w=p[a],p[b];k=u!=w
  if not np.any(k):break
  np.minimum.at(p,np.maximum(u[k],w[k]),np.minimum(u[k],w[k]))
  while np.any(p!=p[p]):p=p[p]
 return p
p=groups(.0375);ids,cnt=np.unique(p,return_counts=True)
for z in [.04,.11,.34,.43,.49,.56,.65]:
 print('Z',z)
 for n in ids[(q[ids,2]//.0375==int(z/.0375))&(cnt>350)]:
  loc=q[p==n];print(len(loc),loc[:,:2].min(0).round(2),loc[:,:2].max(0).round(2))
