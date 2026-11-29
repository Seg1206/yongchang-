import bpy,math as m
from pathlib import Path
from mathutils import Vector,Quaternion,Euler
from math import sin,cos,pi
P=Path.cwd();S=bpy.context.scene;rig=next(o for o in S.objects if o.type=='ARMATURE');body=next(o for o in S.objects if o.type=='MESH');pb=rig.pose.bones;ad=rig.animation_data
body.hide_viewport=True
bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for side in ['.L','.R']:
 k=rig.data.edit_bones['Hand'+side];b=rig.data.edit_bones.new('Grip'+side);b.head=k.tail;b.tail=k.tail+Vector((0,-.027,0));b.parent=k;b.use_deform=False
bpy.ops.object.mode_set(mode='OBJECT')
def s(x):
 x=max(0,min(1,x));return x*x*(3-2*x)
def ramp(u,a,b):return s((u-a)/(b-a))
def rot(n,x=0,y=0,z=0):
 b=pb[n];q=b.bone.matrix_local.to_quaternion();b.rotation_quaternion=q.inverted()@Euler((x,y,z)).to_quaternion()@q
def update():bpy.context.view_layer.update()
def aim(n,v):
 b=pb[n];A=b.matrix.to_quaternion();D=(b.tail-b.head).rotation_difference(v);b.rotation_quaternion=b.rotation_quaternion@A.inverted()@D@A
def wrist(side,target,pole):
 a=pb['Arm'+side];b=pb['Forearm'+side];h=a.head.copy();ray=Vector(target)-h;d=min(max(.024,ray.length),a.length+b.length-.001);ray.normalize()
 norm=Vector(pole);norm-=ray*norm.dot(ray);norm.normalize()
 p=(d*d+a.length**2-b.length**2)/(2*d);joint=h+ray*p+norm*m.sqrt(max(0,a.length**2-p*p))
 aim(a.name,joint-h);update();aim(b.name,h+ray*d-b.head);update()
clips=[('GrabLedge',22),('ClimbBookEdge',48),('ClimbTableLeg',36),('DropFromHeight',32),('HoverFlight',48),('ShortGlide',38),('PushHeavy',40),('PullRope',42),('DodgeObstacle',24)]
for n,N in clips:
 act=bpy.data.actions.new(n);act.use_fake_user=True;ad.action=act;act.use_frame_range=True;act.frame_start=1;act.frame_end=N+1;act.use_cyclic=n in ['HoverFlight','PushHeavy','PullRope']
 last={}
 for f in range(N+1):
  u=f/N;t=2*pi*u;sw=sin(t);pulse=sin(pi*u)**2;off=Vector((0,0,0));lean=0;tilt=0;knee=.08;lag=0;reach=0
  if n=='GrabLedge':reach=ramp(u,0,.60);off.z=.14*sin(pi*u)-.035*ramp(u,.55,.86);knee=.18+.40*reach;lean=-.09*reach
  elif n=='ClimbBookEdge':
   up=ramp(u,0,.67);over=ramp(u,.49,.94);off.z=-.035+.34*up+.58*over;off.y=-.41*over;knee=.57+.45*sin(pi*u)-.58*over;lean=.67*sin(pi*u);reach=1-ramp(u,.45,.75)
  elif n=='ClimbTableLeg':off.z=.16*u;knee=.68;lean=.09
  elif n=='DropFromHeight':
   fall=ramp(u,.20,.76);hit=sin(pi*ramp(u,.72,1));off.z=.64*(1-fall)+.07*sin(pi*ramp(u,.12,.48))-.085*hit;off.y=-.25*ramp(u,.12,.79);knee=.1+.40*sin(pi*fall)+.72*hit;lean=.34*hit;lag=.27*sin(pi*fall)
  elif n=='HoverFlight':off.z=.15+.035*sw;knee=.27+.09*sw;lean=.06;lag=.12
  elif n=='ShortGlide':off=Vector((.06*sin(t),-.73*u,.41-.29*u+.03*sin(pi*u)));lean=.44+.10*pulse;knee=.43;tilt=.16*sw;lag=.35
  elif n=='PushHeavy':lean=.34+.08*sw;knee=.41+.07*sw;off.z=-.044+.01*cos(2*t)
  elif n=='PullRope':lean=-.19-.24*pulse;knee=.40+.31*pulse;off.y=.084*pulse;off.z=-.036-.06*pulse
  else:off.x=.45*ramp(u,.12,.84);knee=.10+.74*pulse;off.z=-.13*pulse;tilt=-.43*sin(t);lean=.25*pulse
  for b in pb:b.rotation_mode='QUATERNION';b.rotation_quaternion=Quaternion();b.location=(0,0,0);b.scale=(1,1,1)
  pb['Root'].location=pb['Root'].bone.matrix_local.to_quaternion().inverted()@off
  rot('Spine',lean*.50,tilt*.42);rot('Chest',lean*.50,tilt*.58);rot('Neck',-.24*lean);rot('Head',-.30*lean,-.22*tilt);rot('Hair',lag-.16*lean,.23*tilt)
  targets=[]
  for sg,side in [(1,'.L'),(-1,'.R')]:
   phase=t+(0 if sg==1 else pi);stride=sin(phase)
   leg=-knee;shin=1.72*knee;target=None;ar=-.19;spread=.12;el=-.26
   if n in ['GrabLedge','ClimbBookEdge']:
    anchor=Vector((sg*.143,-.193,.839))
    target=Vector((sg*.161,-.12,.466))+off
    target=target.lerp(anchor,reach);leg-=.48*(sg==1)*sin(pi*u);shin+=.43*(sg==1)*sin(pi*u)
   elif n=='ClimbTableLeg':
    # Alternate locked heights while the other wrist advances to its next hold.
    def handheight(w):
     cycle=m.floor(w);frac=w-cycle;return .16*(cycle+ramp(frac,.48,.96))
    target=Vector((sg*.114,-.185,.755+handheight(u+(0 if sg==1 else .5))))
    leg-=.40*stride;shin+=.28*stride
   elif n in ['PushHeavy','PullRope']:
    if n=='PushHeavy':target=Vector((sg*.098,-.254,.608));leg-=.33*stride;shin+=.17*stride
    else:target=off+Vector((sg*.034,-.24+.095*pulse,.639-.115*pulse+sg*.032));leg-=.21*sg
   elif n=='HoverFlight':ar=-.24+.09*stride;spread=.94+.16*sw;el=-.28;leg+=.20*sg
   elif n=='ShortGlide':ar=-.46;spread=1.22+.09*stride;el=-.14;leg+=.22*sg
   elif n=='DropFromHeight':spread=.19+.81*sin(pi*ramp(u,.15,.84));ar=-.42*sin(pi*u);leg+=.19*sg*pulse
   else:ar=-.23-sg*.54*pulse;spread=.20+(.5 if sg==-1 else .18)*pulse;leg+=sg*.21*pulse
   rot('Thigh'+side,leg,-sg*(.15*pulse if n=='DodgeObstacle' else .025));rot('Shin'+side,shin);rot('Foot'+side,-.73*knee);rot('Skirt'+side,.35*leg+.10*shin);pb['Skirt'+side].scale=(1+.04*knee,1-.17*knee,1+.05*knee)
   rot('Arm'+side,ar,-sg*spread);rot('Forearm'+side,el)
   if target is not None:targets.append((side,target,(sg*.75,.25,-1)))
  update()
  for side,target,pole in targets:wrist(side,target,pole)
  for b in pb:
   if b.name.startswith('Grip'):continue
   q=b.rotation_quaternion.copy()
   if b.name in last:q.make_compatible(last[b.name]);b.rotation_quaternion=q
   last[b.name]=q;b.keyframe_insert('rotation_quaternion',frame=f+1,group=b.name)
   if b.name=='Root':b.keyframe_insert('location',frame=f+1,group=b.name)
   if b.name.startswith('Skirt'):b.keyframe_insert('scale',frame=f+1,group=b.name)
body.hide_viewport=False;ad.action=bpy.data.actions['GrabLedge'];S.frame_start=1;S.frame_end=23;S.frame_set(1)
out=P/'outputs';bpy.ops.wm.save_as_mainfile(filepath=str(out/'Shen_Adventure_Rig.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'Shen_Adventure_Rig.glb'),export_format='GLB',export_animation_mode='ACTIONS',export_animations=True,export_force_sampling=True,export_def_bones=False)
