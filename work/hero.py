import bpy,math as m
from mathutils import Vector,Quaternion
from pathlib import Path
from math import sin,cos,pi
S=bpy.context.scene;bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
def mat(n,c,met=0,r=.46):
 a=bpy.data.materials.new(n);a.diffuse_color=(*c,1);a.use_nodes=True;b=a.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=met;return a
skin=mat('杏仁肤',(.96,.64,.49));hair=mat('乌木发',(.048,.023,.021));strand=mat('茶褐发丝',(.093,.045,.031));jade=mat('豆青绫',(.36,.59,.49));teal=mat('碧色织带',(.13,.34,.28));milk=mat('月白绢',(.94,.84,.69));gold=mat('鎏金花丝',(.75,.47,.16),.72);rose=mat('淡粉花瓣',(.97,.64,.59));eye=mat('瞳仁',(.027,.012,.009),0,.15);amber=mat('琥珀虹膜',(.37,.146,.046),0,.21);lip=mat('胭脂',(.60,.19,.17));white=mat('珍珠',(.99,.94,.83),.12,.2)
parts=[]
def mesh(n,vs,fs,a,b):
 me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new(n,me);S.collection.objects.link(o);me.materials.append(a)
 for p in me.polygons:p.use_smooth=True
 parts.append((o,b));return o
def surf(n,fn,a,b,N=48,K=20):
 vs=[fn(i*2*pi/N,j/K) for j in range(K+1) for i in range(N)]
 fs=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(K) for i in range(N)]
 fs.extend([tuple(reversed(range(N))),tuple(range(K*N,(K+1)*N))]);return mesh(n,vs,fs,a,b)
def ell(n,p,d,a,b,rot=0):
 def fn(t,u):
  v=(u-.5)*pi;x=d[0]*cos(v)*cos(t);z=d[2]*sin(v);return(p[0]+x*cos(rot)+z*sin(rot),p[1]+d[1]*cos(v)*sin(t),p[2]+z*cos(rot)-x*sin(rot))
 return surf(n,fn,a,b,32,18)
def lock(n,pts,width,depth,a,b,tip=True):
 ps=list(map(Vector,pts))
 def fn(t,u):
  v=ps[0]*(1-u)**3+3*ps[1]*u*(1-u)**2+3*ps[2]*u*u*(1-u)+ps[3]*u**3
  tang=(ps[1]-ps[0])*(1-u)**2+2*(ps[2]-ps[1])*u*(1-u)+(ps[3]-ps[2])*u*u
  ax=tang.cross(Vector((0,1,0))).normalized();ay=tang.normalized().cross(ax);fac=(.09+.91*sin(pi*(.14+.86*u))**.65) if tip else 1
  return v+fac*(ax*width*cos(t)+ay*depth*sin(t))
 return surf(n,fn,a,b,12,18)
def flower(p,s,b):
 x,y,z=p
 for j in range(5):
  t=j*2*pi/5;ell('玉兰瓣',(x+s*.49*sin(t),y,z+s*.49*cos(t)),(s*.32,s*.21,s*.50),milk,b,t)
 ell('金花蕊',(x,y-.012,z),(s*.23,)*3,gold,b)
def bone(n,h,t,par=None):
 k=arm.edit_bones.new(n);k.head=h;k.tail=t
 if par:k.parent=arm.edit_bones[par]
arm=bpy.data.armatures.new('知微骨架');rig=bpy.data.objects.new('沈知微 · 动作骨架',arm);S.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
bone('Root',(0,0,0),(0,0,.18));bone('Hips',(0,0,.84),(0,0,1.03),'Root');bone('Chest',(0,0,1.03),(0,0,1.46),'Hips');bone('Head',(0,0,1.46),(0,0,2.2),'Chest');bone('Hair',(0,.24,1.89),(0,.32,.82),'Head');bone('Skirt',(0,0,1),(0,0,.30),'Hips')
for k,side in [(1,'.L'),(-1,'.R')]:
 def B(n,h,t,p):bone(n+side,(k*h[0],h[1],h[2]),(k*t[0],t[1],t[2]),p)
 B('Thigh',(.13,0,.86),(.13,0,.48),'Hips');B('Shin',(.13,0,.48),(.13,0,.13),'Thigh'+side);B('Foot',(.13,0,.13),(.13,-.16,.08),'Shin'+side)
 B('Arm',(.17,0,1.39),(.24,0,1.15),'Chest');B('Forearm',(.24,0,1.15),(.28,-.06,.91),'Arm'+side);B('Ribbon',(.32,.12,2.16),(.40,.21,1.45),'Head')
bpy.ops.object.mode_set(mode='OBJECT')
ell('面容',(0,-.018,1.875),(.367,.309,.414),skin,'Head');ell('颈',(0,0,1.47),(.117,.10,.16),skin,'Chest')
# hair cap: shorter facial hairline, deeper behind ears
def cap(t,u):
 ang=.014+u*(1.63+.55*sin(t)+.09*cos(3*t));return (.389*sin(ang)*cos(t),.012+.333*sin(ang)*sin(t),1.9+.409*cos(ang))
surf('分发发冠',lambda t,u:cap(t,1-u),hair,'Head')
for k,side in [(1,'.L'),(-1,'.R')]:
 ell('耳',(k*.344,-.01,1.84),(.055,.045,.084),skin,'Head')
 x=k*.144;y=-.287
 ell('眼白',(x,y,1.892),(.093,.039,.084),white,'Head');ell('琥珀眼',(x,y-.029,1.892),(.061,.022,.071),amber,'Head');ell('瞳孔',(x,y-.044,1.901),(.039,.012,.051),eye,'Head');ell('眼中光',(x-.015,y-.056,1.924),(.016,.006,.017),white,'Head')
 lock('上眼线',[(k*.055,-.31,1.905),(k*.10,-.35,1.994),(k*.209,-.318,1.98),(k*.247,-.256,1.917)],.011,.009,hair,'Head')
 lock('眉',[(k*.073,-.298,2.011),(k*.12,-.30,2.044),(k*.17,-.288,2.047),(k*.216,-.242,2.016)],.012,.009,strand,'Head')
 for j in range(4):
  q=j*.012;lock('鬓发',[(k*(.028+q),-.184+q,2.24+q),(k*.20,-.36,2.24),(k*(.25+q),-.30,2.02),(k*(.33+q),-.12,1.76+q)],.058,.032,hair if j%2==0 else strand,'Head')
 ell('盘髻',(k*.187,.157,2.232),(.197,.148,.148),hair,'Head',k*.35)
 for j in range(4):
  x=k*(.08+.078*j)
  lock('披发',[(x,.18,2.1),(x*1.65,.36,1.83),(x*.85,.31,1.12),(x*1.35,.38+.05*j,.66+.075*j)],.095,.073,hair if j%2==0 else strand,'Hair')
 flower((k*.318,-.058,2.195),.083,'Head');flower((k*.275,-.062,2.261),.044,'Head')
 lock('耳坠金线',[(k*.353,-.07,2.16),(k*.382,-.09,2.08),(k*.37,-.11,1.98),(k*.365,-.11,1.94)],.006,.006,gold,'Head',False)
 for j in range(3):ell('垂珠',(k*.365,-.11,2.039-.051*j),(.017,.015,.023),jade if j==2 else white,'Head')
 lock('丝绦',[(k*.30,.17,2.21),(k*.33,.22,2.02),(k*.47,.32,1.63),(k*.40,.4,1.24)],.033,.012,jade,'Ribbon'+side)
 ell('中裤',(k*.13,.0,.66),(.105,.10,.239),milk,'Thigh'+side);ell('绑腿',(k*.13,0,.30),(.082,.081,.207),milk,'Shin'+side);ell('绣履',(k*.13,-.055,.094),(.092,.147,.070),teal,'Foot'+side);ell('鞋底',(k*.13,-.055,.045),(.092,.147,.027),hair,'Foot'+side)
 ell('上袖',(k*.205,0,1.255),(.117,.114,.18),jade,'Arm'+side,-k*.24)
 def sleeve(t,u):
  rad=.14-.059*u;return(k*(.278-.04*u)+rad*cos(t),-.038+.035*u+rad*.87*sin(t),.957+.244*u-.043*cos(t)*k*(1-u))
 surf('广袖',sleeve,jade,'Forearm'+side);surf('袖缘',lambda t,u:sleeve(t,u*.19),milk,'Forearm'+side);ell('手',(k*.276,-.073,.938),(.054,.058,.08),skin,'Forearm'+side)
ell('鼻',(0,-.316,1.822),(.038,.034,.034),skin,'Head')
lock('唇',[(-.043,-.299,1.752),(-.019,-.314,1.742),(.020,-.314,1.742),(.043,-.299,1.753)],.008,.009,lip,'Head')
ell('交领短衫',(0,0,1.219),(.218,.15,.263),jade,'Chest')
for k in [-1,1]:lock('斜襟',[(k*.088,-.075,1.464),(k*.093,-.139,1.39),(-k*.047,-.157,1.276),(-k*.125,-.114,1.19)],.027,.012,milk,'Chest',False)
def skirt(t,u):
 r=(.386-.235*u)*(1+.041*cos(15*t));return(r*cos(t),r*.81*sin(t),.284+.806*u+.017*(1-u)*cos(15*t))
surf('百褶内裙',skirt,milk,'Skirt',90,24)
def coat(t,u):
 p=skirt(t,u);return(p[0]*1.05,p[1]*1.06,p[2]+.095*(1-u)+.068*(1-u)*cos(2*t))
surf('青绫外裳',coat,jade,'Skirt',90,24);surf('织金裙边',lambda t,u:coat(t,.025+.012*u),gold,'Skirt',90,2)
surf('束带',lambda t,u:(.176*cos(t),.141*sin(t),1.044+.075*u),teal,'Hips')
flower((.064,-.141,1.08),.041,'Hips')
for k in [-1,1]:
 lock('绣带',[(.065,-.147,1.08),(k*.07,-.183,.97),(k*.12,-.22,.80),(k*.13,-.24,.62)],.023,.009,milk,'Skirt',False)
 for j in range(5):
  t=-pi/2+k*(.48+.14*j);u=.15+.063*j;x,y,z=coat(t,u);flower((x,y-.011,z),.021,'Skirt')
# Merge material parts into a single skinned mesh; feather soft garment attachments
bpy.ops.object.select_all(action='DESELECT')
for o,b in parts:
 g=o.vertex_groups.new(name=b);g.add(range(len(o.data.vertices)),1,'REPLACE')
 if b in ['Skirt','Hair'] and not o.name.startswith('玉兰'):
  pn='Hips' if b=='Skirt' else 'Head';pg=o.vertex_groups.new(name=pn)
  for v in o.data.vertices:
   w=max(0,min(1,(v.co.z-(.76 if b=='Skirt' else 1.60))/(.30 if b=='Skirt' else .37)))
   if w:pg.add([v.index],w,'REPLACE');g.add([v.index],1-w,'REPLACE')
 o.select_set(True)
bpy.context.view_layer.objects.active=parts[0][0];bpy.ops.object.join();body=bpy.context.object;body.name='沈知微 · 汉服与发饰';body.parent=rig;mod=body.modifiers.new('肌肤与衣料蒙皮','ARMATURE');mod.object=rig;rig.show_in_front=True;arm.display_type='STICK'
S.render.fps=24;rig.animation_data_create()
for name,N in [('Walk',12),('Run',16),('Jump',12)]:
 act=bpy.data.actions.new(name);act.use_fake_user=True;rig.animation_data.action=act
 for i in range(N+1):
  t=2*pi*i/N;run=name=='Run';jump=name=='Jump';jr=[0,-.038,-.075,.05,.47,.89,1.08,.93,.62,.27,.01,-.05,0][i] if jump else 0
  crouch=([0,.45,.8,.14,.36,.64,.81,.76,.54,.30,.16,.64,0][i] if jump else 0)
  swing=sin(t)
  for pb in rig.pose.bones:
   n=pb.name;sg=1 if n.endswith('.L') else -1;phase=t+(0 if sg==1 else pi);a=0
   if n.startswith('Thigh'):a=-crouch if jump else -sin(phase)*(.80 if run else .46)
   elif n.startswith('Shin'):a=1.63*crouch if jump else (.06+max(0,-cos(phase))*(1.1 if run else .58))
   elif n.startswith('Foot'):a=-.65*crouch if jump else -.20*cos(phase)
   elif n.startswith('Arm'):a=.62*crouch if jump else sin(phase)*(.59 if run else .31)
   elif n.startswith('Forearm'):a=-.32-(.43 if run else .11)*(1+cos(phase))
   elif n=='Chest':a=.20*crouch if jump else (.15 if run else .025)
   elif n=='Hair' or n.startswith('Ribbon'):a=(.42*crouch if jump else (.37 if run else .10)+.075*sin(2*t-.6))
   elif n=='Skirt':a=(.26*crouch if jump else .07+.075*sin(t-.4))
   axis=pb.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0));pb.rotation_quaternion=Quaternion(axis,a);pb.keyframe_insert('rotation_quaternion',frame=i+1,group=n)
   if n=='Root':
    z=jr if jump else .025-(.032 if not run else .095)*cos(2*t)
    pb.location=pb.bone.matrix_local.to_3x3().inverted()@Vector((0,0,z));pb.keyframe_insert('location',frame=i+1,group=n)
rig.animation_data.action=bpy.data.actions['Walk'];S.frame_start=1;S.frame_end=12;S.frame_set(1)
# portrait stage
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.006));floor=bpy.context.object;floor.name='摄影棚地面';floor.data.materials.append(mat('暖宣纸',(.56,.49,.40)))
for p,power,size,color in [((-3,-4,5),430,4,(1,.86,.77)),((3,-2,3),240,3,(.80,.91,1)),((1,3,4),560,3,(1,.83,.66))]:
 bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=color;aim(o,(0,0,1.3))
bpy.ops.object.camera_add(location=(2.4,-5.8,2.48));cam=bpy.context.object;aim(cam,(0,0,1.18));cam.data.type='ORTHO';cam.data.ortho_scale=2.90;S.camera=cam
S.render.engine='CYCLES';S.cycles.samples=12;S.cycles.use_denoising=True;S.render.resolution_x=740;S.render.resolution_y=880;S.render.resolution_percentage=100
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False;area.spaces.active.shading.color_type='MATERIAL'
out=Path.cwd()/'outputs';S.render.filepath='//Shen_Zhiwei.png';bpy.ops.wm.save_as_mainfile(filepath=str(out/'Shen_Zhiwei.blend'));bpy.ops.render.render(write_still=True)
