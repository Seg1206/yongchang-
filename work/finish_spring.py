import bpy,math as m,random
from mathutils import Vector
from pathlib import Path
S=bpy.context.scene;P=Path.cwd();R=random.Random(94);M=bpy.data.materials
exec((P/'work/spring.py').read_text(encoding='utf-8-sig').split('pool={}')[1].split('# Previous flat')[0].join(['pool={}\n','']),globals()) if False else None
wood=M['Polished rosewood'];gold=M['Brushed brass'];pink=M['Cherry petals'];ivory=M['Ivory petals'];green=M['Ivy | olive and gold'];silvergold=M['Embroidery thread'];paper=M['Rice paper']
exec('pool={}'+(P/'work/spring.py').read_text(encoding='utf-8-sig').split('pool={}')[1].split('# Previous flat')[0])
for o in S.objects:
 if o.name.startswith(('Stuffed silk pillow','Woven plum stem')):o.hide_render=True;o.hide_viewport=True
for x,tilt in [(2.57,.12),(4.15,-.14)]:
 o=solid('Square silk cushion',(x,1.88,1.055),(.63,.24,.52),M['cush'],'box')
 bpy.context.view_layer.objects.active=o
 o.data=o.data.copy()
 for v in o.data.vertices:
  for i in range(3):v.co[i]*=o.scale[i]
 o.scale=(1,1,1);o.rotation_euler=(m.radians(-13),tilt,0)
 b=o.modifiers.new('Soft pillow corners','BEVEL');b.width=.098;b.segments=6
 fabric('Pillow embroidery',lambda u,v:(x+(u-.5)*.52+tilt*(v-.5)*.35,1.747+.07*(v-.5)-.035*m.sin(m.pi*u)*m.sin(m.pi*v),1.055+(v-.5)*.42-tilt*(u-.5)*.5),M['linen'])
for s in [-1,1]:
 for k in range(2):
  x=s*(3.52-.33*k);y=-2.20
  pts=[(x-s*(1.8*t/28),y+.27*m.sin(t*.12)+.019*t,.05) for t in range(29)]
  line('Carpet | winding plum',pts,.014,wood)
  for j in [3,7,12,17,22,26]:
   X,Y,Z=pts[j];a=R.uniform(-.8,.8);e=(X+.25*m.cos(a),Y+.23*m.sin(a),Z);line('Carpet | branchlet',[(X,Y,Z),e],.008,wood);flower(e,.055,True)
for X in [-3.05,-.4,.53,3.57]:
 for j in range(3):solid('Screen frame | brass corner',(X,.65 if X==-3.05 else 2.52,2.31+j*.013),(.085,.015,.012),gold,'box')
for i in range(34):
 x=-1.99+i*.096;y=-1.261;z=1.225
 line('Desk | key fret',[(x,y,z),(x,y,z+.033),(x+.068,y,z+.033),(x+.068,y,z+.010),(x+.033,y,z+.010)],.0038,gold)
for x in [.30,.99]:
 line('Footrest',[(x,-2.20,.22),(x,-1.74,.22)],.029,wood)
line('Stool stretcher',[(.30,-2.2,.22),(.99,-2.2,.22)],.032,wood)
for x in [-2.72,-2.15]:
 for j in [1,3,5,7]:solid('Ladder peg',(x,1.20+j*.14,.23+j*.35),(.035,.022,.035),gold)
# material response and grazing light
bs=next(n for n in wood.node_tree.nodes if n.type=='BSDF_PRINCIPLED');bs.inputs['Coat Weight'].default_value=.34;bs.inputs['Coat Roughness'].default_value=.22
t=wood.node_tree;noise=next(n for n in t.nodes if n.type=='TEX_NOISE');noise.inputs['Distortion'].default_value=2.2;noise.inputs['Detail'].default_value=4
for o in S.objects:
 if o.type=='LIGHT' and o.name.startswith('Late sun'):o.data.energy=1200;o.data.size=.27
 if o.type=='LIGHT' and o.data.type=='AREA' and o.location.y<0:o.data.energy*=.64
for x in [-3.13,2.3,.78]:
 y=.65 if x!=.78 else -.19;z=3.44 if x!=.78 else 1.29;s=1.04 if x!=.78 else .74
 for h in [.105,.675]:
  pts=[(x+.32*s*m.sin(i*m.pi/3),y+.32*s*m.cos(i*m.pi/3),z+h*s) for i in range(7)];line('Gilt lantern gallery',pts,.012,gold)
# Warm directional lattice light, shading on brass and cloth
bpy.ops.object.light_add(type='SUN',location=(3.8,3.3,4));o=bpy.context.object;o.name='Apricot hour';o.data.energy=2.2;o.data.color=(1,.74,.54);o.data.angle=.028;o.rotation_euler=Vector((-.78,-1,-.83)).to_track_quat('-Z','Y').to_euler()
S.cycles.samples=14;S.cycles.use_denoising=True;S.cycles.use_auto_tile=True;S.cycles.tile_size=1024
S.render.filepath='//Study_Spring.jpg';bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath);bpy.ops.render.render(write_still=True)
