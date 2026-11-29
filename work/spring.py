import bpy, math as m, random
from pathlib import Path
from mathutils import Vector
P=Path.cwd(); S=bpy.context.scene; R=random.Random(181)
M=bpy.data.materials
wood=M['Polished rosewood']; gold=M['Brushed brass']; pink=M['Cherry petals']; ivory=M['Ivory petals']; paper=M['Rice paper']; blue=M['Indigo']
def material(n,c,metal=0,rough=.45):
 a=M.new(n);a.use_nodes=True;b=shader(a);b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;return a
def shader(a):return next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
def img(n,rough=.5):
 a=material(n,(.5,.4,.3),rough=rough);t=a.node_tree;q=t.nodes.new('ShaderNodeTexImage');q.image=bpy.data.images.load(str(P/'work/maps'/f'{n}.png'));t.links.new(q.outputs[0],shader(a).inputs[0]);return a
cush,relief,cab,linen,cover,page,page2=[img(n) for n in ('cush','relief','cab','linen','leaf','page','page2')]
green=material('Ivy | olive and gold',(.13,.22,.045));red=material('Tassel | madder silk',(.42,.04,.05));silvergold=material('Embroidery thread',(.64,.4,.16),.38)
def grain(a,scale,strength):
 t=a.node_tree;n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=scale;b=t.nodes.new('ShaderNodeBump');b.inputs['Strength'].default_value=strength;b.inputs['Distance'].default_value=.012;t.links.new(n.outputs['Fac'],b.inputs['Height']);t.links.new(b.outputs[0],shader(a).inputs['Normal'])
for a in [wood,gold,cush,linen,paper,cover]:grain(a,145,.17)
pool={}
def solid(n,p,d,a,kind='ball'):
 key=(kind,a.name)
 if key not in pool:
  if kind=='ball':bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=8)
  else:bpy.ops.mesh.primitive_cube_add(size=1)
  o=bpy.context.object;o.data.materials.append(a);pool[key]=o.data
  if kind=='ball':
   for f in o.data.polygons:f.use_smooth=True
 else:
  o=bpy.data.objects.new(n,pool[key]);S.collection.objects.link(o)
 o.name=n;o.location=p;o.scale=d;return o
def line(n,pts,r,a):
 cu=bpy.data.curves.new(n,'CURVE');cu.dimensions='3D';cu.resolution_u=3;cu.bevel_depth=r;cu.bevel_resolution=2;sp=cu.splines.new('POLY');sp.points.add(len(pts)-1)
 for v,p in zip(sp.points,pts):v.co=(*p,1)
 o=bpy.data.objects.new(n,cu);S.collection.objects.link(o);cu.materials.append(a);return o
def fabric(n,fn,a,nu=24,nv=20):
 vs=[fn(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)];fs=[]
 for j in range(nv):
  for i in range(nu):
   k=j*(nu+1)+i;fs.append((k,k+1,k+nu+2,k+nu+1))
 me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update();uv=me.uv_layers.new()
 for l in me.loops:
  v=l.vertex_index;uv.data[l.index].uv=(v%(nu+1)/nu,v//(nu+1)/nv)
 for f in me.polygons:f.use_smooth=True
 o=bpy.data.objects.new(n,me);S.collection.objects.link(o);me.materials.append(a);return o
def flower(p,s,flat=False):
 x,y,z=p
 for j in range(5):
  t=j*1.2566;dx=s*.56*m.cos(t);dy=s*.56*m.sin(t)
  o=solid('Plum | petal',(x+dx,y+dy if flat else y,z if flat else z+dy),(s*.50,s*.45 if flat else s*.19,s*.12 if flat else s*.48),pink if j%4 else ivory)
 solid('Plum | stamen',(x,y if flat else y-.012,z+.008 if flat else z),(s*.21,)*3,gold)
def tassel(x,y,z,l,a):
 line('Braided cord',[(x,y,z),(x,y,z-.22*l)],.009,gold);solid('Tassel bead',(x,y,z-.25*l),(.021,)*3,gold)
 for j in range(10):
  t=j*.628;line('Silk fringe',[(x,y,z-.27*l),(x+.025*m.cos(t),y+.025*m.sin(t),z-l+R.uniform(-.011,.011))],.004,a)
def sprig(x,y,z,dx,dz,n,s):
 pts=[(x+dx*i/n,y+.035*m.sin(i),z+dz*i/n+.06*m.sin(i*.6)) for i in range(n+1)];line('Blossom bough',pts,s*.15,wood)
 for i in range(1,n+1):
  X,Y,Z=pts[i];ex=X+R.uniform(-.17,.17);ez=Z+R.uniform(-.12,.16);line('Twig',[(X,Y,Z),(ex,Y,ez)],s*.07,wood);flower((ex,Y,ez),s*R.uniform(.7,1.2));o=solid('Lanceolate leaf',(X,Y-.02,Z),(.035,.009,.082),green);o.rotation_euler.y=R.uniform(-1,1)
# Previous flat textiles and illegible ink
for o in list(S.objects):
 if o.name.startswith(('Hanging embroidery','Silk runner','Ink strokes','Brocade cushion')):o.hide_render=True;o.hide_viewport=True
 if o.name.startswith('Carved cabinet door'):o.data.materials[0]=cab
 if o.name.startswith('Carved relief'):o.data.materials[0]=relief
 if o.name.startswith('Glazed belly') and o.location.z>1 and int(o.location.x*10)%3!=0:o.data.materials[0]=M['pot']
# hero woven textiles
fabric('Quilted seat',lambda u,v:(.64+(u-.5)*.77,-1.97+(v-.5)*.66,.63+.093*(m.sin(m.pi*u)*m.sin(m.pi*v))**.55),cush)
for x in [.27,1.01]:
 for y in [-2.28,-1.66]:tassel(x,y,.63,.21,paper)
line('Seat welt',[(.26,-2.3,.634),(1.02,-2.3,.634),(1.02,-1.64,.634),(.26,-1.64,.634),(.26,-2.3,.634)],.012,gold)
for x in [-1.55,.85]:
 for i in range(6):flower((x-.19+i*.067,-1.142,.24+i*.106),.039)
for x in [-1.39,-.36,.67]:
 for side in [-1,1]:
  line('Gilt drawer stem',[(x+side*.10,-1.297,1.08),(x+side*.24,-1.30,1.12),(x+side*.40,-1.30,1.08)],.008,gold);flower((x+side*.31,-1.31,1.108),.041)
for x in [2.58,4.15]:
 o=solid('Stuffed silk pillow',(x,1.92,1.08),(.39,.15,.33),linen);o.rotation_euler.y=R.uniform(-.25,.25)
def drape(x,y,z,w,depth,fall):
 def fn(u,v):
  t=v*(depth+fall);return (x+w*(u-.5),y-min(t,depth)-.023*m.sin(u*22)*max(t-depth,0),z-max(0,t-depth)+.021*m.sin(u*23+v)*(.5+v))
 fabric('Embroidered silk over edge',fn,linen)
 for i in range(18):
  X,Y,Z=fn(i/17,1);line('Silk hem',[(X,Y,Z),(X,Y-.006,Z-.055)],.004,gold)
drape(.48,.23,1.32,.52,1.57,.50);drape(3.62,2.09,.828,.57,1.06,.55)
fabric('Hand painted open folio',lambda u,v:(-.88+.9*u,-.90+.57*v,1.33+.033*abs(m.sin(2*m.pi*u))),page2)
for i in range(4):
 x=-1.52+i*.12;line('Hanging writing brush',[(x,-.02,1.87),(x,-.02,1.53)],.014,wood);solid('Hair tuft',(x,-.02,1.49),(.018,.018,.06),M['Inkstone'])
for x in [-1.64,-1.02]:solid('Brush rack',(x,-.02,1.6),(.045,.06,.59),wood,'box')
line('Brush rack crossbar',[(-1.72,-.02,1.88),(-.95,-.02,1.88)],.022,wood)
# rug flowering border
for corner in [-1,1]:
 for j in range(3):
  x=corner*(3.4-j*.33);y=-2.21;pts=[(x-corner*.95*t/16,y+.93*t/16+.06*m.sin(t*.55),.043) for t in range(17)];line('Woven plum stem',pts,.009,silvergold)
  for t in [2,5,8,11,15]:flower(pts[t],.062,True)
for i in range(105):
 x=R.uniform(-4,4);y=R.uniform(-3.3,1.4);solid('Windblown petal',(x,y,.047),(.035,.018,.006),pink if i%3 else ivory)
# book spines, print and bindings
font=bpy.data.fonts.load('C:/Windows/Fonts/simsun.ttc')
for i,o in enumerate([o for o in S.objects if o.name.startswith('Spine label')]):
 x,y,z=o.location
 if i%4==0:continue
 cv=bpy.data.curves.new('Title slip','FONT');cv.font=font;cv.body='\n'.join(['詩經','山海','春信','文集','花譜','遊記'][i%6]);cv.size=.054;cv.space_line=.83;cv.align_x='CENTER';ob=bpy.data.objects.new('Letterpress',cv);S.collection.objects.link(ob);ob.location=(x,y-.008,z+.011);ob.rotation_euler.x=m.pi/2;cv.materials.append(M['Inkstone'])
for i,o in enumerate([o for o in S.objects if o.name.startswith('Bound volume')]):
 o.scale.x=R.uniform(.8,1.05);o.rotation_euler.y=R.uniform(-.04,.04)
 if i%5==0:o.data.materials[0]=red if i%10 else green
for j in range(4):
 x=-3.16;y=-3.37;z=.82+j*.062;solid('Sewn folio',(x,y,z),(.52,.33,.056),paper,'box')
 fabric('Peach blossom record cover',lambda u,v:(x+(u-.5)*.54,y+(v-.5)*.35,z+.033),cover,1,1)
 for k in range(4):line('Cotton stitch',[(x+.20,y-.13+k*.08,z+.036),(x+.272,y-.13+k*.08,z+.036),(x+.272,y-.13+k*.08,z-.026)],.006,ivory)
# armillary sphere
for j in range(3):
 pts=[]
 for i in range(65):
  t=2*m.pi*i/64;pts.append((-3.38+.16*m.cos(t),.92+.16*m.sin(t)*m.sin(j*1.03),2.31+.16*m.sin(t)*m.cos(j*1.03)))
 line('Armillary brass meridian',pts,.012,gold)
solid('Celestial globe',(-3.38,.92,2.31),(.076,)*3,blue);solid('Instrument foot',(-3.38,.92,2.14),(.12,.09,.04),gold)
# architectural layers, courtyard
bg=bpy.data.objects['Spring garden beyond window'];bg.location=(2.75,5.15,2.77);bg.scale=(6.6,4.7,1)
t=bg.data.materials[0].node_tree;q=next(n for n in t.nodes if n.type=='TEX_IMAGE');q.image=bpy.data.images.load(str(P/'outputs/Shouwang_Yongchang/art/scene0.png'));shader(bg.data.materials[0]).inputs['Emission Strength'].default_value=.82
for x in [1.08,4.5]:
 for j in range(7):solid('Window fret',(x,3.59,1.06+j*.49),(.60,.075,.045),wood,'box')
for j in range(9):solid('Ceiling purlin',(-6+j*1.5,1,4.88),(.16,6,.20),wood,'box')
for x in [-5,-2.6,.55,4.85]:
 for j in range(3):solid('Stepped bracket',(x,3.58,4.15+j*.115),(.27+j*.19,.31,.12),wood,'box')
for j in range(4):sprig(-5.25+j*.22,1.5,4.51,-.32+j*.12,-1.4-j*.20,10,.087)
for j in range(5):sprig(4.6,4.18,3.08+j*.15,-1.2-j*.28,.51-j*.14,8,.078)
sprig(-4.1,-3.45,.98,.85,.38,9,.095)
for j in range(6):sprig(5.35,.57,1.58,R.uniform(-.63,.62),R.uniform(.53,1.01),5,.072)
for x in [-3.13,2.3]:
 tassel(x,.65,3.47,.43,red)
 bpy.ops.object.light_add(type='POINT',location=(x,.39,3.72));o=bpy.context.object;o.name='Lantern honey glow';o.data.energy=34;o.data.color=(1,.45,.14);o.data.shadow_soft_size=.24
# smoke translucent wisps
sm=material('Incense | translucent',(.78,.79,.85));shader(sm).inputs['Alpha'].default_value=.095
for j in range(5):line('Incense drifting', [(-2.28+.10*m.sin(i*.16+j*.12)*(i/42),-3.35+.046*m.sin(i*.13+j),1.17+i*.018) for i in range(45)],.006+j*.0015,sm)
for o in S.objects:
 if o.type=='LIGHT' and o.data.type=='AREA':o.data.energy*=.68
bpy.ops.object.light_add(type='AREA',location=(3.5,3.51,3.89));o=bpy.context.object;o.name='Late sun through lattice';o.data.energy=1800;o.data.color=(1,.64,.36);o.data.size=.46;o.rotation_euler=(Vector((-.8,-1.8,.2))-o.location).to_track_quat('-Z','Y').to_euler()
for x in [1.55,2.35,3.15,3.95]:
 solid('Shadow casting transom',(x,3.38,3.85),(.043,.07,1.16),wood,'box')
S.camera.location=(1.05,-10.65,3.39);S.camera.rotation_euler=(Vector((0,.64,1.96))-S.camera.location).to_track_quat('-Z','Y').to_euler();S.camera.data.lens=36
S.camera.data.dof.focus_distance=10.3;S.camera.data.dof.aperture_fstop=7
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.shading.type='MATERIAL';area.spaces.active.overlay.show_overlays=False
S.cycles.samples=24;S.render.resolution_percentage=100;S.render.filepath='//Study_Spring.jpg'
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(P/'outputs/Yongchang_Study_Spring.blend'))
S.render.resolution_percentage=25;S.cycles.samples=8;S.render.filepath=str(P/'work/review.jpg');bpy.ops.render.render(write_still=True)
