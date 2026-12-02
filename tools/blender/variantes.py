# Renders the 3/4 arena view of a prepared character in several looks, to choose one.
#   blender -b -P tools/blender/variantes.py -- <prep.blend> <prefijo_salida> <variante>[,<variante>...]
# Variants: bandas (two flat bands + hull outline), bandas_lineas (+ Freestyle contours from the 3D),
#           plano (flat colour + hull outline), plano_lineas, cel (colours flattened by material + bands).
# Must come last in the list: cel flattens the colours for the rest of the run.
import sys, os, math, bpy
sys.path.insert(0, os.path.dirname(__file__))
import toon

args = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(args[0]))
obj = bpy.data.objects["personaje"]
obj.rotation_mode = "XYZ"
obj.rotation_euler = (0, 0, math.radians(-40))
K = float(os.environ.get("RR_ESCALA", "1"))
toon.stage(width=int(600 * K), height=int(900 * K))
scn = bpy.context.scene
import numpy as np


def lab(rgb):
    """Linear RGB to CIE Lab (D65)."""
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = rgb @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[:, 1] - 16, 500 * (f[:, 0] - f[:, 1]), 200 * (f[:, 1] - f[:, 2])], 1)


def flatten_colours(obj, k=10, light_weight=0.3, seed=3):
    """Classic cel needs flat local colours: the design is a soft render with its shading painted in.
    k-means in Lab with lightness weighted down groups by material (skin, beard, leather, pelt) rather
    than by how lit it was; each group takes its median colour."""
    attr = obj.data.color_attributes["Col"]
    n = len(attr.data)
    col = np.empty(n * 4, dtype=np.float32)
    attr.data.foreach_get("color", col)
    col = col.reshape(n, 4)[:, :3]
    feat = lab(col)
    feat[:, 0] *= light_weight
    rng = np.random.default_rng(seed)
    centres = feat[rng.choice(n, k, replace=False)]
    for _ in range(25):
        d = ((feat[:, None, :] - centres[None, :, :]) ** 2).sum(2)
        lab_id = d.argmin(1)
        for j in range(k):
            sel = feat[lab_id == j]
            if len(sel):
                centres[j] = sel.mean(0)
    # Speckles: each vertex takes the group most of its neighbours (and itself) belong to, a few times.
    me = obj.data
    edges = np.array([e.vertices[:] for e in me.edges])
    a, b = edges[:, 0], edges[:, 1]
    for _ in range(12):
        votes = np.zeros((n, k), dtype=np.float32)
        votes[np.arange(n), lab_id] += 1.5
        np.add.at(votes, (a, lab_id[b]), 1.0)
        np.add.at(votes, (b, lab_id[a]), 1.0)
        lab_id = votes.argmax(1)
    out = col.copy()
    for j in range(k):
        sel = lab_id == j
        if sel.any():
            out[sel] = np.median(col[sel], axis=0)
    attr.data.foreach_set("color", np.hstack([out, np.ones((n, 1), dtype=np.float32)]).ravel())


ramp = bpy.data.materials["toon"].node_tree.nodes["Color Ramp"].color_ramp
flattened = False
for variant in args[2].split(","):
    flat = variant.startswith("plano")
    if variant.startswith("cel") and not flattened:
        flatten_colours(obj)
        flattened = True
    ramp.elements[0].color = (1, 1, 1, 1) if flat else toon.SHADOW
    scn.render.use_freestyle = variant.endswith("_lineas")
    if scn.render.use_freestyle:
        vl = scn.view_layers[0]
        fs = vl.freestyle_settings
        ls = fs.linesets[0] if fs.linesets else fs.linesets.new("lineas")
        ls.select_by_visibility = True
        ls.select_by_edge_types = True
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = False
        ls.select_contour = True
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("trazo")
        ls.linestyle.color = (0.03, 0.02, 0.04)
        ls.linestyle.thickness = 2.2
        scn.render.line_thickness_mode = "ABSOLUTE"
    toon.render(args[1] + "_" + variant + ".png")
