import bpy, math as m, random, os
from mathutils import Vector
from pathlib import Path
R=random.Random(15)
P=Path.cwd(); out=P/'outputs'; S=bpy.context.scene
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
def mat(n,col,metal=0,rough=.43,tex=None,emit=0):
 a=bpy.data.materials.new(n);a.use_nodes=True;t=a.node_tree;b=next(i for i in t.nodes if i.type=='BSDF_PRINCIPLED')
 for k,v in [('Base Color',(*col,1)),('Roughness',rough),('Metallic',metal),('Emission Color',(*col,1)),('Emission Strength',emit)]:b.inputs[k].default_value=v
 if tex:
  q=t.nodes.new('ShaderNodeTexImage');q.image=bpy.data.images.load(str(P/'work/maps'/f'{tex}.png'),check_existing=True);t.links.new(q.outputs[0],b.inputs['Base Color'])
  if emit:t.links.new(q.outputs[0],b.inputs['Emission Color'])
 return a
wood=mat('Polished rosewood',(.16,.045,.019),tex='wood'); gold=mat('Brushed brass',(.61,.33,.095),.76);ink=mat('Inkstone',(.019,.015,.021),.15,.23); jade=mat('Celadon',(.25,.55,.43),.12,.19);paper=mat('Rice paper',(.78,.62,.39));blue=mat('Indigo',(.025,.088,.14));pink=mat('Cherry petals',(.95,.34,.48));cream=mat('Ivory petals',(.99,.78,.65));silk=mat('Plum embroidery',(.9,.85,.7),tex='silk');cloth=mat('Brocade',(.35,.57,.53),tex='fabric'); lamp=mat('Painted glowing silk',(1,.6,.21),tex='lamp',emit=.8)
maps={n:mat(n,(.5,.4,.3),tex=n) for n in ['drawer','door','pot','book','bed','screen']}
def end(n,a):
 o=bpy.context.object;o.name=n;o.data.materials.append(a);return o
def box(n,p,d,a=wood):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=end(n,a)
 for v in o.data.vertices:
  for i in range(3):v.co[i]*=d[i]
 mod=o.modifiers.new('Hand rounded edges','BEVEL');mod.width=min(.024,min(d)*.12);mod.segments=2;o.modifiers.new('Normals','WEIGHTED_NORMAL');return o
def cyl(n,p,r,h,a,N=48,r2=None):
 bpy.ops.mesh.primitive_cone_add(vertices=N,radius1=r,radius2=r if r2 is None else r2,depth=h,location=p);return end(n,a)
def ball(n,p,d,a):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=p);o=end(n,a);o.scale=d
 for f in o.data.polygons:f.use_smooth=True
 return o
def rod(n,a,b,r,ma):
 a,b=Vector(a),Vector(b);o=cyl(n,(a+b)/2,r,(a-b).length,ma,12);o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
def ring(n,p,r,w,a):
 bpy.ops.mesh.primitive_torus_add(location=p,major_radius=r,minor_radius=w,major_segments=80,minor_segments=12,rotation=(m.pi/2,0,0));return end(n,a)
def plaque(n,p,w,h,a):
 bpy.ops.mesh.primitive_plane_add(size=1,location=p,rotation=(m.pi/2,0,0));o=end(n,a);o.scale=(w,h,1)
def table(n,x,y,w,d,h):
 box(n,(x,y,h-.06),(w,d,.12))
 for u in [-1,1]:
  for v in [-1,1]:
   X=x+u*(w/2-.1);Y=y+v*(d/2-.1);box(n+' foot',(X,Y,h/2),(.13,.13,h));box('Brass shoe',(X,Y,.09),(.15,.15,.1),gold)
def drawer(x,y,z,w,h):
 box('Panel',(x,y,z),(w,.12,h));plaque('Carved relief',(x,y-.062,z),w*.96,h*.92,maps['drawer']);ring('Drop pull',(x,y-.09,z-.025),min(.052,h*.18),.009,gold)
def vase(x,y,z,s,a=jade):
 ball('Glazed belly',(x,y,z+.18*s),(.19*s,.19*s,.21*s),a);cyl('Flared neck',(x,y,z+.37*s),.075*s,.18*s,a,r2=.113*s)
def bloom(x,y,z,s):
 for j in range(5):
  t=j*1.257;ball('Petal',(x+s*.55*m.cos(t),y,z+s*.55*m.sin(t)),(s*.49,s*.24,s*.48),pink if j%3 else cream)
 ball('Pollen',(x,y-.015,z),(s*.18,)*3,gold)
def bouquet(x,y,z,s):
 for i in range(5):
  dx=R.uniform(-.7,.7)*s;dz=R.uniform(.5,1)*s;b=(x+dx,y+R.uniform(-.1,.1),z+dz);rod('Flowering branch',(x,y,z),b,.013*s,wood)
  for k in range(3):
   t=.5+.24*k;X=x+dx*t+.09*s*(-1)**k;Z=z+dz*t;rod('Twig',(x+dx*t,y,Z),(X,y,Z+.06*s),.007*s,wood);bloom(X,y,Z+.06*s,.065*s)
def book(x,y,z,s):
 box('Folded folios',(x,y,z+.036*s),(.49*s,.34*s,.072*s),paper)
 for h in [0,.078]:box('Indigo cover',(x,y,z+h*s),(.51*s,.36*s,.012*s),blue)
 bpy.ops.mesh.primitive_plane_add(size=1,location=(x,y,z+.086*s));o=end('Yongchang gazetteer',maps['book']);o.scale=(.51*s,.36*s,1)
def lantern(x,y,z,s):
 cyl('Six painted panels',(x,y,z+.4*s),.31*s,.66*s,lamp,6)
 for h in [.06,.72,.8]:cyl('Hexagonal cornice',(x,y,z+h*s),.355*s,.07*s,wood,6)
 cyl('Faceted roof',(x,y,z+.89*s),.38*s,.16*s,wood,6,.12*s)
 for i in range(6):
  t=i*m.pi/3;rod('Lantern rib',(x+.31*s*m.sin(t),y+.31*s*m.cos(t),z),(x+.31*s*m.sin(t),y+.31*s*m.cos(t),z+.76*s),.022*s,gold)
# room
for j in range(25):box('Floorboard',(0,-6+j*.51,-.055),(17,.506,.11))
box('Jade carpet',(0,-.3,.013),(7.4,4.3,.025),cloth)
for w,d in [(7.25,4.17),(7.05,3.97)]:
 for sg in [-1,1]:
  box('Woven border',(0,-.3+sg*d/2,.031),(w,.034,.009),paper);box('Woven border',(sg*w/2,-.3,.031),(.034,d,.009),paper)
plaque('Spring garden beyond window',(1,5.1,2.9),11,6.2,mat('Courtyard',(.8,.7,.5),tex='view',emit=.6))
ring('Moon window',(2.75,3.7,2.65),1.68,.11,wood)
for x in [-5.8,-3.7,-1.6,.55,5.15,6.5]:box('Column',(x,3.7,2.45),(.22,.26,4.9))
for z in [.66,4.4,4.65]:box('Lintel',(0,3.7,z),(14,.3,.17))
for x in [.7,.88,1.06,4.48,4.66,4.84]:box('Window lattice',(x,3.69,2.5),(.046,.1,3.8))
for x in [-5.4,-3.55,-1.7,6]:
 box('Bookcase back',(x,3.52,2),(1.82,.12,4))
 for sg in [-1,1]:box('Stile',(x+sg*.9,3.22,2),(.09,.62,4))
 for j in range(5):
  z=.3+j*.75;box('Shelf',(x,3.2,z),(1.89,.65,.09))
  for k in range(10):
   h=R.uniform(.42,.66);X=x-.76+k*.166;box('Bound volume',(X,3.17,z+.05+h/2),(.144,.38,h),R.choice([paper,blue,wood]));box('Spine label',(X,2.971,z+h*.76),(.069,.012,.15),paper)
# display cabinet
x=-4.12;y=.99
box('Cabinet',(x,y,.45),(2.96,.68,.84))
for i in range(3):drawer(x+(i-1)*.94,y-.37,.46,.91,.57)
ring('Moon display frame',(x,y,2.13),1.35,.09,wood)
for j,(off,z,w) in enumerate([(-.38,1.42,1.65),(.18,2.08,2.48),(.15,2.76,1.93)]):
 box('Staggered display shelf',(x+off,y,z),(w,.47,.07));box('Divider',(x+off+w*.32,y,z+.29),(.06,.43,.58));vase(x+off-.37,y,z+.05,.93);book(x+off+.15,y,z+.05,.79)
for X in [-2.72,-2.15]:rod('Ladder rail',(X,1.15,.03),(X,2.32,2.96),.045,wood)
for i in range(8):rod('Rung',(-2.72,1.24+i*.14,.23+i*.35),(-2.15,1.24+i*.14,.23+i*.35),.035,wood)
for i in range(3):
 X=-.9+i*.62;Y=2.6+.1*(i%2);box('Screen leaf',(X,Y,1.2),(.64,.1,2.37));plaque('Embroidered screen',(X,Y-.052,1.25),.55,1.92,maps['screen'])
# desk, seat, couch
table('Writing desk',-.35,-.5,3.35,1.5,1.28)
for X in [-1.55,.85]:
 box('Pedestal',(X,-.5,.58),(.69,1.22,1));plaque('Carved cabinet door',(X,-1.115,.54),.63,.84,maps['door'])
for i in range(3):drawer(-1.39+i*1.03,-1.22,1.09,1,.24)
box('Silk runner',(.36,-.5,1.29),(.57,1.53,.018),silk);box('Hanging embroidery',(.36,-1.27,.99),(.57,.024,.6),silk)
table('Stool',.64,-1.97,.73,.62,.6);box('Brocade cushion',(.64,-1.97,.63),(.72,.61,.09),cloth)
table('Horseshoe chair',-1.1,.59,.77,.69,.63)
for X in [-1.42,-.78]:rod('Arm support',(X,.59,.61),(X,.59,1.09),.03,wood)
pts=[(-1.1+.38*m.cos(i*m.pi/18),.56+.35*m.sin(i*m.pi/18),1.04+.26*m.sin(i*m.pi/18)) for i in range(19)]
for a,b in zip(pts,pts[1:]):rod('Curved chair rail',a,b,.039,wood)
box('Chair splat',(-1.1,.89,.96),(.21,.06,.66))
table('Luohan daybed',3.4,1.65,3,1.17,.63);box('Brocade mattress',(3.4,1.65,.71),(2.92,1.09,.16),cloth);box('Daybed back',(3.4,2.19,1.06),(2.98,.15,.8));plaque('Plum relief',(3.4,2.11,1.08),2.75,.59,maps['bed'])
for X in [2.1,4.7]:
 o=cyl('Silk bolster',(X,1.65,.96),.21,1.07,cloth);o.rotation_euler.x=m.pi/2
table('Tea stand',5.35,.57,.86,.78,.75);vase(5.35,.57,.75,1.3);bouquet(5.35,.57,1.25,1.1)
# scholar implements
for i in range(3):book(-1.53,-.57,1.29+i*.086,1)
box('Unrolled manuscript',(-.42,-.61,1.297),(.9,.59,.016),paper)
for X in [-.89,.05]:
 o=cyl('Scroll roller',(X,-.61,1.35),.06,.64,paper);o.rotation_euler.x=m.pi/2
for i in range(13):
 for j in range(6):box('Ink strokes',(-.81+i*.057,-.81+j*.068,1.308),(.014,.035,.003),ink)
vase(-.96,.04,1.29,.82);bouquet(-.96,.04,1.6,.76)
lantern(.78,-.19,1.3,.74)
for X in [-3.13,2.3]:
 lantern(X,.65,3.45,1.04);rod('Hanging chain',(X,.65,4.53),(X,.65,5.4),.015,gold)
lantern(-4.99,-1.25,.05,.94)
table('Foreground writing stand',-2.85,-3.39,2.5,.88,.8)
cyl('Blue white brush holder',(-3.5,-3.32,1.03),.17,.46,maps['pot'])
for i in range(6):
 X=-3.5+R.uniform(-.21,.21);Y=-3.32+R.uniform(-.13,.13);rod('Brush shaft',(-3.5,-3.32,1.05),(X,Y,1.67+i*.035),.019,wood);cyl('Brush tip',(X,Y,1.715+i*.035),.026,.09,ink,r2=.002)
box('Inkstone',(-2.94,-3.39,.87),(.54,.38,.13),ink);ball('Ink pool',(-2.94,-3.39,.943),(.19,.12,.009),ink)
vase(-2.28,-3.35,.8,.77,gold);cyl('Incense lid',(-2.28,-3.35,1.13),.1,.06,gold)
rod('Jade hairpin',(.04,-.99,1.32),(.41,-.91,1.32),.011,jade);bloom(.41,-.91,1.34,.042)
for X in [.31,.61]:vase(X,-.73,1.31,.35)
for i in range(40):ball('Loose petal',(R.uniform(-4.6,4.6),R.uniform(-3.4,.7),.049),(.046,.027,.008),pink)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for p,power,color,size in [((4.1,3.3,4.6),1600,(1,.70,.44),1.1),((-3,-3,5),850,(1,.83,.67),5),((4,-3,3.7),680,(.79,.87,1),4)]:
 bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=power;o.data.color=color;o.data.shape='DISK';o.data.size=size;aim(o,(0,0,.7))
bpy.ops.object.camera_add(location=(2.9,-11.1,4.2));cam=bpy.context.object;aim(cam,(-.32,.63,1.63));cam.data.lens=36;S.camera=cam
S.render.engine='CYCLES';S.cycles.samples=8;S.cycles.use_denoising=True
try:
 pref=bpy.context.preferences.addons['cycles'].preferences;pref.compute_device_type='OPTIX';pref.get_devices()
 for dev in pref.devices:dev.use=dev.type=='OPTIX'
 if any(d.use for d in pref.devices):S.cycles.device='GPU'
except:pass
S.render.resolution_x=7680;S.render.resolution_y=4320;S.render.resolution_percentage=100;S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=94;S.render.filepath='//Study_8K.jpg'
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/'Yongchang_Study.blend'));bpy.ops.render.render(write_still=True)
