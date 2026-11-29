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
names=list(bones)[1:]
# Continuous anatomical fields avoid pulling disconnected folds and texture-island seams apart.
x,y,z=v.T;ab=np.abs(x)
def ease(a,b,p):
 f=np.clip((p-a)/(b-a),0,1);return f*f*(3-2*f)
def interp(z,zz,xx):return np.interp(z,zz,xx)
W={}
head=ease(.747,.795,z)
hairmask=(ease(.005,.078,y)*ease(.265,.39,z)*(1-ease(.81,.91,z)))
sleeve=ease(.315,.39,z)*(1-ease(.692,.742,z))*ease(interp(z,[.32,.40,.47,.55,.63,.70],[.168,.143,.135,.096,.079,.064])-.012,interp(z,[.32,.40,.47,.55,.63,.70],[.168,.143,.135,.096,.079,.064])+.012,ab)*(1-ease(-.003,.075,y))
remaining=1-head
W['Head']=head;W['Hair']=remaining*hairmask;remaining=remaining*(1-hairmask)
sleeveweight=remaining*sleeve;remaining=remaining*(1-sleeve)
for sg,side in [(1,'.L'),(-1,'.R')]:
 sw=sleeveweight*(x*sg>0)
 lower=1-ease(.524,.59,z);hand=(1-ease(.448,.481,z))*ease(.07,.12,-y)
 W['Hand'+side]=sw*lower*hand;W['Forearm'+side]=sw*lower*(1-hand);W['Arm'+side]=sw*(1-lower)
shoe=(1-ease(.06,.099,z))*(1-ease(.034,.081,abs(ab-.064)))*(1-ease(.045,.095,y))
dress=1-ease(.43,.569,z)
for sg,side in [(1,'.L'),(-1,'.R')]:
 ss=ease(-.082,.082,x*sg);W['Skirt'+side]=remaining*dress*(1-shoe)*ss
 W['Foot'+side]=remaining*dress*shoe*ease(-.014,.014,x*sg)
remaining=remaining*(1-dress)
chest=ease(.603,.684,z);neck=ease(.711,.753,z);sp=ease(.52,.608,z)
W['Neck']=remaining*neck;W['Chest']=remaining*(1-neck)*chest;W['Spine']=remaining*(1-neck)*(1-chest)*sp;W['Pelvis']=remaining*(1-neck)*(1-chest)*(1-sp)
for n in names:
 g=body.vertex_groups.new(name=n)
 if n not in W:continue
 quant=np.round(W[n]*255).astype(np.uint8);ids=np.flatnonzero(quant);order=ids[np.argsort(quant[ids])]
 for ch in np.split(order,np.flatnonzero(np.diff(quant[order]))+1):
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
   setr('Thigh'+side,thigh);setr('Shin'+side,shin);setr('Foot'+side,-.72*crouch-(.23*cos(ph) if gait else 0));setr('Skirt'+side,.34*thigh+.13*shin)
   lift=smooth(u) if name=='RaiseHand' else 1-smooth(u) if name=='LowerHand' else hold if name=='Wave' else 0
   armx=(step*(.56 if run else .33) if gait else -.13*crouch);outward=.07
   elbow=-(.42 if run else .11) if gait else 0
   if sg==-1:
    armx-=.47*lift;outward+=1.08*lift;elbow-=1.36*lift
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
bpy.context.preferences.filepaths.save_version=0;bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/'Shen_Original_Rig.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'Shen_Original_Rig.glb'),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_skins=True)
