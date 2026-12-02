# Stage 1 of a character (docs/GDD.md §9.2): the Hunyuan3D mesh, cleaned and coloured from its design.
#
#   blender -b -P tools/blender/preparar.py -- <malla.glb> <frente.png> <espalda.png|-> <salida.blend> [prefijo_vistas]
#
# - Normalises: feet at z = 0, centred, front looking at -Y.
# - Voxel remesh + decimate: a closed, light mesh (bone heat weighting needs it; sprites do not need more).
# - Colour per vertex, projected from the front design (and the back one, if given), only where that view
#   actually sees the surface (ray cast). The design's black outline is kept on surfaces that face the
#   view and taken out on grazing ones, where it would smear; hidden vertices take their neighbours'.
# - Toon material and inverted-hull outline (toon.py), and four views to look at.
import sys, os, math
import bpy, bmesh, mathutils
import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import toon

args = sys.argv[sys.argv.index("--") + 1:]
GLB, FRONT, BACK, OUT = args[:4]
VIEWS = args[4] if len(args) > 4 else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in bpy.context.scene.objects:
    o.select_set(o in meshes)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
obj.name = "personaje"
for o in list(bpy.context.scene.objects):
    if o is not obj:
        bpy.data.objects.remove(o)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# --- Normalise ------------------------------------------------------------------------------------
co = np.array([v.co[:] for v in obj.data.vertices])
mn, mx = co.min(0), co.max(0)
height = mx[2] - mn[2]
k = 2.0 / height          # every character 2 units tall at full scale; sprites decide the real size
obj.data.transform(mathutils.Matrix.Translation((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, -mn[2])))
obj.data.transform(mathutils.Matrix.Scale(k, 4))
obj.data.update()

# --- Clean ----------------------------------------------------------------------------------------
rm = obj.modifiers.new("remesh", "REMESH")
rm.mode = "VOXEL"
rm.voxel_size = 0.0055
rm.use_smooth_shade = True
bpy.ops.object.modifier_apply(modifier=rm.name)
faces = len(obj.data.polygons)
if faces > 90000:
    dc = obj.modifiers.new("decimate", "DECIMATE")
    dc.ratio = 90000 / faces
    bpy.ops.object.modifier_apply(modifier=dc.name)
bpy.ops.object.shade_smooth()
print("LIMPIA vertices", len(obj.data.vertices), "caras", len(obj.data.polygons))

# --- Colour ---------------------------------------------------------------------------------------
def load(path):
    img = bpy.data.images.load(os.path.abspath(path))
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, :3]   # row 0 = top
    bpy.data.images.remove(img)
    return px          # still sRGB-encoded: compared with thresholds as drawn, linearised when stored


def mask_of(path, px):
    """The character's silhouette: <imagen>_mascara.png (tools/arte/mascara.py, rembg) if there is one."""
    from scipy import ndimage
    mpath = path[:-4] + "_mascara.png"
    inside = load(mpath)[:, :, 0] > 0.5 if os.path.exists(mpath) else ~((px > 0.94).all(axis=2))
    # A few pixels in from the edge: the renders carry a white rim light there, which on the flanks
    # turned into pale patches. Samples that fall in the band take the colour just inside.
    return ndimage.binary_erosion(inside, iterations=int(os.environ.get("RR_EROSION", "7")))


def without_lines(px, inside, keep_blobs=False):
    """The design with its dark lines, and everything outside the silhouette, replaced by the nearest
    colour of the character. With keep_blobs, dark spots wider than a line (pupils, nostrils) stay:
    the drawn lines landed where they should not once the model turned (usuario, 02-12-2026: «Se le
    forman líneas negras raras por el cuerpo»), but a face without pupils is blank."""
    from scipy import ndimage
    lum = px @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    dark = lum < 0.2
    if keep_blobs:
        yy, xx = np.mgrid[-4:5, -4:5]
        blobs = ndimage.binary_opening(dark, structure=(xx * xx + yy * yy) <= 16)
        dark = dark & ~ndimage.binary_dilation(blobs, iterations=1)
    _, (iy, ix) = ndimage.distance_transform_edt(dark | ~inside, return_indices=True)
    return px[iy, ix]


LINES = os.environ.get("RR_LINEAS", "1") == "1"   # 0: no drawn lines at all (only spots like pupils)


def box(inside):
    """Bounding box of the silhouette: (x0, y0, x1, y1)."""
    ys, xs = np.nonzero(inside)
    return xs.min(), ys.min(), xs.max(), ys.max()


views = [("front", FRONT, -1.0)]
if BACK != "-":
    views.append(("back", BACK, 1.0))

me = obj.data
n = len(me.vertices)
co = np.array([v.co[:] for v in me.vertices])
nor = np.array([v.normal[:] for v in me.vertices])
mn, mx = co.min(0), co.max(0)
bvh = BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get())
colour = np.zeros((n, 3), dtype=np.float32)
weight = np.zeros(n, dtype=np.float32)
for name, path, sign in views:
    px = load(path)
    inside = mask_of(path, px)
    flat = without_lines(px, inside)
    clean = px if LINES else without_lines(px, inside, keep_blobs=True)
    x0, y0, x1, y1 = box(inside)
    h, w = px.shape[:2]
    direction = mathutils.Vector((0, sign, 0))          # from the surface towards that camera
    for i in range(n):
        ny = nor[i][1] * sign                            # > 0: the surface faces this camera
        if ny <= 0.3:
            continue                                     # side-on: neighbours give it a cleaner colour
        p = mathutils.Vector(co[i]) + direction * 0.004
        hit = bvh.ray_cast(p, direction, 10.0)
        if hit[0] is not None:
            continue                                     # something in front: this view does not see it
        u = (co[i][0] - mn[0]) / (mx[0] - mn[0])
        if sign > 0:
            u = 1.0 - u                                  # seen from behind, the left of the picture is +X
        v = (mx[2] - co[i][2]) / (mx[2] - mn[2])
        xi = int(round(x0 + u * (x1 - x0)))
        yi = int(round(y0 + v * (y1 - y0)))
        xi, yi = min(max(xi, 0), w - 1), min(max(yi, 0), h - 1)
        c = clean[yi, xi] if (ny > 0.6 and inside[yi, xi]) else flat[yi, xi]
        wv = ny * ny
        colour[i] += c * wv
        weight[i] += wv
known = weight > 0
colour[known] /= weight[known, None]
print("COLOR vistos", int(known.sum()), "de", n)

# Vertices no view sees (the sides, between front and back): the design's colour at the same height and
# across, from the clean (lineless) pictures, front or back by the way the surface leans. Diffusing from
# far away dragged the grey of the pelt down the flanks.
unseen = ~known
idx = np.nonzero(unseen)[0]
side = np.zeros((len(idx), 3), dtype=np.float32)
wsum = np.zeros(len(idx), dtype=np.float32)
for name, path, sign in views:
    px = load(path)
    inside = mask_of(path, px)
    flat = without_lines(px, inside)
    x0, y0, x1, y1 = box(inside)
    h, w = px.shape[:2]
    u = (co[idx, 0] - mn[0]) / (mx[0] - mn[0])
    if sign > 0:
        u = 1.0 - u
    v = (mx[2] - co[idx, 2]) / (mx[2] - mn[2])
    xi = np.clip(np.round(x0 + u * (x1 - x0)).astype(int), 0, w - 1)
    yi = np.clip(np.round(y0 + v * (y1 - y0)).astype(int), 0, h - 1)
    wv = np.clip(0.5 + nor[idx, 1] * sign, 0.05, 1.0)
    side += flat[yi, xi] * wv[:, None]
    wsum += wv
colour[idx] = side / wsum[:, None]
# A few passes of averaging over the unseen ones only, to melt the seam with the projected parts.
edges = np.array([e.vertices[:] for e in me.edges])
a, b = edges[:, 0], edges[:, 1]
for _ in range(6):
    acc = np.zeros((n, 3), dtype=np.float32)
    cnt = np.zeros(n, dtype=np.float32)
    np.add.at(acc, b, colour[a]); np.add.at(cnt, b, 1)
    np.add.at(acc, a, colour[b]); np.add.at(cnt, a, 1)
    avg = acc / np.maximum(cnt, 1)[:, None]
    colour[unseen] = 0.5 * colour[unseen] + 0.5 * avg[unseen]
colour = np.where(colour <= 0.04045, colour / 12.92, ((colour + 0.055) / 1.055) ** 2.4).astype(np.float32)
attr = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
attr.data.foreach_set("color", np.hstack([colour, np.ones((n, 1), dtype=np.float32)]).ravel())

# Shading normals from a smoothed copy: the surface keeps its shapes, but the toon terminator follows
# the big volumes instead of the grain of the generated mesh (it came out as grey blotches).
smooth = obj.copy()
smooth.data = obj.data.copy()
bpy.context.scene.collection.objects.link(smooth)
sm = smooth.modifiers.new("suave", "SMOOTH")
sm.factor, sm.iterations = 1.0, 40
dt = obj.modifiers.new("normales", "DATA_TRANSFER")
dt.object = smooth
dt.use_loop_data = True
dt.data_types_loops = {"CUSTOM_NORMAL"}
dt.loop_mapping = "POLYINTERP_NEAREST"
bpy.context.view_layer.objects.active = obj
bpy.ops.object.modifier_apply(modifier=dt.name)
bpy.data.objects.remove(smooth)

toon.dress(obj)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(OUT))
print("GUARDADO", OUT)

if VIEWS:
    toon.stage()
    obj.rotation_mode = "XYZ"        # the glTF importer leaves quaternions, and rotation_euler did nothing
    for name, ang in (("frente", 0), ("tres_cuartos", -40), ("perfil", -90), ("espalda", 180)):
        obj.rotation_euler = (0, 0, math.radians(ang))
        toon.render(VIEWS + "_" + name + ".png", obj)
    obj.rotation_euler = (0, 0, 0)
