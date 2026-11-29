import bpy,math
from pathlib import Path
from mathutils import Vector
P=Path.cwd();S=bpy.context.scene;rig=next(o for o in S.objects if o.type=='ARMATURE')
S.render.engine='BLENDER_WORKBENCH';S.display.shading.color_type='TEXTURE';S.display.shading.show_shadows=False;S.render.resolution_x=360;S.render.resolution_y=440;S.render.resolution_percentage=100
bpy.ops.object.camera_add();c=bpy.context.object;c.data.type='ORTHO';S.camera=c
clips=[('GrabLedge',22),('ClimbBookEdge',48),('ClimbTableLeg',36),('DropFromHeight',32),('HoverFlight',48),('ShortGlide',38),('PushHeavy',40),('PullRope',42),('DodgeObstacle',24)]
for n,N in clips:
 rig.animation_data.action=bpy.data.actions[n]
 for i in range(0,N+1,3):
  S.frame_set(i+1);root=rig.matrix_world@rig.pose.bones['Root'].head
  center=Vector((0,-.16 if n=='ShortGlide' else 0,.57))+root*.66;c.location=center+Vector((1.45,-1.70,.28));c.rotation_euler=(center-c.location).to_track_quat('-Z','Y').to_euler();c.data.ortho_scale=1.56 if n not in ['ClimbBookEdge','DropFromHeight'] else 1.86
  S.render.filepath=str(P/'work/adventureposes'/f'{n}_{i:03}.png');bpy.ops.render.render(write_still=True)
