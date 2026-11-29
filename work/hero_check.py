import bpy, math
from pathlib import Path
from mathutils import Vector
p=Path.cwd();s=bpy.context.scene;rig=next(o for o in s.objects if o.type=='ARMATURE');mesh=next(o for o in s.objects if o.parent==rig);root=rig.pose.bones['Root'];axis=root.bone.matrix_local.to_3x3().inverted()@Vector((0,0,1))
for action,n in [('Walk',12),('Run',16),('Jump',12)]:
 a=bpy.data.actions[action];rig.animation_data.action=a
 for i in range(n+1):
  s.frame_set(i+1);bpy.context.view_layer.update();o=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());bottom=min(v.co.z for v in o.data.vertices)
  lift=0
  if action=='Run':lift=.12*max(0,-math.cos(i*4*math.pi/n))
  if action=='Jump':lift=[0,0,0,.19,1.20,2.28,2.9,2.5,1.62,.64,.04,0,0][i]
  root.location+=axis*(lift-bottom+.003);root.keyframe_insert('location',frame=i+1,group='Root')
 a.use_frame_range=True;a.frame_start=1;a.frame_end=n+1;a.use_cyclic=action!='Jump'
rig.animation_data.action=bpy.data.actions['Walk'];s.frame_set(1);bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
# side-view animation review using three actions
cam=s.camera;cam.location=(5,-1.3,2.0)
s.render.resolution_x=460;s.render.resolution_y=460;s.render.resolution_percentage=100;s.cycles.samples=3
idx=0
for action,n,reps in [('Walk',12,2),('Run',16,2),('Jump',12,1)]:
 rig.animation_data.action=bpy.data.actions[action]
 for i in range(n):
  s.frame_set(i+1);center=Vector((0,0,1.25+(root.location.y*.75 if action=='Jump' else 0)));cam.location=center+Vector((5,-1.3,.7));cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=3.7 if action=='Jump' else 2.95
  s.render.filepath=str(p/'work/hero_frames'/f'{action}{i:02}.png');bpy.ops.render.render(write_still=True)
