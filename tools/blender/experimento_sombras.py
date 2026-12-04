import os
import math
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "arte", "generado", "exp_sombras"))
os.makedirs(OUT_DIR, exist_ok=True)


def setup_scene():
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_EEVEE_NEXT"
    scn.eevee.taa_render_samples = 24
    if hasattr(scn.eevee, "use_shadows"):
        scn.eevee.use_shadows = True
    if hasattr(scn.eevee, "use_gtao"):
        scn.eevee.use_gtao = True
    scn.render.resolution_x = 700
    scn.render.resolution_y = 700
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

    cam = bpy.data.objects.get("camara")
    if not cam:
        cam = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
        scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.6
    e = math.radians(8.0)
    d = 10.0
    cam.location = (0.0, -d * math.cos(e), 1.1 + d * math.sin(e))
    cam.rotation_euler = (math.radians(90) - e, 0, 0)
    scn.frame_set(1)
    return sun


def build_material(name, shadow_col, use_ao=False, ao_dist=0.30, ao_col=(0.55, 0.48, 0.72, 1.0)):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    col = nt.nodes.new("ShaderNodeAttribute")
    col.attribute_name = "Col"

    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    to_rgb = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = shadow_col
    ramp.color_ramp.elements[1].position = 0.42
    ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)

    nt.links.new(diff.outputs[0], to_rgb.inputs[0])
    nt.links.new(to_rgb.outputs["Color"], ramp.inputs["Fac"])

    mix_band = nt.nodes.new("ShaderNodeMix")
    mix_band.data_type = "RGBA"
    mix_band.blend_type = "MULTIPLY"
    mix_band.inputs["Factor"].default_value = 1.0
    nt.links.new(col.outputs["Color"], mix_band.inputs[6])
    nt.links.new(ramp.outputs["Color"], mix_band.inputs[7])
    last_out = mix_band.outputs[2]

    if use_ao:
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
        ao.samples = 16
        ao.only_local = True
        ao.inputs["Distance"].default_value = ao_dist

        ao_ramp = nt.nodes.new("ShaderNodeValToRGB")
        ao_ramp.color_ramp.interpolation = "LINEAR"
        ao_ramp.color_ramp.elements[0].position = 0.28
        ao_ramp.color_ramp.elements[0].color = ao_col
        ao_ramp.color_ramp.elements[1].position = 0.88
        ao_ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
        nt.links.new(ao.outputs["AO"], ao_ramp.inputs["Fac"])

        mix_ao = nt.nodes.new("ShaderNodeMix")
        mix_ao.data_type = "RGBA"
        mix_ao.blend_type = "MULTIPLY"
        mix_ao.inputs["Factor"].default_value = 1.0
        nt.links.new(last_out, mix_ao.inputs[6])
        nt.links.new(ao_ramp.outputs["Color"], mix_ao.inputs[7])
        last_out = mix_ao.outputs[2]

    emit = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(last_out, emit.inputs["Color"])
    nt.links.new(emit.outputs[0], out.inputs["Surface"])
    return mat


def main():
    sun = setup_scene()
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    variants = [
        ("actual", (55, 0, -35), (0.84, 0.78, 0.94, 1.0), False, 0.30, (1, 1, 1, 1)),
        ("luz_c", (68, 0, -20), (0.58, 0.50, 0.75, 1.0), True, 0.30, (0.52, 0.44, 0.68, 1.0)),
        ("luz_d", (66, 0, 24), (0.52, 0.44, 0.70, 1.0), True, 0.35, (0.46, 0.38, 0.64, 1.0)),
    ]
    for name, rot_deg, sh_col, use_ao, ao_dist, ao_col in variants:
        sun.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        mat = build_material(f"exp_{name}", sh_col, use_ao, ao_dist, ao_col)
        for obj in meshes:
            obj.data.materials.clear()
            obj.data.materials.append(mat)
        path = os.path.join(OUT_DIR, f"goblin_{name}.png")
        bpy.context.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        print("RENDERED", path)


if __name__ == "__main__":
    main()
