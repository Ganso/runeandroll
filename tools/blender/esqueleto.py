# Stage 2 of a character (docs/GDD.md §9.2): skeleton from the joints marked on the front design, automatic
# weights, the weapon in the hand, the animations and their sprite frames.
#
#   blender -b -P tools/blender/esqueleto.py -- <prep.blend> <personaje.json> <salida.blend> <carpeta_fotogramas> [escala]
#
# The joints are pixels of the front design (the square picture Hunyuan3D got), so they map straight onto
# the mesh: x and height through the bounding boxes, depth from a ray through the body (the middle of what
# it crosses). Animations are poses keyed at 12 fps, rendered from the arena's 3/4 camera.
import sys, os, json, math
import bpy, mathutils
import numpy as np
from mathutils import Vector, Quaternion, Matrix
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
import toon

args = sys.argv[sys.argv.index("--") + 1:]
PREP, SPEC, OUT_BLEND, FRAMES = args[:4]
K = float(args[4]) if len(args) > 4 else 1.0
spec = json.load(open(SPEC, encoding="utf-8"))
ROOTDIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# The hand that holds the weapon: the one that faces the camera reads better (the goblin, looking left,
# shows his left side).
WS = spec.get("mano_arma", "R")
OS_ = "L" if WS == "R" else "R"
WSIGN = -1 if WS == "R" else 1          # Y rotation sign that opens that arm outwards

bpy.ops.wm.open_mainfile(filepath=os.path.abspath(PREP))
toon.toon_material("toon")
body = bpy.data.objects["personaje"]
body.rotation_mode = "XYZ"
body.rotation_euler = (0, 0, 0)
bpy.context.view_layer.update()

# --- Joints -------------------------------------------------------------------------------------------
def mask_box(path):
    img = bpy.data.images.load(os.path.join(ROOTDIR, path[:-4] + "_mascara.png"))
    w, h = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, 0] > 0.5
    bpy.data.images.remove(img)
    ys, xs = np.nonzero(a)
    return xs.min(), ys.min(), xs.max(), ys.max()


x0, y0, x1, y1 = mask_box(spec["imagen"])
co = np.array([v.co[:] for v in body.data.vertices])
mn, mx = co.min(0), co.max(0)
bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())


def joint(name):
    px, py = spec[name]
    x = mn[0] + (px - x0) / (x1 - x0) * (mx[0] - mn[0])
    z = mx[2] - (py - y0) / (y1 - y0) * (mx[2] - mn[2])
    # Depth: from the front, the first surface; from behind, the last; the joint sits between them.
    front = bvh.ray_cast(Vector((x, mn[1] - 1, z)), Vector((0, 1, 0)), 10)
    back = bvh.ray_cast(Vector((x, mx[1] + 1, z)), Vector((0, -1, 0)), 10)
    if front[0] is not None and back[0] is not None:
        y = (front[0].y + back[0].y) / 2
    else:
        y = (mn[1] + mx[1]) / 2
    return Vector((x, y, z))


J = {k: joint(k) for k, v in spec.items() if isinstance(v, list) and len(v) == 2 and all(isinstance(n, (int, float)) for n in v)}
for side in ("R", "L"):
    # Keep the knee slightly in front of the hip-ankle line so robes/capes behind the leg never flip IK.
    J["rodilla." + side].y = min(J["cadera." + side].y, J["tobillo." + side].y) - 0.04
    a = J["tobillo." + side]
    J["punta." + side] = Vector((a.x, mn[1] + 0.05, 0.03))
    J["clavicula." + side] = Vector(((J["pecho"].x + J["hombro." + side].x) / 2, J["pecho"].y, J["hombro." + side].z + 0.02))

# --- Armature -----------------------------------------------------------------------------------------
arm_data = bpy.data.armatures.new("esqueleto")
arm = bpy.data.objects.new("esqueleto", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None, connect=False):
    b = eb.new(name)
    b.head, b.tail = J[head], J[tail]
    if parent:
        b.parent = eb[parent]
        b.use_connect = connect
    return b


bone("pelvis", "pelvis", "espina")
bone("espina", "espina", "pecho", "pelvis", True)
bone("pecho", "pecho", "cuello", "espina", True)
bone("cuello", "cuello", "cabeza", "pecho", True)
bone("cabeza", "cabeza", "coronilla", "cuello", True)
for s in ("R", "L"):
    bone("clavicula." + s, "clavicula." + s, "hombro." + s, "pecho")
    bone("brazo." + s, "hombro." + s, "codo." + s, "clavicula." + s, True)
    bone("antebrazo." + s, "codo." + s, "muneca." + s, "brazo." + s, True)
    bone("mano." + s, "muneca." + s, "mano." + s, "antebrazo." + s, True)
    bone("muslo." + s, "cadera." + s, "rodilla." + s, "pelvis")
    bone("pierna." + s, "rodilla." + s, "tobillo." + s, "muslo." + s, True)
    bone("pie." + s, "tobillo." + s, "punta." + s, "pierna." + s, True)
# Feet planted: an IK target per foot (no parent: it stays where it is put) and a pole in front of each
# knee. Without them the idle's bounce slid the feet and looked like dancing (usuario, 02-12-2026).
for s in ("R", "L"):
    t = eb.new("ik_pie." + s)
    t.head, t.tail = J["tobillo." + s], J["punta." + s]
    t.use_deform = False
    pole = eb.new("polo." + s)
    pole.head = J["rodilla." + s] + Vector((0, -0.6, 0))
    pole.tail = pole.head + Vector((0, 0, 0.1))
    pole.use_deform = False
bpy.ops.object.mode_set(mode="OBJECT")

# Bone heat weighting fails on a 2-unit, 90k-vertex body («failed to find solution», no vertex weighted);
# at ten times the size it works. Weigh big, then the armature goes back to its size: the child's parent
# inverse keeps the body where it was.
bpy.ops.object.select_all(action="DESELECT")
for o in (body, arm):
    o.scale = (10, 10, 10)
bpy.context.view_layer.update()
body.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
arm.scale = (1, 1, 1)
bpy.context.view_layer.update()
groups = [g for g in body.vertex_groups]
weighted = sum(1 for v in body.data.vertices if v.groups)
print("PESOS grupos", len(groups), "vertices con peso", weighted, "de", len(body.data.vertices))

# --- Weapons -------------------------------------------------------------------------------------------
def attach(w, side, name):
    """Loads a prepared prop (preparar.py) and parents it to the character. agarre_tipo: «perpendicular» (axe,
    staff, bow: the handle across the fist), «a_lo_largo» (knife: along the hand) or «escudo» (strapped to the
    forearm, its face to the front)."""
    with bpy.data.libraries.load(os.path.join(ROOTDIR, w["malla"])) as (src, dst):
        dst.objects = ["personaje"]
    prop = dst.objects[0]
    bpy.context.scene.collection.objects.link(prop)
    # Loose specks the mesher left around the blade: keep only the big pieces.
    bpy.context.view_layer.objects.active = prop
    bpy.ops.object.select_all(action="DESELECT")
    prop.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o for o in bpy.context.selected_objects]
    biggest = max(len(o.data.vertices) for o in parts)
    keep = [o for o in parts if len(o.data.vertices) > biggest * 0.02]
    for o in parts:
        if o not in keep:
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in keep:
        o.select_set(True)
    bpy.context.view_layer.objects.active = keep[0]
    if len(keep) > 1:
        bpy.ops.object.join()
    prop = bpy.context.view_layer.objects.active
    prop.name = name
    prop.rotation_mode = "XYZ"
    scale = w["largo"] / 2.0                     # preparar.py makes everything 2 units tall
    kind = w.get("agarre_tipo", "perpendicular")
    bone_name = "mano." + side
    grip = J["muneca." + side].lerp(J["mano." + side], w.get("punto_mano", 0.5))
    off = Vector(w.get("desplazamiento", (0.0, 0.0, 0.0)))
    if kind == "escudo":
        # Perpendicular to the hand: its face (mesh -Y) points along the hand (-Z at rest), held from behind.
        sep = Vector((0, 0, -w.get("separacion", 0.08)))
        rot = Matrix.Rotation(math.radians(90), 4, "X")
        m = Matrix.Translation(grip + sep) @ rot @ Matrix.Translation(Vector((0, 0, -w["agarre"] * w["largo"])) + off) @ Matrix.Scale(scale, 4)
    else:
        # Handle (the mesh's Z) forward, blade (its X) down at rest, which in the guard and the swing is the
        # front. With X up the axe's edge faced backwards (usuario, 02-12-2026: «El filo del hacha está al
        # revés, mirando hacia atrás»).
        rot = Matrix(((0, 1, 0), (0, 0, -1), (-1, 0, 0))).to_4x4()
        if kind == "a_lo_largo":
            # A knife: along the hand, point down at rest, so a straight arm thrusts it forward.
            rot = Matrix(((0, -1, 0), (-1, 0, 0), (0, 0, -1))).to_4x4()
        m = Matrix.Translation(grip) @ rot @ Matrix.Translation(Vector((0, 0, -w["agarre"] * w["largo"])) + off) @ Matrix.Scale(scale, 4)
    bpy.context.view_layer.update()
    prop.parent = arm
    prop.parent_type = "BONE"
    prop.parent_bone = bone_name
    bpy.context.view_layer.update()
    prop.matrix_world = m
    return prop


weapon = attach(spec["arma"], WS, "arma") if "arma" in spec else None
offhand = attach(spec["arma2"], OS_, "arma2") if "arma2" in spec else None

# --- Hand magic (Theobald) ----------------------------------------------------------------------------
magic_nodes = []
if "magia_mano" in spec:
    mside = spec["magia_mano"].get("lado", "L")
    mmat = bpy.data.materials.new("magia_mano")
    mmat.use_nodes = True
    mnt = mmat.node_tree
    mnt.nodes.clear()
    mout = mnt.nodes.new("ShaderNodeOutputMaterial")
    mem = mnt.nodes.new("ShaderNodeEmission")
    mem.inputs["Color"].default_value = (1.0, 0.68, 0.18, 1.0)
    mem.inputs["Strength"].default_value = 2.6
    mnt.links.new(mem.outputs["Emission"], mout.inputs["Surface"])
    palm = J["muneca." + mside].lerp(J["mano." + mside], 0.95) + Vector((-0.08 if mside == "L" else 0.08, -0.055, -0.02))
    specs = [("magia_centro", 0.036, Vector((0, 0, 0)), 0.0)]
    for k in range(3):
        ang = k * 2 * math.pi / 3
        specs.append(("magia_chispa_%d" % k, 0.014, Vector((0.0, 0.045 * math.cos(ang), 0.045 * math.sin(ang))), ang))
    for mname, rad, rel, phase in specs:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=rad, location=palm + rel)
        mo = bpy.context.active_object
        mo.name = mname
        mo.data.materials.append(mmat)
        mo.parent = arm
        mo.parent_type = "BONE"
        mo.parent_bone = "mano." + mside
        bpy.context.view_layer.update()
        mo.matrix_world = Matrix.Translation(palm + rel)
        magic_nodes.append((mo, mo.location.copy(), rel, phase, mname == "magia_centro"))

# --- Blink -------------------------------------------------------------------------------------------
# The eyes are painted in the vertex colour, so a closed eye is a second colour layer: the lid's colour
# over each eye and a dark lash line across its lower half. The material mixes the two; blinking is
# keying the mix (usuario, 02-12-2026: «Tendría también que parpadear»).
def blink_layers():
    me = body.data
    n = len(me.vertices)
    col = np.empty(n * 4, dtype=np.float32)
    me.color_attributes["Col"].data.foreach_get("color", col)
    col = col.reshape(n, 4)
    co_r = np.array([v.co[:] for v in me.vertices])
    nor = np.array([v.normal[:] for v in me.vertices])
    u = x0 + (co_r[:, 0] - mn[0]) / (mx[0] - mn[0]) * (x1 - x0)
    v = y0 + (mx[2] - co_r[:, 2]) / (mx[2] - mn[2]) * (y1 - y0)
    img = bpy.data.images.load(os.path.join(ROOTDIR, spec["imagen"]))
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img)
    lin = lambda c: np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    layers = {}
    for eye in spec.get("ojos", []):
        group = eye.get("grupo", "ojos")
        closed = layers.setdefault(group, col.copy())
        cx, cy = eye["centro"]
        rx, ry = eye["radio"]
        d = ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2
        front = nor[:, 1] < -0.15
        sel = (d <= 1.0) & front
        lid = lin(px[eye["parpado"][1], eye["parpado"][0], :3])
        closed[sel, :3] = lid * 0.92
        dy = (v - cy) / ry
        lash = sel & (dy > 0.05) & (dy < 0.55) & (np.abs((u - cx) / rx) < 0.95)
        closed[lash, :3] = lin(np.array(eye["pestana"], dtype=np.float32) / 255.0)
        print("PARPADO", group, int(sel.sum()), "vertices")
    mat = bpy.data.materials["toon"]
    nt = mat.node_tree
    base = next(nd for nd in nt.nodes if nd.type == "ATTRIBUTE" and nd.attribute_name == "Col")
    mixer = next(nd for nd in nt.nodes if nd.type == "MIX" and nd.blend_type == "MULTIPLY")
    feed = base.outputs["Color"]
    for group, closed in layers.items():
        name = "Col_" + group
        attr = me.color_attributes.get(name) or me.color_attributes.new(name, "FLOAT_COLOR", "POINT")
        attr.data.foreach_set("color", closed.ravel())
        an = nt.nodes.new("ShaderNodeAttribute")
        an.attribute_name = name
        mx_node = nt.nodes.new("ShaderNodeMix")
        mx_node.name = "parpado_" + group
        mx_node.data_type = "RGBA"
        mx_node.blend_type = "MIX"
        mx_node.inputs["Factor"].default_value = 0.0
        nt.links.new(feed, mx_node.inputs[6])
        nt.links.new(an.outputs["Color"], mx_node.inputs[7])
        feed = mx_node.outputs[2]
    nt.links.new(feed, mixer.inputs[6])
    return list(layers)


blink_groups = blink_layers()

# --- Animation ----------------------------------------------------------------------------------------
pb = arm.pose.bones
for p in pb:
    p.rotation_mode = "QUATERNION"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
FRONT = Vector((0, -1, 0))


def turn(name, *rots):
    """Rotations given in the armature's axes (X: the character's left; -Y: his front; Z: up), turned
    into the bone's own frame. +X leans forward; -X raises an arm or a thigh to the front."""
    q = Quaternion()
    for axis, deg in rots:
        q = Quaternion(axis, math.radians(deg)) @ q
    m3 = pb[name].bone.matrix_local.to_3x3()
    pb[name].rotation_quaternion = (m3.inverted() @ q.to_matrix() @ m3).to_quaternion()


def move(forward=0.0, up=0.0):
    """Moves the whole body (the pelvis, root of everything) forward and up, in armature units."""
    world = FRONT * forward + Z * up
    pb["pelvis"].location = pb["pelvis"].bone.matrix_local.to_3x3().inverted() @ world


def rest():
    for p in pb:
        p.rotation_quaternion = Quaternion()
        p.location = Vector()


def place(name, offset=Vector(), yaw=0.0):
    """Moves an unparented bone (the IK targets) by a world offset and turns it about Z."""
    pb[name].location = pb[name].bone.matrix_local.to_3x3().inverted() @ offset
    if yaw:
        turn(name, (Z, yaw))


for s in ("R", "L"):
    ik = pb["pierna." + s].constraints.new("IK")
    ik.name = "IK"
    ik.target, ik.subtarget = arm, "ik_pie." + s
    ik.pole_target, ik.pole_subtarget = arm, "polo." + s
    ik.chain_count = 2
    flat = pb["pie." + s].constraints.new("COPY_ROTATION")
    flat.name = "suelo"
    flat.target, flat.subtarget = arm, "ik_pie." + s
    # In the armature's space: the armature is mirrored (scale −1 in X) and a world-space copy decomposed
    # the mirrored matrix wrongly, folding the boots.
    flat.owner_space = flat.target_space = "POSE"


def set_ik(value):
    for s in ("R", "L"):
        pb["pierna." + s].constraints["IK"].influence = value
        pb["pie." + s].constraints["suelo"].influence = value


def knee_score(side, angle):
    pb["pierna." + side].constraints["IK"].pole_angle = math.radians(angle)
    rest()
    move(up=-0.08)
    bpy.context.view_layer.update()
    knee = pb["pierna." + side].head
    rest_knee = pb["pierna." + side].bone.head_local
    return knee.y + 2.0 * abs(knee.x - rest_knee.x)    # forward (−Y) and not splayed sideways


set_ik(1.0)
pole_angles = {}
for s in ("R", "L"):
    pole_angles[s] = min(range(-180, 180, 15), key=lambda a, s=s: knee_score(s, a))
    pb["pierna." + s].constraints["IK"].pole_angle = math.radians(pole_angles[s])
rest()
print("POLO angulo", pole_angles)


def ready(bounce=0.0, breath=0.0, sway=0.0):
    """The fighting stance: axe up, feet planted wide apart (the IK keeps them on the ground), the lead
    foot a little forward. bounce (0–1) sinks the body into the knees, breath (−1–1) lifts the chest,
    sway (−1–1) shifts the weight a little. Calm: no head turns (usuario, 02-12-2026: «El idle parece que
    está bailando. ¿Y si flexiona las rodillas dejando los pies en el suelo, o separa las piernas?»)."""
    # A small flex: with more, the shins tipped forward and the boots crushed against the knees.
    move(up=-0.012 - 0.028 * bounce)
    place("ik_pie.R", Vector((-0.1, 0.04, 0)), -12)
    place("ik_pie.L", Vector((0.1, -0.05, 0)), 10)
    turn("pelvis", (Y, 1.2 * sway))
    turn("espina", (X, 5 + 2 * bounce), (Y, -0.8 * sway))
    turn("pecho", (X, -3 * breath))
    turn("cuello", (X, 1.5 * bounce))
    turn("cabeza", (X, -2 * breath + 2.5 * bounce))
    for s, sign in (("R", -1), ("L", 1)):
        turn("clavicula." + s, (Y, sign * 2.5 * breath))
    turn("brazo.R", (X, -28 - 4 * bounce), (Y, -10))
    turn("antebrazo.R", (X, -62 + 8 * bounce - 3 * breath))
    turn("brazo.L", (X, -30 - 4 * bounce), (Y, 14))
    turn("antebrazo.L", (X, -58 + 8 * bounce))


def key(frame, blink=None, ik=1.0, magic=1.0):
    set_ik(ik)
    for p in pb:
        p.keyframe_insert("rotation_quaternion", frame=frame)
        p.keyframe_insert("location", frame=frame)
    for s in ("R", "L"):
        pb["pierna." + s].constraints["IK"].keyframe_insert("influence", frame=frame)
        pb["pie." + s].constraints["suelo"].keyframe_insert("influence", frame=frame)
    nt = bpy.data.materials["toon"].node_tree
    for g in blink_groups:
        node = nt.nodes["parpado_" + g]
        node.inputs["Factor"].default_value = (blink or {}).get(g, 0.0)
        node.inputs["Factor"].keyframe_insert("default_value", frame=frame)
    if magic_nodes:
        t = (frame - 1) / 16.0
        for mo, base_loc, rel, phase, is_core in magic_nodes:
            if magic <= 0.0:
                mo.scale = (0.0, 0.0, 0.0)
            else:
                pulse = magic * (1.0 + 0.14 * math.sin(2 * math.pi * t + phase))
                mo.scale = (pulse, pulse, pulse)
                if is_core:
                    mo.location = base_loc + Vector((-0.012 * math.sin(2 * math.pi * t), 0.0, 0.0))
                else:
                    a = 2 * math.pi * t + phase
                    mo.location = base_loc - rel + Vector((0.01 * math.sin(a * 2), 0.048 * math.cos(a), 0.048 * math.sin(a)))
            mo.keyframe_insert("location", frame=frame)
            mo.keyframe_insert("scale", frame=frame)


def idle(blinks=None, stance=None, bounces=1):
    """One slow sink into the knees per loop (16 frames), breathing with it: grounded, ready."""
    out = []
    for f in range(1, 18, 2):
        t = (f - 1) / 16.0
        bounce = 0.5 - 0.5 * math.cos(2 * math.pi * bounces * t)
        breath = math.cos(2 * math.pi * t)
        sway = math.sin(2 * math.pi * t)
        st = stance or ready
        out.append((f, (lambda b=bounce, br=breath, sw=sway, st=st: st(b, br, sw)), (blinks or {}).get(f)))
    return out


def lunge(fwd, up, lead, back, arms, fore, wrist, spine, chest, head):
    move(forward=fwd, up=up)
    turn("espina", (X, spine))
    turn("pecho", (X, chest))
    turn("cabeza", (X, head))
    turn("muslo.L", (X, -lead), (Y, 7))
    turn("pierna.L", (X, lead * 0.9))
    turn("pie.L", (X, -lead * 0.2))
    turn("muslo.R", (X, back), (Y, -7))
    turn("pierna.R", (X, 12 + back * 0.4))
    turn("pie.R", (X, -back * 0.5))
    turn("brazo.R", (X, arms), (Y, -12))
    turn("antebrazo.R", (X, fore))
    turn("mano.R", (X, wrist))
    turn("brazo.L", (X, arms), (Y, -4))
    turn("antebrazo.L", (X, fore))
    turn("mano.L", (X, wrist * 0.75))


def cheer(up, arms, fore, spine, head, ik_legs=True):
    """Victory: arms up with the axe overhead, looking up, a hop."""
    if ik_legs:
        ready(0.6 if up < 0 else 0.0)
    move(up=up)
    turn("espina", (X, spine))
    turn("pecho", (X, spine * 0.5))
    turn("cabeza", (X, head))
    turn("brazo.R", (X, arms), (Y, -22))
    turn("antebrazo.R", (X, fore))
    turn("brazo.L", (X, arms + 5), (Y, 26))
    turn("antebrazo.L", (X, fore - 5))
    if not ik_legs:
        for s_, sign in (("R", -1), ("L", 1)):
            turn("muslo." + s_, (X, -18), (Y, sign * 6))
            turn("pierna." + s_, (X, 30))
            turn("pie." + s_, (X, -12))


POSES_BARBARO = {
    "reposo": idle(),
    # Same loop, blinking: the game plays it every few seconds at random, Ulf and the wolf apart.
    "reposo_parpadeo": idle({7: {"ojos": 1.0}, 9: {"ojos": 0.5, "lobo": 1.0}, 11: {"lobo": 0.0}}),
    # A step and a chop: crouch back, axe behind the head, a hop forward and the blow on landing, back
    # to the guard (usuario, 02-12-2026: «que avance el cuerpo hacia adelante al atacar»).
    "ataque": [
        (1, lambda: ready(), None, 1.0),
        (3, lambda: lunge(-0.08, -0.05, 8, 4, -120, -40, 0, -9, -6, -5), None, 0.0),
        (5, lambda: lunge(-0.12, -0.06, 10, 2, -168, -45, -10, -14, -10, -8), None, 0.0),
        (7, lambda: lunge(0.22, 0.07, 32, 18, -150, -40, 10, -4, -2, -2), None, 0.0),
        (8, lambda: lunge(0.40, 0.0, 40, 26, -95, -20, 50, 14, 8, 4), None, 0.0),
        (9, lambda: lunge(0.46, -0.07, 42, 30, -55, -15, 80, 24, 12, 8), None, 0.0),
        (11, lambda: lunge(0.46, -0.08, 42, 30, -38, -10, 90, 28, 14, 10), None, 0.0),
        (14, lambda: lunge(0.25, -0.02, 20, 12, -45, -40, 40, 12, 4, 2), None, 0.0),
        (18, lambda: ready(), None, 1.0),
    ],
    # A hop with the axe raised, then holding it up (the game keeps the last frame until the next wave).
    "victoria": [
        (1, lambda: ready(), None, 1.0),
        (4, lambda: cheer(-0.05, -60, -60, 8, 4), None, 1.0),
        (7, lambda: cheer(0.16, -168, -20, -8, -14, False), None, 0.0),
        (9, lambda: cheer(0.1, -172, -18, -10, -16, False), None, 0.0),
        (11, lambda: cheer(-0.04, -165, -15, -6, -12), None, 1.0),
        (14, lambda: cheer(0.0, -170, -20, -8, -14), None, 1.0),
        (16, lambda: cheer(-0.01, -168, -18, -7, -13), None, 1.0),
    ],
    "golpe": [
        (1, lambda: ready(), None),
        (3, lambda: (ready(), move(forward=-0.1, up=0.01), turn("espina", (X, -14)), turn("pecho", (X, -8)),
                     turn("cabeza", (X, -16), (Z, -10)), turn("brazo.L", (X, -12), (Y, 34)), turn("antebrazo.L", (X, -30))),
         {"ojos": 1.0, "lobo": 1.0}),
        (5, lambda: (ready(0.4), move(forward=-0.06), turn("espina", (X, -6)), turn("cabeza", (X, -6))),
         {"ojos": 0.0, "lobo": 0.0}),
        (8, lambda: ready(), None),
    ],
}



# --- The goblin -----------------------------------------------------------------------------------------
def ready_goblin(bounce=0.0, breath=0.0, sway=0.0):
    """A goblin's guard: crouched, jittery, the knife forward in his right hand, the left arm out for
    balance, head up to look at the hero over his hunch."""
    move(up=-0.035 - 0.035 * bounce)
    place("ik_pie.R", Vector((-0.09, 0.05, 0)), -14)
    place("ik_pie.L", Vector((0.09, -0.05, 0)), 12)
    turn("pelvis", (Y, 2.0 * sway))
    turn("espina", (X, 12 + 3 * bounce), (Y, -1.5 * sway))
    turn("pecho", (X, 4 - 3 * breath))
    turn("cuello", (X, -6))
    turn("cabeza", (X, -8 - 2 * breath + 3 * bounce), (Z, 6 * sway))
    turn("brazo." + WS, (X, -38 - 5 * bounce), (Y, WSIGN * 8))
    turn("antebrazo." + WS, (X, -50 + 6 * bounce))
    turn("mano." + WS, (X, -10))
    turn("brazo." + OS_, (X, -18), (Y, -WSIGN * (28 + 4 * breath)))
    turn("antebrazo." + OS_, (X, -34 - 6 * bounce))


def stab(fwd, up, lead, back, arm, fore, spine, chest, head):
    lunge(fwd, up, lead, back, -20, -30, 0, spine, chest, head)
    turn("brazo." + WS, (X, arm), (Y, WSIGN * 6))
    turn("antebrazo." + WS, (X, fore))
    turn("mano." + WS, (X, 0))
    turn("brazo." + OS_, (X, -10), (Y, -WSIGN * 40))
    turn("antebrazo." + OS_, (X, -20))


def fall(back, down, tilt, spine, head, legs, arms):
    """Falling on his back: the pelvis is the root, so the body tips back about it while it drops."""
    move(forward=-back, up=-down)
    turn("pelvis", (X, -tilt))
    turn("espina", (X, -spine))
    turn("cabeza", (X, -head))
    for s, sign in (("R", -1), ("L", 1)):
        turn("muslo." + s, (X, -legs), (Y, sign * 10))
        turn("pierna." + s, (X, legs * 0.6))
        turn("brazo." + s, (X, -arms), (Y, sign * 50))
        turn("antebrazo." + s, (X, -30))


POSES_GOBLIN = {
    "reposo": idle(stance=ready_goblin, bounces=2),
    "reposo_parpadeo": idle({7: {"ojos": 1.0}, 9: {"ojos": 0.5}}, stance=ready_goblin, bounces=2),
    # A hop and a stab: the knife cocks back, he leaps and thrusts on landing, then scuttles back.
    "ataque": [
        (1, lambda: ready_goblin(), None, 1.0),
        (3, lambda: stab(-0.1, -0.06, 6, 4, 15, -110, 2, 0, -6), None, 0.0),
        (5, lambda: stab(0.25, 0.1, 30, 20, -60, -40, 14, 6, -10), None, 0.0),
        (6, lambda: stab(0.42, 0.0, 38, 26, -88, -5, 22, 10, -12), None, 0.0),
        (8, lambda: stab(0.46, -0.04, 40, 28, -92, 0, 24, 10, -12), None, 0.0),
        (11, lambda: stab(0.2, 0.03, 18, 10, -50, -40, 12, 4, -8), None, 0.0),
        (14, lambda: ready_goblin(), None, 1.0),
    ],
    "golpe": [
        (1, lambda: ready_goblin(), None),
        (3, lambda: (ready_goblin(), move(forward=-0.14, up=0.02), turn("espina", (X, -10)), turn("cabeza", (X, -22), (Z, 12)),
                     turn("brazo." + OS_, (X, -40), (Y, -WSIGN * 50))), {"ojos": 1.0}),
        (5, lambda: (ready_goblin(0.5), move(forward=-0.08)), {"ojos": 0.0}),
        (8, lambda: ready_goblin(), None),
    ],
    "muerte": [
        (1, lambda: ready_goblin(), None, 1.0),
        (3, lambda: fall(0.12, -0.04, 10, 18, 25, 10, 60), {"ojos": 1.0}, 0.0),
        (6, lambda: fall(0.35, 0.35, 55, 25, 20, 40, 120), {"ojos": 1.0}, 0.0),
        (8, lambda: fall(0.5, 0.62, 82, 10, 5, 70, 150), {"ojos": 1.0}, 0.0),
        (9, lambda: fall(0.52, 0.56, 80, 12, 8, 66, 145), {"ojos": 1.0}, 0.0),
        (12, lambda: fall(0.52, 0.62, 84, 10, 4, 72, 155), {"ojos": 1.0}, 0.0),
    ],
}

# --- The other heroes ---------------------------------------------------------------------------------------
def base_stance(bounce, breath, sway, sink=0.015, feet=0.09):
    """Planted feet (IK), a soft sink into the knees, breathing: what every hero's guard shares."""
    move(up=-sink - 0.026 * bounce)
    place("ik_pie.R", Vector((-feet, 0.04, 0)), -10)
    place("ik_pie.L", Vector((feet, -0.05, 0)), 10)
    turn("pelvis", (Y, 1.0 * sway))
    turn("espina", (X, 4 + 1.5 * bounce), (Y, -0.6 * sway))
    turn("pecho", (X, -3 * breath))
    turn("cabeza", (X, -2 * breath + 2 * bounce))
    for s_, sign in (("R", -1), ("L", 1)):
        turn("clavicula." + s_, (Y, sign * 2 * breath))


def arms(w=None, o=None):
    """Weapon arm and off arm: (upper X, upper outward, forearm X, hand X); outward is mirrored per side."""
    if w:
        turn("brazo." + WS, (X, w[0]), (Y, WSIGN * w[1]))
        turn("antebrazo." + WS, (X, w[2]))
        turn("mano." + WS, (X, w[3]))
    if o:
        turn("brazo." + OS_, (X, o[0]), (Y, -WSIGN * o[1]))
        turn("antebrazo." + OS_, (X, o[2]))
        turn("mano." + OS_, (X, o[3]))


def step(fwd, up, lead, back, spine, chest, head):
    """A step or a hop forward with the legs posed by hand (the IK is off in these frames)."""
    lunge(fwd, up, lead, back, -20, -30, 0, spine, chest, head)


# Hildur: sword (weapon hand) and shield (off forearm).
def ready_paladina(bounce=0.0, breath=0.0, sway=0.0):
    base_stance(bounce, breath, sway)
    arms((-28 - 3 * bounce, 12, -72, 25), (-48, 18, -62, 0))


# Theobald: the staff upright at his side, the other palm turned horizontal upward with a subtle magic glow.
def ready_mago(bounce=0.0, breath=0.0, sway=0.0):
    base_stance(bounce, breath, sway, sink=0.01, feet=0.07)
    arms((-16, 10, -58 + 4 * breath, 0), (-30 - 3 * breath, 18, -58, 0))
    turn("antebrazo." + OS_, (Z, 45), (X, -58))
    turn("mano." + OS_, (Z, 45), (X, -10))


# Elowen: the bow low and diagonal in her weapon hand, the drawing hand relaxed by the quiver.
def ready_arquera(bounce=0.0, breath=0.0, sway=0.0):
    base_stance(bounce, breath, sway, sink=0.012, feet=0.1)
    arms((-28, 12, -22, 0), (-12, 10, -40, 0))


POSES_PALADINA = {
    "reposo": idle(stance=ready_paladina),
    "reposo_parpadeo": idle({7: {"ojos": 1.0}, 9: {"ojos": 0.5}}, stance=ready_paladina),
    # Shield first, a step and a diagonal cut over it, back to the guard.
    "ataque": [
        (1, lambda: ready_paladina(), None, 1.0),
        (3, lambda: (step(-0.06, -0.04, 6, 4, -6, -4, -4), arms((-155, 18, -55, 0), (-62, 12, -60, 0))), None, 0.0),
        (5, lambda: (step(0.24, 0.05, 28, 18, 4, 2, -2), arms((-160, 16, -40, 10), (-60, 10, -58, 0))), None, 0.0),
        (7, lambda: (step(0.4, -0.04, 36, 24, 18, 10, 4), arms((-70, 8, -12, 55), (-40, 18, -50, 0))), None, 0.0),
        (9, lambda: (step(0.42, -0.06, 38, 26, 22, 12, 6), arms((-40, 4, -8, 75), (-36, 20, -48, 0))), None, 0.0),
        (12, lambda: (step(0.2, -0.02, 18, 10, 10, 4, 2), arms((-40, 10, -50, 40), (-46, 18, -60, 0))), None, 0.0),
        (15, lambda: ready_paladina(), None, 1.0),
    ],
    "golpe": [
        (1, lambda: ready_paladina(), None),
        (3, lambda: (ready_paladina(), move(forward=-0.06, up=-0.06), turn("espina", (X, 8)), turn("pecho", (X, 4)),
                     turn("cabeza", (X, 6)), arms((-18, 18, -50, 10), (-112, -28, -32, 18))), {"ojos": 1.0}),
        (7, lambda: (ready_paladina(0.4), move(forward=-0.04, up=-0.04), turn("espina", (X, 6)),
                     arms((-18, 18, -50, 10), (-104, -24, -36, 15))), {"ojos": 0.0}),
        (12, lambda: ready_paladina(), None),
    ],
    "victoria": [
        (1, lambda: ready_paladina(), None, 1.0),
        (4, lambda: (ready_paladina(0.8), arms((-60, 14, -60, 10), (-50, 20, -60, 0))), None, 1.0),
        (8, lambda: (ready_paladina(), move(up=0.02), turn("cabeza", (X, -12)), arms((-172, 14, -10, 75), (-30, 35, -40, 0))), None, 1.0),
        (16, lambda: (ready_paladina(), turn("cabeza", (X, -10)), arms((-170, 14, -12, 75), (-28, 35, -40, 0))), None, 1.0),
    ],
}

POSES_MAGO = {
    "reposo": idle(stance=ready_mago),
    "reposo_parpadeo": idle({7: {"ojos": 1.0}, 9: {"ojos": 0.5}}, stance=ready_mago),
    # A spell: both arms gather up, he rises on his toes, then thrusts staff and palm at the enemy.
    "ataque": [
        (1, lambda: ready_mago(), None, 1.0),
        (4, lambda: (ready_mago(0.6), move(up=0.03), turn("espina", (X, -8)), turn("cabeza", (X, -10)),
                     arms((-150, 14, -40, 50), (-125, 26, -30, 0))), None, 1.0),
        (7, lambda: (ready_mago(0.9), move(forward=0.08), turn("espina", (X, 14)), turn("pecho", (X, 6)),
                     arms((-88, 6, -8, 20), (-86, 6, -6, -20))), None, 1.0),
        (10, lambda: (ready_mago(0.8), move(forward=0.08), turn("espina", (X, 12)), arms((-84, 6, -10, 20), (-82, 8, -8, -20))), None, 1.0),
        (16, lambda: ready_mago(), None, 1.0),
    ],
    "golpe": [
        (1, lambda: ready_mago(), None, 1.0, 1.0),
        (3, lambda: (ready_mago(), move(forward=-0.08), turn("espina", (X, -12)), turn("cabeza", (X, -16), (Z, 10)),
                     arms(None, (-60, 40, -50, 0))), {"ojos": 1.0}, 1.0, 0.0),
        (5, lambda: (ready_mago(0.5), move(forward=-0.04)), {"ojos": 0.0}, 1.0, 0.0),
        (8, lambda: ready_mago(), None, 1.0, 1.0),
    ],
    "victoria": [
        (1, lambda: ready_mago(), None, 1.0),
        (4, lambda: (ready_mago(0.9), arms((-60, 12, -60, 0), (-40, 24, -40, 0))), None, 1.0),
        (8, lambda: (ready_mago(), move(up=0.03), turn("cabeza", (X, -12)), arms((-170, 12, -15, 75), (-150, 30, -20, 0))), None, 1.0),
        (16, lambda: (ready_mago(), turn("cabeza", (X, -10)), arms((-168, 12, -15, 75), (-148, 30, -20, 0))), None, 1.0),
    ],
}

POSES_ARQUERA = {
    "reposo": idle(stance=ready_arquera),
    "reposo_parpadeo": idle({7: {"ojos": 1.0}, 9: {"ojos": 0.5}}, stance=ready_arquera),
    # Raise the bow, draw to the cheek, loose, and the drawing arm flies back.
    "ataque": [
        (1, lambda: ready_arquera(), None, 1.0),
        (3, lambda: (ready_arquera(), turn("espina", (Z, -WSIGN * 8)), arms((-86, 4, -4, 0), (-80, 6, -30, 0))), None, 1.0),
        (6, lambda: (ready_arquera(), turn("espina", (Z, -WSIGN * 14)), turn("cabeza", (Z, WSIGN * 10)),
                     arms((-88, 2, -2, 0), (-84, -30, -130, 0))), None, 1.0),
        (8, lambda: (ready_arquera(), turn("espina", (Z, -WSIGN * 14)), turn("cabeza", (Z, WSIGN * 10)),
                     arms((-88, 2, -2, 0), (-84, -34, -132, 0))), None, 1.0),
        (9, lambda: (ready_arquera(), turn("espina", (Z, -WSIGN * 10)), arms((-90, 2, 0, 0), (-70, -60, -60, 0))), None, 1.0),
        (14, lambda: ready_arquera(), None, 1.0),
    ],
    "golpe": [
        (1, lambda: ready_arquera(), None),
        (3, lambda: (ready_arquera(), move(forward=-0.1), turn("espina", (X, -12)), turn("cabeza", (X, -16), (Z, -8))), {"ojos": 1.0}),
        (5, lambda: (ready_arquera(0.5), move(forward=-0.05)), {"ojos": 0.0}),
        (8, lambda: ready_arquera(), None),
    ],
    "victoria": [
        (1, lambda: ready_arquera(), None, 1.0),
        (4, lambda: (ready_arquera(0.8), arms((-50, 10, -40, 0), (-30, 20, -40, 0))), None, 1.0),
        (8, lambda: (ready_arquera(), move(up=0.02), turn("cabeza", (X, -10)), arms((-168, 12, -10, 0), (-40, 40, -60, 0))), None, 1.0),
        (16, lambda: (ready_arquera(), turn("cabeza", (X, -8)), arms((-166, 12, -10, 0), (-38, 40, -60, 0))), None, 1.0),
    ],
}

POSE_SETS = {"barbaro": POSES_BARBARO, "goblin": POSES_GOBLIN, "paladina": POSES_PALADINA, "mago": POSES_MAGO, "arquera": POSES_ARQUERA}
POSES = POSE_SETS[spec.get("animaciones", "barbaro")]
# The goblin's death is a one-way trip: nothing after it.
scn = bpy.context.scene
scn.render.fps = 12
if spec.get("mirar", "derecha") == "derecha":
    # 3/4 facing the enemies on the right. Turned the other way the wolf on his left shoulder hid behind
    # his head, so the hero is mirrored and turned; the key light still comes from the left.
    cam = toon.stage(width=int(900 * K), height=int(900 * K), ortho=2.9, target_z=1.15, cam_x=0.3)
    arm.rotation_mode = "XYZ"
    arm.scale = (-1, 1, 1)
    arm.rotation_euler = (0, 0, math.radians(40))
else:
    # Enemies face the hero, on the left: as modelled, turned the other way, framed so the lunge fits.
    # Wider and shifted the other way: the lunge goes left, but the death falls back to the right and the
    # body lying down is longer than it is tall (the first renders cut it at the frame's edge).
    cam = toon.stage(width=int(900 * K), height=int(900 * K), ortho=3.5, target_z=1.2, cam_x=0.3)
    arm.rotation_mode = "XYZ"
    arm.rotation_euler = (0, 0, math.radians(-40))
os.makedirs(FRAMES, exist_ok=True)
ONLY = [a for a in os.environ.get("RR_SOLO", "").split(",") if a]
for name, poses in POSES.items():
    if ONLY and name not in ONLY:
        continue
    action = bpy.data.actions.new(name)
    arm.animation_data_create()
    arm.animation_data.action = action
    mat_nt = bpy.data.materials["toon"].node_tree
    if mat_nt.animation_data:
        mat_nt.animation_data.action = None
    escala_tiempo = 2 if name == "ataque" else 1
    for entry in poses:
        frame, pose, blink = entry[:3]
        frame = 1 + (frame - 1) * escala_tiempo
        rest()
        pose()
        key(frame, blink, entry[3] if len(entry) > 3 else 1.0, entry[4] if len(entry) > 4 else 1.0)
    last = 1 + (poses[-1][0] - 1) * escala_tiempo
    loop = name.startswith("reposo")
    end = last - 1 if loop else last        # a loop does not repeat its first frame
    os.makedirs(os.path.join(FRAMES, name), exist_ok=True)
    for f in range(1, end + 1):
        scn.frame_set(f)
        toon.render(os.path.join(FRAMES, name, "%02d.png" % f))
    print("ANIM", name, end, "fotogramas")

rest()
arm.animation_data.action = bpy.data.actions.get("reposo") or arm.animation_data.action
scn.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(OUT_BLEND))
print("GUARDADO", OUT_BLEND)
