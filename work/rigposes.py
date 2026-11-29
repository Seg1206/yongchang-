import bpy
from mathutils import Vector
from pathlib import Path
s=bpy.context.scene;rig=next(o for o in s.objects if o.type=='ARMATURE');mesh=next(o for o in s.objects if o.type=='MESH')
s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.render.resolution_x=340;s.render.resolution_y=420;s.render.resolution_percentage=100
bpy.ops.object.camera_add();c=bpy.context.object;c.data.type='ORTHO';c.data.ortho_scale=1.35;s.camera=c
for n,i in [('Wave',24),('Walk',7),('Run',5),('Jump',17),('Crouch',18),('RaiseHand',25),('LowerHand',25),('PickUp',28),('Bend',20),('LookUp',18),('Nod',6),('ShakeHead',7)]:
 rig.animation_data.action=bpy.data.actions[n];s.frame_set(i);c.location=Vector((.42,-2,.76)) if n not in ['Walk','Run','PickUp','Crouch','Bend','Jump'] else Vector((1.7,-1,.72));h=.9 if n=='Jump' else .55;c.location.z+=h-.55;c.rotation_euler=(Vector((0,0,h))-c.location).to_track_quat('-Z','Y').to_euler();s.render.filepath=str(Path.cwd()/'work/rigposes'/f'{n}.png');bpy.ops.render.render(write_still=True)
