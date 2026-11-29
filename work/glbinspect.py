import bpy,numpy as np
from pathlib import Path
p=Path.cwd();bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(Path.home()/'Downloads/20261128224250_ea061e30.glb'));o=next(o for o in bpy.context.scene.objects if o.type=='MESH');print(o.matrix_world,len(o.data.vertices),list(o.data.materials))
v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);print(v.min(0),v.max(0))
from mathutils import Vector
s=bpy.context.scene;s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.light='STUDIO';s.render.resolution_x=440;s.render.resolution_y=540;s.render.resolution_percentage=100
for i,pos in enumerate([(0,-3,.57),(3,0,.57),(0,3,.57)]):
 bpy.ops.object.camera_add(location=pos);c=bpy.context.object;c.rotation_euler=(Vector((0,0,.57))-c.location).to_track_quat('-Z','Y').to_euler();c.data.type='ORTHO';c.data.ortho_scale=1.23;s.camera=c;s.render.filepath=str(p/'work'/f'glb{i}.png');bpy.ops.render.render(write_still=True)
