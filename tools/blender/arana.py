"""Render procedural animations for the giant spider (arana.blend) without bipedal rigging."""
import math
import os
import sys
import bpy

sys.path.insert(0, os.path.dirname(__file__))
import toon

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND = os.path.join(ROOT, "tools", "arte", "generado", "arana.blend")
OUT_DIR = os.path.join(ROOT, "tools", "arte", "generado", "renders", "arana")


def main() -> None:
    bpy.ops.wm.open_mainfile(filepath=BLEND)
    obj = bpy.data.objects["personaje"]
    toon.dress(obj, hull=False)

    # Face slightly towards the left (hero side), matching enemy orientation.
    base_loc = (0.0, 0.0, 0.0)
    base_rot = (0.0, 0.0, math.radians(-22.0))
    base_scale = (0.95, 0.95, 0.95)
    toon.stage(width=760, height=760, ortho=6.0, elevation=14.0, target_z=0.65, cam_x=0.0)

    anims = {
        "reposo": 12,
        "reposo_parpadeo": 12,
        "ataque": 18,
        "golpe": 10,
        "muerte": 14,
    }
    for anim, count in anims.items():
        adir = os.path.join(OUT_DIR, anim)
        os.makedirs(adir, exist_ok=True)
        for i in range(count):
            t = i / max(1, count - 1)
            lx, ly, lz = base_loc
            rx, ry, rz = base_rot
            sx, sy, sz = base_scale
            if anim in ("reposo", "reposo_parpadeo"):
                phase = 2.0 * math.pi * (i / count)
                lz += 0.025 * math.sin(phase)
                sz *= 1.0 + 0.04 * math.sin(phase)
                sx *= 1.0 - 0.02 * math.sin(phase)
            elif anim == "ataque":
                if t < 0.35:
                    k = t / 0.35
                    rx -= math.radians(18.0) * k
                    lx += 0.14 * k
                    lz += 0.08 * k
                elif t < 0.65:
                    k = (t - 0.35) / 0.30
                    rx += math.radians(22.0) * math.sin(k * math.pi)
                    lx -= 0.36 * math.sin(k * math.pi)
                    lz += 0.18 * math.sin(k * math.pi)
                else:
                    k = (t - 0.65) / 0.35
                    lx += 0.0
                    lz += 0.02 * (1.0 - k)
            elif anim == "golpe":
                k = math.sin(t * math.pi)
                lx += 0.22 * k
                ry += math.radians(16.0) * k
                lz += 0.06 * k
            elif anim == "muerte":
                k = min(1.0, t * 1.15)
                ry += math.radians(165.0) * k
                lz += 0.38 * k
                sz *= 1.0 - 0.18 * k
            obj.location = (lx, ly, lz)
            obj.rotation_euler = (rx, ry, rz)
            obj.scale = (sx, sy, sz)
            toon.render(os.path.join(adir, "%02d.png" % (i + 1)), obj)


if __name__ == "__main__":
    main()
