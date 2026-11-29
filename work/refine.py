import bpy, math
from mathutils import Vector
s=bpy.context.scene
def plain(n,c):
 m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);return m
def wall(p,d,m):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.name='Timber wall';o.dimensions=d;o.data.materials.append(m)
wall((-7.4,0,2.7),(.2,12,5.6),plain('Warm plaster',(.32,.19,.105)))
wall((0,5.4,2.9),(19,.16,8),plain('Courtyard plaster',(.5,.35,.22)))
wall((0,1,5.3),(17,10,.18),bpy.data.materials['Polished rosewood'])
for name,c1,c2 in [('Polished rosewood',(.046,.013,.008,1),(.21,.063,.026,1)),('Brocade',(.045,.14,.14,1),(.34,.49,.37,1))]:
 t=bpy.data.materials[name].node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');tex=t.nodes.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=8
 coord=t.nodes.new('ShaderNodeTexCoord');v=t.nodes.new('ShaderNodeVectorMath');v.operation='MULTIPLY';v.inputs[1].default_value=(1,11,9);t.links.new(coord.outputs['Generated'],v.inputs[0]);t.links.new(v.outputs[0],tex.inputs[0]);r=t.nodes.new('ShaderNodeValToRGB');r.color_ramp.elements[0].color=c1;r.color_ramp.elements[1].color=c2;t.links.new(tex.outputs[0],r.inputs[0]);t.links.new(r.outputs[0],b.inputs['Base Color'])
for o in s.objects:
 if o.type=='LIGHT':o.data.energy*=.68
s.camera.data.dof.use_dof=True;s.camera.data.dof.focus_distance=(s.camera.location-Vector((-.35,-.5,1.3))).length;s.camera.data.dof.aperture_fstop=6.3
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath);bpy.ops.render.render(write_still=True)
