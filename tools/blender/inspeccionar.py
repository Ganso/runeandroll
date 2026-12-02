# Imports a .glb, prints its size and renders a clay preview from the front and from 3/4.
#   blender -b -P tools/blender/inspeccionar.py -- <malla.glb> <salida_prefijo>
import sys, math, bpy, mathutils
args = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in objs:
    print("MALLA", o.name, "vertices", len(o.data.vertices), "caras", len(o.data.polygons), "dims", tuple(round(d, 3) for d in o.dimensions))
    print("ROT", tuple(round(r, 3) for r in o.rotation_euler), "LOC", tuple(round(v, 3) for v in o.location))
o = objs[0]
bb = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
mn = mathutils.Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb)))
mx = mathutils.Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
print("BBOX", tuple(round(v, 3) for v in mn), tuple(round(v, 3) for v in mx))
scn = bpy.context.scene
scn.render.engine = "BLENDER_EEVEE_NEXT"
scn.render.resolution_x, scn.render.resolution_y = 600, 900
scn.render.film_transparent = True
mat = bpy.data.materials.new("clay")
mat.diffuse_color = (0.8, 0.75, 0.7, 1)
o.data.materials.clear(); o.data.materials.append(mat)
world = bpy.data.worlds.new("w"); scn.world = world; world.color = (0.4, 0.4, 0.45)
sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); scn.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(30)); sun.data.energy = 3
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = "ORTHO"
c = (mn + mx) / 2
size = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z) * 1.15
cam.data.ortho_scale = size
for name, ang in (("frente", 0), ("tres_cuartos", 35), ("perfil", 90)):
    # Camera looks along -Y towards the model's front (glTF front is +Z, imported as -Y)... try both and look.
    r = size * 2
    a = math.radians(ang)
    cam.location = (c.x + r * math.sin(a), c.y - r * math.cos(a), c.z)
    cam.rotation_euler = (math.radians(90), 0, a)
    scn.render.filepath = args[1] + "_" + name + ".png"
    bpy.ops.render.render(write_still=True)
