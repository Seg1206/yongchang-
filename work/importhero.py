import bpy,numpy as np
from pathlib import Path
P=Path.cwd();bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(Path.home()/'Downloads/20261128224250_ea061e30.glb'));S=bpy.context.scene;o=next(o for o in S.objects if o.type=='MESH');me=o.data
v=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',v);v=v.reshape(-1,3)
e=np.empty(len(me.edges)*2,np.int32);me.edges.foreach_get('vertices',e);e=e.reshape(-1,2)
par=np.arange(len(v),dtype=np.int32);_,first,inverse=np.unique(np.round(v,5),axis=0,return_index=True,return_inverse=True);par=first[inverse].astype(np.int32);aa,bb=e.T
while True:
 a,b=par[aa],par[bb];k=a!=b
 if not np.any(k):break
 np.minimum.at(par,np.maximum(a[k],b[k]),np.minimum(a[k],b[k]))
 while np.any(par!=par[par]):par=par[par]
ids,cnt=np.unique(par,return_counts=True);print('components',len(ids))
for i in np.argsort(-cnt)[:40]:
 vs=v[par==ids[i]];print(ids[i],cnt[i],vs.min(0).round(3),vs.max(0).round(3))
