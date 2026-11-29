import bpy
from pathlib import Path
from mathutils import Vector
P=Path.cwd()/'outputs/Shouwang_Yongchang/models';s=bpy.context.scene
if 'Courtyard' in bpy.data.filepath:
 for o in s.objects:
  if o.name.startswith(('Hand painted','Writing desk','Scroll roller','Unrolled','Six painted','Folded folios','Brush rack crossbar','Glazed belly.004')):
   print('ANCHOR',o.name,[round(x,4) for x in sum((o.matrix_world@Vector(c) for c in o.bound_box),Vector())/8])
 bpy.ops.object.select_all(action='DESELECT')
 objects=[o for o in s.objects if o.type in ('CURVE','FONT','MESH') and not o.hide_render]
 for o in objects:o.hide_set(False);o.hide_viewport=False;o.select_set(True)
 bpy.context.view_layer.objects.active=next(o for o in objects if o.type=='MESH')
 bpy.ops.object.convert(target='MESH');bpy.ops.object.join()
 for m in bpy.data.materials:
  if m.name in ['Polished rosewood','Brocade']:
   b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');sock=b.inputs['Base Color']
   for l in list(sock.links):m.node_tree.links.remove(l)
   sock.default_value=(.14,.046,.023,1) if m.name.startswith('Polished') else (.18,.34,.28,1)
 bpy.ops.export_scene.gltf(filepath=str(P/'courtyard.glb'),use_selection=True,export_animations=False)
else:
 o=next(o for o in s.objects if o.type=='MESH');d=o.modifiers.new('Runtime simplification','DECIMATE');d.ratio=.09;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_move_to_index(modifier=d.name,index=0);bpy.ops.object.modifier_apply(modifier=d.name)
 bpy.ops.export_scene.gltf(filepath=str(P/'fairy.glb'),export_animation_mode='ACTIONS',export_animations=True)
