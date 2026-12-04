# The look of Rune & Roll in Blender (docs/GDD.md §9.1): colour per vertex lit in flat bands (shadow is a
# bluish violet, never black), an inverted-hull black outline, and an orthographic 3/4 camera.
import math
import bpy

SHADOW = (0.58, 0.50, 0.75, 1.0)  # Luz C: deeper lilac-violet shadow for clear foreground-limb separation
# One soft band over the design's colour (usuario, 02-12-2026, option «B2» of three): the design comes as
# a soft 3D render with its shading painted in, so a dark band doubled it into blotches and flattening the
# colours by material (classic cel) lost the face. A light band with a hard edge keeps the cel touch and
# lights every character from the same side (the left, the arena's key light). Outline: on the sprite.
BANDS = True
OUTLINE = 0.02                     # units, for a character 2 units tall: ~6 px at sprite render size


def toon_material(name="toon", attribute="Col"):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    to_rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = SHADOW if BANDS else (1, 1, 1, 1)
    ramp.color_ramp.elements[1].position = 0.42
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    col = nt.nodes.new("ShaderNodeAttribute")
    col.attribute_name = attribute
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    emit = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(diff.outputs[0], to_rgb.inputs[0])
    nt.links.new(to_rgb.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(col.outputs["Color"], mix.inputs[6])
    nt.links.new(ramp.outputs["Color"], mix.inputs[7])

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 16
    ao.only_local = True
    ao.inputs["Distance"].default_value = 0.30
    ao_ramp = nt.nodes.new("ShaderNodeValToRGB")
    ao_ramp.color_ramp.interpolation = "LINEAR"
    ao_ramp.color_ramp.elements[0].position = 0.28
    ao_ramp.color_ramp.elements[0].color = (0.52, 0.44, 0.68, 1.0)
    ao_ramp.color_ramp.elements[1].position = 0.88
    ao_ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(ao.outputs["AO"], ao_ramp.inputs["Fac"])

    mix_ao = nt.nodes.new("ShaderNodeMix")
    mix_ao.data_type = "RGBA"
    mix_ao.blend_type = "MULTIPLY"
    mix_ao.inputs["Factor"].default_value = 1.0
    nt.links.new(mix.outputs[2], mix_ao.inputs[6])
    nt.links.new(ao_ramp.outputs["Color"], mix_ao.inputs[7])

    nt.links.new(mix_ao.outputs[2], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def outline_material():
    mat = bpy.data.materials.get("contorno") or bpy.data.materials.new("contorno")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.02, 0.015, 0.03, 1)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    mat.use_backface_culling = True
    return mat


def dress(obj, thickness=OUTLINE, hull=False):
    """Toon material. The inverted hull is off by default: it showed through every hollow (arm against the
    belly, under the beard) as stray lines (usuario, 02-12-2026: «tienen líneas que sobran»). The outline
    is now drawn around the whole silhouette on the sprite (tools/arte/contorno.py, and a shader in Godot)."""
    obj.data.materials.clear()
    obj.data.materials.append(toon_material())
    obj.data.materials.append(outline_material())
    if not hull:
        if obj.modifiers.get("contorno"):
            obj.modifiers.remove(obj.modifiers["contorno"])
        return obj
    sol = obj.modifiers.get("contorno") or obj.modifiers.new("contorno", "SOLIDIFY")
    sol.thickness = thickness
    sol.offset = 1.0
    sol.use_flip_normals = True
    sol.use_rim = False
    sol.material_offset = 1
    return obj


def stage(width=600, height=900, ortho=2.5, elevation=8.0, target_z=1.0, cam_x=0.0):
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_EEVEE_NEXT"
    scn.eevee.taa_render_samples = 16
    if hasattr(scn.eevee, "use_shadows"):
        scn.eevee.use_shadows = True
    if hasattr(scn.eevee, "use_gtao"):
        scn.eevee.use_gtao = True
    scn.render.resolution_x, scn.render.resolution_y = width, height
    scn.render.film_transparent = True
    scn.view_settings.view_transform = "Standard"
    scn.view_settings.look = "None"
    if not scn.world:
        scn.world = bpy.data.worlds.new("mundo")
    scn.world.color = (0.0, 0.0, 0.0)
    sun = bpy.data.objects.get("sol")
    if not sun:
        sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
        scn.collection.objects.link(sun)
    sun.data.energy = 4.0
    sun.data.use_shadow = True
    sun.data.angle = math.radians(1.5)
    # Luz C: frontal-lateral key light (68 deg pitch, -20 deg yaw) for clear depth & arm separation.
    sun.rotation_euler = (math.radians(68), 0, math.radians(-20))
    cam = bpy.data.objects.get("camara")
    if not cam:
        cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
        scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ortho
    e = math.radians(elevation)
    d = 10.0
    cam.location = (cam_x, -d * math.cos(e), target_z + d * math.sin(e))
    cam.rotation_euler = (math.radians(90) - e, 0, 0)
    return cam


def render(path, obj=None):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
