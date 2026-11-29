import bpy,math as m,random
from pathlib import Path
from mathutils import Vector
P=Path.cwd();S=bpy.context.scene;R=random.Random(21);M=bpy.data.materials;wood=M['Polished rosewood'];gold=M['Brushed brass'];pink=M['Cherry petals'];ivory=M['Ivory petals'];green=M['Ivy | olive and gold'];silvergold=M['Embroidery thread'];paper=M['Rice paper']
exec('pool={}'+(P/'work/spring.py').read_text(encoding='utf-8-sig').split('pool={}')[1].split('# Previous flat')[0])
def remove(o):bpy.data.objects.remove(o,do_unlink=True)
def mesh(n,v,f,ma):
 me=bpy.data.meshes.new(n);me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new(n,me);S.collection.objects.link(o);me.materials.append(ma);return o
def lathe(n,x,y,z,profile,ma):
 N=64;v=[];f=[]
 for r,h in profile:
  for i in range(N):
   t=i*2*m.pi/N;v.append((x+r*m.cos(t),y+r*m.sin(t),z+h))
 for j in range(len(profile)-1):
  for i in range(N):f.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
 o=mesh(n,v,f,ma);uv=o.data.uv_layers.new()
 for poly in o.data.polygons:
  poly.use_smooth=True
  for k,l in enumerate(poly.loop_indices):uv.data[l].uv=((poly.index%N+int(k in [1,2]))/N*3,min(1,max(0,(v[o.data.loops[l].vertex_index][2]-z)/profile[3][1])))
 return o
for o in list(S.objects):
 n=o.name
 if n.startswith(('Blue white brush holder','Brush shaft','Brush tip','Sewn folio','Peach blossom record cover','Cotton stitch','Incense drifting','Incense lid','Ink pool')) or n in ['Glazed belly.005','Flared neck.005']:remove(o);continue
 if n.startswith(('Plum |','Lanceolate leaf')) and o.location.y<-3 and o.location.z>.83:remove(o);continue
 if n.startswith(('Blossom bough','Twig')) and o.type=='CURVE' and min((o.matrix_world@Vector(p.co[:3])).y for sp in o.data.splines for p in sp.points)<-3:remove(o)
# separate items across the foreground tabletop
lathe('Blue and white | hollow vessel',-3.84,-3.32,.804,[(0,0),(.13,0),(.157,.026),(.158,.416),(.151,.428),(.139,.426),(.135,.409),(.131,.045),(0,.045)],M['pot'])
for i in range(5):
 t=i*2*m.pi/5;a=Vector((-3.84+.059*m.cos(t),-3.32+.059*m.sin(t),.853));b=a+Vector((.108*m.cos(t),.108*m.sin(t),.73+.025*i));line('Brush | bamboo',[a,b],.013,wood);c=b+(b-a).normalized()*.077;line('Brush | ferrule',[b,b+(c-b)*.22],.016,gold);solid('Brush | bristles',(b+c)/2,(.016,.016,.042),M['Inkstone']).rotation_euler=(c-b).to_track_quat('Z','Y').to_euler()
for j in range(4):
 x=-3.30;y=-3.47;z=.804+j*.059;solid('Threadbound | pages',(x,y,z+.027),(.48,.30,.054),paper,'box')
 fabric('Threadbound | cover',lambda u,v:(x+(u-.5)*.50,y+(v-.5)*.32,z+.055),M['leaf'],1,1)
 for k in range(4):line('Book | thread',[(x+.20,y-.115+k*.075,z+.057),(x+.251,y-.115+k*.075,z+.057),(x+.251,y-.115+k*.075,z+.003)],.003,ivory)
x=-2.65;y=-3.23;z=.804
lathe('Incense | pierced lip',x,y,z,[(0,0),(.09,0),(.10,.045),(.143,.093),(.147,.146),(.112,.19),(.116,.207),(.10,.208),(.083,.185),(.07,.15),(0,.15)],gold)
lathe('Incense | domed cover',x,y,z,[(.108,.201),(.11,.21),(.089,.23),(.055,.25),(.021,.256),(.014,.256)],gold)
sm=M['Incense | translucent']
for j in range(5):
 pts=[(x+.003*j+.067*m.sin(i*.135+j*.09)*i/44,y+.032*m.sin(i*.17+j*.13)*i/44,z+.257+i*.012) for i in range(46)];line('Smoke | from censer vent',pts,.004+j*.001,sm)
o=bpy.data.objects['Inkstone'];o.location=(-2.03,-3.49,.87);solid('Ink | sheen',(-2.03,-3.49,.937),(.189,.11,.003),M['Inkstone'])
# replace rectangular scenery and wall with a built wall pierced by moon gate
remove(bpy.data.objects['Spring garden beyond window']);remove(bpy.data.objects['Timber wall.001'])
plaster=M['Warm plaster'];tile=M['Inkstone'];cx=2.75;cz=2.65;r=1.67
v=[];f=[]
for i in range(160):
 t=i*m.pi/80;dx=m.cos(t);dz=m.sin(t);scale=min((8-cx if dx>0 else -8-cx)/dx if abs(dx)>1e-8 else 1000,(5.35-cz if dz>0 else -cz)/dz if abs(dz)>1e-8 else 1000)
 for Y in [3.77,4.02]:
  for rr in [r,scale]:v.append((cx+rr*dx,Y,cz+rr*dz))
for i in range(160):
 a=i*4;b=(i+1)%160*4
 for k,l in [(0,1),(1,3),(3,2),(2,0)]:f.append((a+k,b+k,b+l,a+l))
mesh('Garden wall | moon opening',v,f,plaster)
def block(n,p,d,a):return solid(n,p,d,a,'box')
block('Garden | paving',(2.5,10,-.16),(18,13,.30),M['Courtyard plaster'])
block('Garden | reflecting pool',(2.8,8.7,.003),(5.6,3.2,.04),M['Celadon'])
for Y in [7.02,10.38]:block('Pool coping',(2.8,Y,.07),(5.92,.17,.14),plaster)
for X in [-.09,5.69]:block('Pool coping',(X,8.7,.07),(.18,3.4,.14),plaster)
for X in [-.1,3.95]:
 for Y in [10.9,13.4]:
  block('Pavilion column',(X,Y,1.46),(.17,.17,2.92),wood);block('Stone plinth',(X,Y,.16),(.36,.36,.32),plaster)
for Y in [10.88,13.4]:block('Pavilion architrave',(1.92,Y,2.86),(4.75,.22,.33),wood)
def roof(u,v):
 x=(u-.5)*5.6;t=v*2-1;return (1.92+x,12.1+t*1.96,3.97-.86*abs(t)**.68+.34*(abs(x)/2.8)**4*abs(t))
fabric('Pavilion | swept tile roof',roof,tile,48,32)
for i in range(48):line('Pavilion | tile roll',[roof(i/47,j/32) for j in range(33)],.026,tile)
for Y in [11,13.4]:
 block('Vermilion balustrade',(1.92,Y,.93),(4,.08,.09),wood)
 for i in range(12):block('Baluster',(.12+i*.32,Y,.56),(.049,.049,.69),wood)
# planted cherry trees: tapered limbs and distributed blossom clusters
def limb(a,b,r):
 a,b=Vector(a),Vector(b);bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=r,radius2=r*.60,depth=(b-a).length,location=(a+b)/2);o=bpy.context.object;o.name='Cherry | branch';o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();o.data.materials.append(wood)
for X,Y,h in [(5.35,6.5,2.95),(-.45,8,3.55),(4.9,12.9,3.45),(-2.3,12.7,3.75)]:
 base=Vector((X,Y,0));fork=base+Vector((-.28,.13,h*.62));limb(base,fork,.16)
 for i in range(8):
  t=i*.81;tip=fork+Vector((m.cos(t)*1.64,m.sin(t)*1.09,.77+R.random()*.85));limb(fork,tip,.078)
  for j in range(5):
   a=fork.lerp(tip,.34+j*.14);b=a+Vector((R.uniform(-.56,.56),R.uniform(-.4,.4),R.uniform(.26,.7)));line('Cherry | flowering shoot',[a,b],.021,wood)
   for k in range(5):
    c=a.lerp(b,.32+k*.16);flower(c,.054+R.random()*.033)
S.world.color=(.36,.40,.48)
if S.world.use_nodes:
 bg=next((n for n in S.world.node_tree.nodes if n.type=='BACKGROUND'),None)
 if bg:bg.inputs[0].default_value=(.77,.81,.93,1);bg.inputs[1].default_value=.48
for o in S.objects:
 if o.type=='LIGHT' and o.name=='Apricot hour':o.data.energy=2.6
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False
S.render.filepath='//Study_Courtyard.jpg';bpy.ops.wm.save_as_mainfile(filepath=str(P/'outputs/Yongchang_Study_Courtyard.blend'))
S.render.resolution_percentage=35;S.cycles.samples=10
bpy.ops.render.render(write_still=True)
cam=S.camera;cam.location=(7,-9,4.1);cam.rotation_euler=(Vector((1.5,3,2))-cam.location).to_track_quat('-Z','Y').to_euler();S.render.resolution_percentage=18;S.render.filepath=str(P/'work/court_angle.jpg');bpy.ops.render.render(write_still=True)
