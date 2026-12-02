# The dice of Rune & Roll (docs/GDD.md §9.3): geometric solids, so they are modelled here. For now the d20.
#   blender -b -P tools/blender/dados.py -- <salida.glb>
import sys, bpy
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0)
d = bpy.context.active_object
d.name = "d20"
# A soft bevel: cartoon dice are chunky, never razor-edged.
bev = d.modifiers.new("bisel", "BEVEL")
bev.width, bev.segments, bev.limit_method = 0.06, 2, "ANGLE"
bpy.ops.object.modifier_apply(modifier=bev.name)
bpy.ops.object.shade_flat()
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=False, export_apply=True)
