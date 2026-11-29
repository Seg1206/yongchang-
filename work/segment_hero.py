import sys
sys.path.insert(0,str(P/'work/rig_lib'))
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import maximum_flow,breadth_first_order
q,inv=np.unique(np.round(v/.0015).astype(np.int16),axis=0,return_inverse=True);q=q*.0015
e2=np.sort(inv[edge],axis=1);pairs=np.unique(e2[e2[:,0]!=e2[:,1]],axis=0);npnt=len(q);X,Y,Z=q.T;A=np.abs(X)
def segment(region,score):
 ids=np.flatnonzero(region);mp=np.full(npnt,-1,int);mp[ids]=np.arange(len(ids));k=region[pairs].all(1);a,b=mp[pairs[k]].T;src=len(ids);dst=src+1;ii=np.arange(src);pr=np.clip(score[ids],-1,1)
 cap=(250*np.clip(.0035/np.maximum(.0001,np.linalg.norm(q[pairs[k,0]]-q[pairs[k,1]],axis=1)),.6,2)).astype(int)
 rows=np.r_[a,b,np.full(src,src),ii];cols=np.r_[b,a,ii,np.full(src,dst)]
 graph=coo_matrix((np.r_[cap,cap,np.maximum(0,pr)*30,np.maximum(0,-pr)*30].astype(np.int32),(rows,cols)),shape=(dst+1,dst+1)).tocsr();fl=maximum_flow(graph,src,dst);res=(graph-fl.flow).tocsr();res.eliminate_zeros();reach=breadth_first_order(res,src,directed=True,return_predecessors=False);r=np.zeros(npnt,bool);r[ids[reach[reach<src]]]=True;return r[inv]
# The shoes are offset in the source pose; isolate their surfaces below the hem.
shoe_center=np.where(X>.044,.106,-.019)
footmask=segment(Z<.16,np.minimum.reduce([(.112-Z)/.025,(.039-abs(X-shoe_center))/.013,(Y+.184)/.014,(-.029-Y)/.014])+np.where(Z<.055,3,0))
arm_limit=np.interp(Z,[.31,.37,.44,.50,.57,.64,.7,.74],[.20,.155,.131,.112,.085,.077,.091,.13])
armmask=segment((Z>.305)&(Z<.758),np.minimum.reduce([(A-arm_limit)/.025,(.025-Y)/.037,(.746-Z)/.018,(Z-.312)/.022]))
# Free tiny fused contact strips while preserving the UVs and the source material.
labels=np.where(footmask,2+(x>.044),np.where(armmask&(z<.595),4+(x>0),0))
faces=read(me.loops,'vertex_index',1,np.int32).reshape(-1,3)
t=labels[faces];cross=(t.max(1)!=t.min(1))&((z[faces].max(1)<.15)|((z[faces].max(1)<.59)&(z[faces].min(1)>.302)))
sleeve=armmask.astype(np.float32)*(1-ease(.645,.74,z))+sleeve*ease(.645,.74,z)
