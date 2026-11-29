import bpy
from pathlib import Path
p=Path.cwd();files=sorted((p/'work/adventurecut').glob('*.png'));s=bpy.context.scene;ed=s.sequence_editor_create();strip=ed.strips.new_image('动作',str(files[0]),1,1)
for im in files[1:]:strip.elements.append(im.name)
strip.frame_final_duration=len(files);s.frame_end=len(files);s.render.fps=8;s.render.resolution_x=360;s.render.resolution_y=440;s.render.resolution_percentage=100;s.view_settings.view_transform='Standard';s.render.image_settings.media_type='VIDEO';s.render.image_settings.file_format='FFMPEG';s.render.ffmpeg.format='MPEG4';s.render.ffmpeg.codec='H264';s.render.filepath=str(p/'outputs/Shen_Adventure_Preview.mp4');bpy.ops.render.render(animation=True)
