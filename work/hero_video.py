import bpy
from pathlib import Path
p=Path.cwd();s=bpy.context.scene;ed=s.sequence_editor_create();frame=1
for name,n,reps in [('Walk',12,4),('Run',16,3),('Jump',12,3)]:
 for j in range(reps):
  imgs=sorted((p/'work/hero_frames').glob(name+'*.png'));assert len(imgs)==n
  st=ed.strips.new_image(name,str(imgs[0]),1,frame)
  for im in imgs[1:]:st.elements.append(im.name)
  st.frame_final_duration=n;frame+=n
s.frame_end=frame-1;s.render.fps=24;s.render.resolution_x=s.render.resolution_y=460;s.render.resolution_percentage=100;s.view_settings.view_transform='Standard';s.render.image_settings.media_type='VIDEO';s.render.image_settings.file_format='FFMPEG';s.render.ffmpeg.format='MPEG4';s.render.ffmpeg.codec='H264';s.render.filepath=str(p/'outputs/Shen_Motion.mp4');bpy.ops.render.render(animation=True)
