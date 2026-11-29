import bpy,numpy as np,math as m,heapq
from mathutils import Vector,Quaternion
from pathlib import Path
P=Path.cwd();out=P/'outputs';S=bpy.context.scene
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;bpy.ops.import_scene.gltf(filepath=str(Path.home()/'Downloads/20261128224250_ea061e30.glb'));body=next(x for x in S.objects if x.type=='MESH');body.name='沈知微 · 原作人物';me=body.data
arm=bpy.data.armatures.new('Shen Skeleton');rig=bpy.data.objects.new('沈知微 · Rig',arm);S.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
bones={}
def bone(n,h,t,p=None):
 b=arm.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=arm.edit_bones[p]
 bones[n]=(np.array(h),np.array(t))
bone('Root',(0,0,0),(0,0,.09));bone('Pelvis',(0,0,.40),(0,0,.55),'Root');bone('Spine',(0,0,.55),(0,0,.64),'Pelvis');bone('Chest',(0,0,.64),(0,-.016,.725),'Spine');bone('Neck',(0,-.016,.725),(0,-.025,.774),'Chest');bone('Head',(0,-.025,.774),(0,-.021,1.09),'Neck');bone('Hair',(0,.075,.84),(0,.157,.48),'Head')
for k,s in [(1,'.L'),(-1,'.R')]:
 def b(n,h,t,p):bone(n+s,(k*h[0],h[1],h[2]),(k*t[0],t[1],t[2]),p)
 b('Clavicle',(.01,0,.709),(.083,-.016,.694),'Chest');b('Arm',(.083,-.016,.694),(.122,-.046,.559),'Clavicle'+s);b('Forearm',(.122,-.046,.559),(.161,-.105,.467),'Arm'+s);b('Hand',(.161,-.105,.467),(.184,-.133,.42),'Forearm'+s)
 b('Thigh',(.061,-.004,.437),(.064,-.01,.232),'Pelvis');b('Shin',(.064,-.01,.232),(.064,.00,.065),'Thigh'+s);b('Foot',(.064,0,.065),(.064,-.107,.027),'Shin'+s)
 b('Skirt',(.09,0,.533),(.135,0,.10),'Pelvis')
bpy.ops.object.mode_set(mode='OBJECT');rig.show_in_front=True;arm.display_type='STICK';S.render.fps=24
def read(seq,prop,dim,dtype):
 a=np.empty(len(seq)*dim,dtype);seq.foreach_get(prop,a);return a.reshape(-1,dim)
v=read(me.vertices,'co',3,np.float32);edge=read(me.edges,'vertices',2,np.int32)
# Group nearby surface samples. Edges follow the original triangle graph.
grid,inv=np.unique(np.round(v/.0045).astype(np.int16),axis=0,return_inverse=True);nv=len(grid);q=grid.astype(float)*.0045
pairs=np.sort(inv[edge],axis=1);pairs=np.unique(pairs[pairs[:,0]!=pairs[:,1]],axis=0)
# Sample albedo to separate dark hair from ivory costume at welded contacts.
im=next(n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
uv=read(me.uv_layers.active.data,'uv',2,np.float32);vi=read(me.loops,'vertex_index',1,np.int32).ravel();pix=np.empty(im.size[0]*im.size[1]*4,np.float32);im.pixels.foreach_get(pix)
uvvert=np.empty((len(v),2),np.float32);uvvert[vi]=uv
iii=(np.floor(uvvert[:,0]*im.size[0]).astype(int)%im.size[0])+(np.floor(uvvert[:,1]*im.size[1]).astype(int)%im.size[1])*im.size[0]
lum=pix.reshape(-1,4)[iii,:3].mean(1);lum=np.bincount(inv,weights=lum)/np.bincount(inv)
del pix,uv,uvvert,vi,iii
x,y,z=q.T;absx=abs(x);dark=lum<.15
adj=[[] for _ in q];a,b=pairs.T;cost=np.linalg.norm(q[a]-q[b],axis=1)*(1+3.7*(dark[a]!=dark[b]))
for (a,b),c in zip(pairs,cost):adj[a].append((b,c));adj[b].append((a,c))
names=list(bones)[1:];ds=[]
def distance(n):
 h,t=bones[n];d=t-h;frac=np.clip(((q-h)@d)/(d@d),.09,.91);return np.linalg.norm(q-(h+frac[:,None]*d),axis=1)
for n in names:
 d=distance(n);kind=n.split('.')[0];side=1 if n.endswith('.L') else -1
 mask=np.ones(nv,bool)
 if kind=='Head':mask=(z>.784)&((z>.88)|(y<.04));d=np.minimum(d,.012)
 if kind=='Hair':mask=(z>.295)&(z<.86)&(dark)&((y>.05)|((absx>.17)&(y>-.033)));d=np.minimum(d,.017)
 if kind=='Neck':mask=(z>.725)&(z<.77)&(absx<.057)&(y<.035)
 if kind in ['Chest','Spine','Pelvis']:mask=(absx<.08)&(y<.082)&(z>.40)&(z<.73)
 if kind in ['Clavicle','Arm','Forearm','Hand']:
  mask=(x*side>.06)&(~dark)&(y<.036)&(z>.33)&(z<.73)
  if kind in ['Forearm','Hand']:mask&=(absx>.139)&((y<-.046)|(absx>.186))
  if kind=='Hand':mask&=(y<-.105)&(z>.412)&(z<.48)
 if kind in ['Thigh','Shin','Foot']:mask=(x*side>0)&(absx<.12)&(z<(.095 if kind!='Foot' else .078));d=np.minimum(d,.025) if kind=='Foot' else d
 if kind=='Skirt':
  mask=(x*side>=0)&(z>.082)&(z<.55)&(~dark)&~((z>.33)&(absx>.148)&(y<.02));d=np.minimum(.026,d)
 # regional seeds followed by shortest paths over surface, then soft blending at joints
 mask &= (d<(.087 if kind in ['Arm','Forearm','Chest','Spine','Pelvis'] else .060))
 idx=np.flatnonzero(mask)
 if not len(idx):idx=np.array([np.argmin(d)])
 dist=np.full(nv,1e4);dist[idx]=d[idx];queue=list(zip(dist[idx],idx));heapq.heapify(queue)
 while queue:
  val,i=heapq.heappop(queue)
  if val!=dist[i]:continue
  for j,c in adj[i]:
   val2=val+c
   if val2<dist[j]:dist[j]=val2;heapq.heappush(queue,(val2,j))
 ds.append(dist)
D=np.stack(ds,axis=1);ind=np.argsort(D,axis=1)[:,:4];dist=np.take_along_axis(D,ind,axis=1);weights=np.exp(-(dist-dist[:,:1])/.016);weights[weights<.018]=0;weights/=weights.sum(1)[:,None]
for j,n in enumerate(names):
 g=body.vertex_groups.new(name=n);vals=np.sum(weights*(ind==j),1);quant=np.round(vals[inv]*255).astype(np.uint8);ids=np.flatnonzero(quant);order=ids[np.argsort(quant[ids])];chunks=np.split(order,np.flatnonzero(np.diff(quant[order]))+1)
 for ch in chunks:
  if len(ch):g.add(ch.tolist(),float(quant[ch[0]])/255,'REPLACE')
body.parent=rig;mod=body.modifiers.new('骨骼蒙皮','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True
# angles expressed in armature space at rest, then keyed in each bone's local axes
from mathutils import Euler
from math import sin,cos,pi
actions=[('Walk',24),('Run',18),('Jump',32),('Crouch',36),('Wave',48),('RaiseHand',24),('LowerHand',24),('PickUp',52),('Bend',42),('LookUp',36),('Nod',32),('ShakeHead',40)]
rig.animation_data_create()
for name,N in actions:
 act=bpy.data.actions.new(name);act.use_fake_user=True;rig.animation_data.action=act;act.use_frame_range=True;act.frame_start=1;act.frame_end=N+1;act.use_cyclic=name in ['Walk','Run']
 for i in range(N+1):
  u=i/N;t=2*pi*u
  def smooth(x):x=max(0,min(1,x));return x*x*(3-2*x)
  hold=smooth(u/.33)*smooth((1-u)/.33);pose={};zoff=0
  def setr(n,x=0,y=0,z=0):pose[n]=(x,y,z)
  gait=name in ['Walk','Run'];run=name=='Run';jump=name=='Jump'
  crouch=hold if name=='Crouch' else .79*hold if name=='PickUp' else 0
  if jump:
   crouch=.68*max(0,1-abs(u-.19)/.19)+.57*max(0,1-abs(u-.86)/.14)
   air=min(1,max(0,(u-.25)/.52));zoff=.47*4*air*(1-air);crouch+=.38*sin(pi*air)
  lean=(.54*hold if name=='PickUp' else .81*hold if name=='Bend' else 0)+.30*crouch+(.13 if run else 0)
  setr('Spine',lean*.52);setr('Chest',lean*.48);setr('Hair',-.40*lean+(.13+.09*sin(2*t-.5) if gait else 0))
  hX= -.51*hold if name=='LookUp' else (.29*sin(2*t)*sin(pi*u) if name=='Nod' else -.18*lean)
  setr('Head',hX*.72,0,.46*sin(2*t)*sin(pi*u) if name=='ShakeHead' else 0);setr('Neck',hX*.28)
  for sg,side in [(1,'.L'),(-1,'.R')]:
   ph=t+(0 if sg==1 else pi);step=sin(ph)
   thigh=-.95*crouch-(step*(.85 if run else .51) if gait else 0);shin=1.77*crouch+((.10+max(0,-cos(ph))*(1.23 if run else .58)) if gait else 0)
   setr('Thigh'+side,thigh);setr('Shin'+side,shin);setr('Foot'+side,-.72*crouch-(.23*cos(ph) if gait else 0));setr('Skirt'+side,.60*thigh+.16*shin)
   lift=smooth(u) if name=='RaiseHand' else 1-smooth(u) if name=='LowerHand' else hold if name=='Wave' else 0
   armx=(step*(.56 if run else .33) if gait else -.13*crouch);outward=.07
   elbow=-(.42 if run else .11) if gait else 0
   if sg==-1:
    armx-=.47*lift;outward+=1.73*lift;elbow-=.82*lift
    if name=='PickUp':armx-=.61*hold;outward-=.19*hold;elbow-=.12*hold
    setr('Hand'+side,0,.26*sin(4*t)*hold if name=='Wave' else 0,-.08*lift)
   setr('Arm'+side,armx,-sg*outward);setr('Forearm'+side,elbow,-sg*.37*lift if sg==-1 else 0)
  zoff-=.205*(1-cos(.95*crouch))+.17*(1-cos(.82*crouch))
  if gait:zoff+=(.058 if run else .013)*(-cos(2*t))
  for pb in rig.pose.bones:
   basis=pb.bone.matrix_local.to_quaternion();rot=Euler(pose.get(pb.name,(0,0,0))).to_quaternion();pb.rotation_quaternion=basis.inverted()@rot@basis;pb.keyframe_insert('rotation_quaternion',frame=i+1,group=pb.name)
  root=rig.pose.bones['Root'];root.location=root.bone.matrix_local.to_quaternion().inverted()@Vector((0,0,zoff));root.keyframe_insert('location',frame=i+1,group='Root')
rig.animation_data.action=bpy.data.actions['Walk'];S.frame_end=24;S.frame_set(1);bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
from mathutils import Euler
for a in bpy.context.screen.areas:
 if a.type=='VIEW_3D':
  sp=a.spaces.active;sp.region_3d.view_distance=1.94;sp.region_3d.view_location=(0,0,.56);sp.region_3d.view_rotation=Euler((m.radians(84),0,.1)).to_quaternion();sp.shading.color_type='TEXTURE';sp.overlay.show_overlays=False
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/'Shen_Original_Rig.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'Shen_Original_Rig.glb'),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_skins=True)
