"""Original 3D models and animation for the nine spellcasters, rendered offline on CPU.
Run from the root with python3 tools/arte/bestiario.py [--render] [enemy...].
Coordinates are in model units, Y up. Geometry is rebuilt at each animation sample.
"""

import itertools
import sys
from functools import lru_cache
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import numpy as np
from numba import njit
from PIL import Image

OUT = Path("tools/arte/generado/bestiario")
PREVIEW = Path("build/evidencias/bestiario")
ANIMS = {"reposo": 14, "reposo_parpadeo": 10, "ataque": 19, "golpe": 8, "muerte": 14}


@njit(cache=True)
def raster(points, triangles, depth, canvas, rgb, gloss):
    for ids in triangles:
        p, q, r = points[ids[0]], points[ids[1]], points[ids[2]]
        ax, ay, az = p[0], p[1], p[2]
        ux, uy, uz = q[0] - ax, q[1] - ay, q[2] - az
        vx, vy, vz = r[0] - ax, r[1] - ay, r[2] - az
        cross = ux * vy - uy * vx
        if abs(cross) < 0.0001:
            continue
        nx, ny = (uy * vz - uz * vy) / cross, (uz * vx - ux * vz) / cross
        nz = 1 / sqrt(nx * nx + ny * ny + 1)
        nx, ny = nx * nz, ny * nz
        light = min(1.0, max(0.0, 0.54 * nz - 0.54 * nx - 0.64 * ny))
        diff = (
            0.48
            + 0.26 * light
            + (0.24 if light > 0.22 else 0)
            + (0.1 if light > 0.82 else 0)
        )
        sheen = max(0.0, 0.87 * nz - 0.34 * nx - 0.354 * ny) ** (36 if gloss else 16)
        rim = max(0.0, 0.87 * nx - 0.48 * ny - 0.15 * nz) ** 3
        spec = sheen * (126 if gloss else 32)
        lit = max(0.0, 0.65 - light)
        if gloss == 2:
            diff, spec, lit = 1.08, 36 * light, 0.0
        red = min(255.0, rgb[0] * diff + spec + 111 * rim + 12 * lit)
        green = min(255.0, rgb[1] * diff + spec * 0.89 + 152 * rim + 7 * lit)
        blue = min(255.0, rgb[2] * diff + spec * 0.75 + 207 * rim + 44 * lit)
        for y in range(
            max(0, int(min(ay, q[1], r[1]))),
            min(depth.shape[0], int(max(ay, q[1], r[1])) + 1),
        ):
            for x in range(
                max(0, int(min(ax, q[0], r[0]))),
                min(depth.shape[1], int(max(ax, q[0], r[0])) + 1),
            ):
                a = ((x - ax) * vy - (y - ay) * vx) / cross
                b = (ux * (y - ay) - uy * (x - ax)) / cross
                if a < -0.00001 or b < -0.00001 or a + b > 1.00001:
                    continue
                d = az + a * uz + b * vz
                if d > depth[y, x]:
                    depth[y, x] = d
                    canvas[y, x, 0] = red
                    canvas[y, x, 1] = green
                    canvas[y, x, 2] = blue
                    canvas[y, x, 3] = 255


@njit(cache=True)
def shade(z, canvas):
    # Contact shadows and ambient occlusion, sampled in camera space.
    for y in range(32, z.shape[0] - 32):
        for x in range(32, z.shape[1] - 32):
            d = z[y, x]
            if d < -9999:
                continue
            occ = 0.0
            for k in (3, 8, 18, 29):
                for i, j in (
                    (k, 0),
                    (-k, 0),
                    (0, k),
                    (0, -k),
                    (k, -k),
                    (-k, -k),
                    (-k, k),
                    (k, k),
                ):
                    delta = z[y + i, x + j] - d
                    if k * 0.92 < delta < 130:
                        occ += min(1.0, delta / (2 * k))
            for c in range(3):
                canvas[y, x, c] *= 1 - min(0.46, occ * 0.025)


def rx(a):
    return np.array([[1.0, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]])


def ry(a):
    return np.array([[cos(a), 0, sin(a)], [0, 1.0, 0], [-sin(a), 0, cos(a)]])


def rz(a):
    return np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1.0]])


@lru_cache(None)
def mesh(n, m):
    return np.array(
        [
            (j * n + i, j * n + (i + 1) % n, (j + 1) * n + i)
            if k == 0
            else (j * n + (i + 1) % n, (j + 1) * n + i, (j + 1) * n + (i + 1) % n)
            for j in range(m - 1)
            for i in range(n)
            for k in range(2)
        ]
    )


@lru_cache(None)
def circle(n):
    a = np.arange(n) * tau / n
    return np.cos(a), np.sin(a)


def draw(p, vertices, faces, color, rot=None):
    if rot is not None:
        vertices = vertices @ rot.T
    screen = (vertices + p) @ camera.T + origin
    palette = tuple(bytes.fromhex(color[-6:]))
    raster(
        screen,
        faces,
        zbuffer,
        canvas,
        palette,
        2 if color.startswith("*") else int(color.startswith("+")),
    )


def lathe(p, profile, color, n=24, rot=None, width=1.0, pleats=0.0):
    x, z = circle(n)
    v = np.empty((len(profile), n, 3))
    for j, (y, r) in enumerate(profile):
        radius = (
            r if not pleats else r * (1 + pleats * np.cos(8 * np.arange(n) * tau / n))
        )
        v[j, :, 0], v[j, :, 1], v[j, :, 2] = x * radius, y, z * radius * width
    draw(p, v.reshape((-1, 3)), mesh(n, len(profile)), color, rot)


@lru_cache(None)
def sphere(n):
    x, z = circle(n)
    t = np.linspace(-pi / 2, pi / 2, n // 2 + 1)[:, None]
    return np.stack((np.cos(t) * x, np.sin(t) + x * 0, np.cos(t) * z), axis=2).reshape(
        -1, 3
    )


def bead(p, r, c, rot=None, n=18):
    draw(p, sphere(n) * r, mesh(n, n // 2 + 1), c, rot)


def rod(a, b, r, c, tip=None, n=12):
    delta = np.subtract(b, a)
    length = np.linalg.norm(delta)
    if length < 0.001:
        return
    y = delta / length
    x = np.array([y[1], -y[0], 0.0])
    if abs(y[2]) > 0.998:
        x = np.array([1.0, 0, 0])
    x /= np.linalg.norm(x)
    rot = np.column_stack((x, y, np.cross(x, y)))
    t = r if tip is None else tip
    lathe(a, [(0, 0), (0, r), (length, t), (length, 0)], c, n, rot)


def cord(path, r, c, tip=None):
    for i, (a, b) in enumerate(itertools.pairwise(path)):
        rad = r if tip is None else r + (tip - r) * i / (len(path) - 1)
        end = r if tip is None else r + (tip - r) * (i + 1) / (len(path) - 1)
        rod(a, b, rad, c, end, 9)
        if i:
            bead(a, rad, c, n=10)


def ring(p, r, w, c, rot=None, arc=tau):
    x = np.arange(37) * arc / 36
    u, v = circle(8)
    rr = r + w * u
    pts = np.stack(
        (np.cos(x[:, None]) * rr, np.sin(x[:, None]) * rr, w * v + 0 * x[:, None]),
        axis=2,
    )
    draw(p, pts.reshape(-1, 3), mesh(8, 37), c, rot)


def stone(p, w, h, c, tilt=0):
    lathe(p, [(-h, 0), (-h * 0.2, w), (h * 0.4, w * 0.85), (h, 0)], c, 5, rz(tilt))


GOLD, BRASS, BRONZE = "+ffc865", "+df8336", "+924324"
INK, BLACK, STEEL = "29203f", "140e25", "+8598bd"
ICE, SNOW, MINT, EMBER = "+7ce9ff", "f9f4ed", "*4fffd9", "*ff7d20"
BONE, WINE, BLUE = "ffdda2", "851637", "233364"


class Pose:
    def __init__(self, number, action, frame):
        t = frame / max(1, ANIMS[action] - 1)
        self.phase = frame * tau / ANIMS[action] + number * 0.75
        self.wave = sin(self.phase)
        self.attack = (
            max(0.0, sin(pi * (t - 0.23) / 0.54)) ** 2 if action == "ataque" else 0.0
        )
        self.prep = sin(pi * t / 0.34) if action == "ataque" and t < 0.34 else 0.0
        self.hit = sin(t * pi) * (1 - t) * 1.6 if action == "golpe" else 0.0
        self.fall = t * t * (3 - 2 * t) if action == "muerte" else 0.0
        self.lid = (
            1 - 0.95 * max(0, sin(pi * (t - 0.32) / 0.34))
            if action == "reposo_parpadeo"
            else 1.0
        )
        self.lift = 1.6 * self.wave - 3 * self.prep + 2 * self.attack - 4 * self.hit
        self.swing = self.attack * 17 - self.prep * 6


def weaver(m):
    # A levitating moth. Crystalline wing fans, spindle, six hands and trails of salt.
    y = 53 + m.lift * 1.6
    for s in (-1, 1):
        for i in range(3):
            wing = (s * (18 + 4 * m.wave + 7 * m.prep), y + 17 - i * 12, -8 - i)
            tilt = -s * (0.55 + i * 0.42 + 0.11 * m.wave + 0.35 * m.attack)
            bead(wing, (8 - i, 25 - i * 4, 2), "365caa", rz(tilt))
            bead(np.add(wing, (0, 0, 1)), (6 - i, 23 - i * 4, 1.5), ICE, rz(tilt))
            bead(np.add(wing, (3 * s, 4 - i * 2, 2.4)), (3, 6, 1), BLUE, rz(tilt))
            stone(
                (wing[0] + s * (13 - i * 2), wing[1] + 18 - i * 8, wing[2]),
                3,
                8,
                "+d4ffff",
                tilt,
            )
        cord(
            [
                (s * 4, y + 22, 6),
                (s * 10, y + 34, 4),
                (s * 16, y + 38, 2),
                (s * 17, y + 35, 4),
            ],
            0.95,
            INK,
            0.55,
        )
        bead((s * 17, y + 35, 4), 2.3, MINT)
    # Layered train, cut like a snowflake.
    for j in range(3):
        lathe(
            (0, y - 18 * j * 0.59, 0),
            [(-23, 0), (-19, 15 + j * 2), (-15, 14 + j * 2), (5, 6)],
            ["5077d3", "3552a1", "263364"][2 - j],
            32,
            width=0.7,
            pleats=0.16,
        )
        lathe(
            (0, y - 18 * j * 0.59, 0),
            [(-20, 15 + j * 2), (-18, 15 + j * 2)],
            ICE,
            32,
            width=0.7,
            pleats=0.16,
        )
    bead((0, y + 1, 0), (9, 14, 8), "16478b")
    bead((0, y + 9, 0), (15, 5, 11), SNOW)
    bead((0, y + 19, 2), (12, 11, 10), "c0f5ff")
    bead((0, y + 18, 7), (10, 8, 6), INK)
    for s in (-1, 1):
        bead((s * 4.8, y + 18, 12.6), (2.3, 3.8 * m.lid, 1.1), MINT, rz(-s * 0.23))
        stone((s * 10, y + 24, 6), 4, 10, ICE, -s * 0.5)
        for j in range(3):
            hand = (
                s * (20 - j * 4 + 3 * m.wave) - m.swing * 0.43,
                y + 6 - j * 9 + (j - 1) * m.wave * 2 + m.attack * 7,
                16 + j * 1.4,
            )
            cord(
                [(s * 8, y + 4 - j * 4, 1), (s * (17 - j * 2), y - j * 7, 4), hand],
                1.6,
                BLUE,
            )
            bead(hand, 2.5, BONE)
            bead(np.add(hand, (0, 1, 1)), 1.6, SNOW)
        stone((s * (16 + m.wave * 3), y - 37 + 3 * s * m.wave, 5), 2, 5, ICE)
    stone((0, y + 29, 9), 3.7, 8, GOLD)
    stone((0, y + 6, 12), 3.3, 5, "+1c719e")
    ring((-m.swing * 0.4, y - 2, 24), 7 + m.attack * 2, 0.55, ICE, rz(m.phase))
    stone((-m.swing * 0.4, y - 2, 24), 3, 9, MINT, 0.3 * m.wave + m.attack * 1.5)


def scribe(m):
    # A cuttlefish calligrapher wearing a folded inkpot cap.
    y = 47 + m.lift
    for i in range(7):
        a = i * tau / 7
        dx, dz = cos(a), sin(a)
        end = (31 * dx + 3 * sin(m.phase + i), 4 + abs(6 * sin(m.phase + i)), 23 * dz)
        path = [
            (0, y - 6, 0),
            (13 * dx, 22 + m.lift, 11 * dz),
            (18 * dx, 8, 15 * dz),
            (24 * dx, 4, 19 * dz),
            end,
            (end[0], end[1] + 5, end[2] - 3),
        ]
        cord(path, 6.8, "812578", 0.6)
        for j in [1, 2, 3]:
            bead(np.add(path[j], (0, 0, 5 - j)), 2.1, "ff9162")
    lathe(
        (0, y, 0),
        [(-26, 12), (-21, 19), (-14, 17), (5, 11)],
        "28203b",
        32,
        width=0.88,
        pleats=0.07,
    )
    for j in range(4):
        bead((0, y - 4 * j, 14 + j * 0.7), 1.5, GOLD)
    bead((0, y + 11, 0), (19, 17, 15), "9e3679")
    for s in (-1, 1):
        eye = (s * 9, y + 13, 12)
        bead(eye, (7, 7 * m.lid, 5), BONE)
        bead(np.add(eye, (-1, 0, 4)), (4, 4 * m.lid, 1.8), BLACK)
        bead(np.add(eye, (0, 1, 5.6)), (0.9, 0.9 * m.lid, 0.6), SNOW)
        ring(np.add(eye, (0, 0, 4.2)), 6.7, 0.85, BRASS)
        bead((s * 10, y + 20, 15), (8, 1.8, 1.5), INK, rz(0.2 * s))
        cord(
            [
                (s * 2, y + 7, 16),
                (s * 8, y + 3, 18),
                (s * 12, y + 4, 18),
                (s * 13, y + 8, 17),
            ],
            3.3,
            "380f37",
            0.3,
        )
    rod((-3, y + 14, 17), (3, y + 14, 17), 0.7, BRASS)
    rod((0, y + 10, 14), (0, y + 4, 21), 4, BRASS, 0.2)
    lathe(
        (0, y + 24, 0),
        [(-3, 19), (0, 19), (1, 14), (8, 16), (10, 12), (11, 0)],
        INK,
        8,
        rz(0.13),
    )
    rod((-17, y + 26, 6), (17, y + 30, 6), 1.1, BRASS)
    stone((0, y + 27, 15), 3, 4, "+d14d76")
    tip = (-22 - m.swing * 0.58, y - 12 + 5 * m.wave, 15 + m.attack * 12)
    cord([(-9, y, 0), (-20, y - 12, 7), tip], 4.7, "b83e89", 3)
    pen = np.add(tip, (-7 + 13 * m.attack, 39 - 16 * m.attack, 0))
    rod(np.subtract(tip, (-3, 12, 0)), pen, 1.2, GOLD)
    for i in range(9):
        x, h, z = pen
        bead(
            (x + i * 0.48, h - i * 2.7, z),
            (5 - i * 0.36, 6, 0.86),
            SNOW if i < 6 else "dc8553",
            rz(-0.46),
        )
    cord([(11, y, 0), (23, y - 13, 6), (21, y - 6 + m.wave * 2, 16)], 4, "b83e89", 2)
    lathe(
        (21, y - 5 + m.wave * 2, 16),
        [(-7, 4), (-5, 7), (1, 6), (4, 4), (6, 5), (7, 0)],
        "+261743",
    )
    ring((21, y - 1 + m.wave * 2, 16), 5, 1.2, GOLD, rx(pi / 2))
    for i in range(3):
        bead(
            (-23 - m.swing * 0.85 - i * 2, y - 27 - i * 4 + 4 * m.wave, 15),
            2.4 - i * 0.64,
            "+241534",
        )


def bell(m):
    # Bronze bell golem with a furnace, two counterweights and a swinging hammer.
    y = 42 + m.lift
    for s in (-1, 1):
        foot = (s * 13, 6, 3)
        rod(foot, (s * 10, y - 5, -2), 5.5, INK, 7)
        bead(foot, (10, 6, 13), BRONZE)
        lathe((s * 13, 11, 0), [(-4, 9), (-2, 10), (9, 7), (10, 6)], BRASS, 8)
        bead((s * 14, 21, 6), 6, BRONZE)
    lathe(
        (0, y, 0),
        [
            (-16, 0),
            (-16, 24),
            (-13, 26),
            (-10, 22),
            (-4, 19),
            (12, 15),
            (19, 12),
            (20, 0),
        ],
        "+bc672f",
        32,
        width=0.79,
    )
    for h, r in [(-14, 25), (-10, 22), (8, 17), (12, 16)]:
        lathe((0, y + h, 0), [(-1, r), (1, r)], GOLD, 32, width=0.8)
    for i in range(11):
        a = i * pi / 10
        bead((20 * cos(a), y - 5, 16 * sin(a)), 1.7, BRONZE)
    bead((0, y, 14), (8, 10, 3), BLACK)
    ring((0, y, 16), 8, 1.6, GOLD)
    for i in (-1, 0, 1):
        bead((i * 3.8, y, 17), (1.2, 6 - abs(i), 1), EMBER)
    bead((0, y + 21, 0), (12, 12, 11), BLACK)
    for s in (-1, 1):
        bead((s * 4, y + 21, 10), (3, 1.8 * m.lid, 2), EMBER, rz(s * 0.2))
        bead((s * 20, y + 10, 0), (10, 10, 11), BRASS)
        ring((s * 20, y + 10, 9), 5, 1, GOLD)
        hand = (
            s * 29 - m.swing * 0.58,
            y - 10 + 4 * m.wave * s + m.attack * 12,
            12 + m.attack * 10,
        )
        rod((s * 22, y + 10, 0), hand, 6, INK, 5)
        bead(hand, 7.6, BRONZE)
        if s < 0:
            end = np.add(hand, (3 - 19 * m.attack, 26 - 18 * m.attack, 3))
            rod(hand, end, 2.7, WINE)
            rod(end + (-4, 0, -10), end + (4, 0, 10), 7.3, BRASS)
            for k in (-1, 1):
                bead(end + (k * 4, 0, k * 10), (7.5, 7.5, 3), GOLD)
        else:
            for j in range(5):
                ring(
                    np.add(hand, (sin(m.phase) * j, -j * 3, 0)),
                    2,
                    0.65,
                    GOLD,
                    ry(0.9 * (j % 2)),
                )
            bead(np.add(hand, (m.wave * 5, -17, 0)), 4.6, BRASS)
    lathe(
        (0, y + 26, 0),
        [(-2, 17), (1, 17), (2, 13), (10, 11), (14, 7), (15, 0)],
        BRASS,
        28,
    )
    ring((0, y + 43, 0), 5, 2, GOLD)
    for s in (-1, 1):
        cord(
            [(s * 9, y + 30, 0), (s * 18, y + 34, 0), (s * 20, y + 42, 0)], 4, BONE, 0.1
        )
    rod((0, y + 17, 10), (0, y + 9, 13), 4.8, BRASS, 0.7)


def oracle(m):
    # A carnivorous marsh flower, the pupil inside its corolla follows the target.
    sway = 4 * m.wave - m.swing
    h = 55 + m.lift - m.attack * 6
    moss, light, rot = "176255", "84cb58", "+951959"
    for i in range(8):
        x, z = cos(i * pi / 4), sin(i * pi / 4)
        cord(
            [
                (0, 23, 0),
                (x * 11, 12, z * 11),
                (x * 18, 5, z * 17),
                (x * 30, 2, z * 28),
            ],
            6.6,
            moss,
            0.2,
        )
        bead((x * 13, 14, z * 12), (4, 12, 4), light, ry(-i * pi / 4) @ rz(-0.78))
    cord([(0, 10, 0), (8, 25, -5), (sway * 0.5, 36, -4), (sway, h, 0)], 8, moss, 4)
    for s in [-1, 1]:
        cord(
            [
                (1, 23, 0),
                (s * 20, 24, 1),
                (s * 28, 32 + s * m.wave * 4, 4),
                (s * 25, 36 + s * m.wave * 4, 7),
            ],
            3.3,
            light,
            0.8,
        )
        bead((s * 25, 36 + s * m.wave * 4, 7), 3.6, rot)
        for i in range(3):
            bead(
                (s * (9 + i * 3), 16 + i * 3, 5),
                (5, 13, 3),
                "459d61",
                rz(-s * (0.55 + i * 0.29)),
            )
    for i in range(11):
        a = tau * i / 11 + 0.13 * m.wave + 0.54 * m.attack
        for layer in range(2):
            angle = a + layer * 0.26
            n = np.array([-sin(angle), cos(angle), 0])
            center = np.array([sway, h, 0]) + n * (20 - layer * 5)
            rotmat = rz(angle) @ rx(layer * 0.55 - 0.28 + 0.15 * m.wave)
            bead(
                center + (0, 0, layer * 7),
                (6.1, 14 - layer * 4, 3.8),
                "712264" if not layer else "ee6450",
                rotmat,
            )
            bead(center + n * 8 + (0, 0, layer * 6 + 3), (2, 3.8, 1), "ffbd43", rotmat)
    bead((sway, h, 9), (16, 17, 11), "302143")
    ring((sway, h, 16), 13, 1.3, "+b6d944")
    bead((sway, h, 16), (12, 11 * m.lid, 6), "*dcff55")
    bead((sway - 2, h, 22), (3.1, 9 * m.lid, 1), INK, rz(-0.2))
    bead((sway + 1, h + 3, 23), 1.6, SNOW)
    for i in range(6):
        a = i * tau / 6 + m.phase
        bead(
            (sway + cos(a) * 26, h + sin(a) * 24, 14 + 4 * sin(2 * a)),
            1.6 + 0.7 * cos(a),
            "*afff51",
        )
    for s in [-1, 1]:
        cord(
            [
                (sway + s * 6, h - 11, 13),
                (sway + s * 8, h - 17, 15),
                (sway + s * 6, h - 22, 16),
            ],
            1.9,
            "*bafa42",
            0.3,
        )


def diver(m):
    # Deep sea salvage rig, searchlight, piston boots and a glass flask.
    y = 44 + m.lift
    copper, sea, glass = "+d76a36", "125267", "+153758"
    for s in [-1, 1]:
        x = s * 12
        bead((x, 6, 6), (10, 6, 15), BLACK)
        rod((x, 7, 0), (x, y - 9, 0), 7, sea, 8)
        for j in range(3):
            rod((x, 9 + j * 3, 0), (x, 11 + j * 3, 0), 8 - j * 0.2, copper)
        bead((x, 22, 6), (7, 6, 4), BRASS)
        bead((x, 22, 10), 2, STEEL)
        rod((s * 9, y - 14, -15), (s * 9, y + 19, -15), 6.5, "+8cbbc2")
        bead((s * 9, y + 19, -15), 5.5, copper)
    bead((0, y - 4, 0), (19, 19, 15), sea)
    lathe((0, y - 11, 0), [(-4, 19), (3, 19)], "4e2731", 24, width=0.86)
    bead((0, y - 11, 15), (6, 4, 2), GOLD)
    for s in [-1, 1]:
        hand = (
            s * 29 - (m.swing * 0.55 if s < 0 else 0),
            y - 13 + s * m.wave * 4 + m.attack * 15,
            12 + 10 * m.attack,
        )
        arm = (s * 22, y + 1, 0)
        rod(arm, hand, 6.6, sea, 5.4)
        bead(arm, (9, 8, 10), copper)
        bead(hand, 7, "553442")
        if s < 0:
            end = np.add(hand, (-10 - 9 * m.attack, 12 - 12 * m.attack, 6))
            rod(hand, end, 5, BRASS)
            for k in [-1, 1]:
                d = 5 + 3 * m.wave
                cord(
                    [
                        end,
                        end + (-4, k * d, 0),
                        end + (-11, k * d, 0),
                        end + (-14, k * 1.7, 1),
                    ],
                    2.3,
                    copper,
                    0.4,
                )
        else:
            p = np.add(hand, (0, 7, 5))
            bead(p, 6.1, "+e42a54")
            rod(p, p + (0, 10, 0), 2.6, "+9ee4fa")
            rod(p + (0, 9, 0), p + (0, 12, 0), 2.9, BONE)
            bead(p + (-2, 2, 5), 1.6, SNOW)
    center = np.array([0, y + 18, 0])
    bead(center, (21, 20, 20), copper, n=28)
    ring(center + (0, 0, 13), 16, 2.4, GOLD)
    bead(center + (0, 0, 13), (14, 14, 9), glass, n=26)
    for s in [-1, 1]:
        bead(center + (s * 5, 0, 21), (2.2, 5 * m.lid, 1.6), "*56fff8")
        bead(center + (s * 20, 0, 0), (5, 10, 9), BRONZE)
        rod(center + (s * 21, 0, 0), center + (s * 26, 0, 0), 6, BRASS)
        cord(
            [
                center + (s * 24, 0, 1),
                center + (s * 29, 3, -7),
                center + (s * 24, 11, -18),
                center + (s * 10, 3, -18),
            ],
            2.3,
            INK,
        )
    for i in range(10):
        a = tau * i / 10
        bead(center + (16 * cos(a), 16 * sin(a), 15), 1.2, STEEL)
    bulb = center + (-21 + 3 * m.wave, 23 + 3 * m.wave, 16)
    cord(
        [center + (0, 17, 0), center + (-3, 30, 4), center + (-16, 31, 9), bulb],
        1.5,
        BRONZE,
    )
    bead(bulb, 4.3, "*fff277")


def eclipse(m):
    # An owl with a moving brass orrery and a fan of night feathers.
    y = 49 + m.lift
    midnight, violet, star = "251e59", "62429c", "*ffdf88"
    for i in range(3):
        tilt = rz(m.phase * 0.32 + i * 1.1) @ ry(0.15 + i * 0.26)
        ring((-6, y + 11, -24), 36 + i * 3, 0.84, BRASS if i == 1 else GOLD, tilt)
        a = m.phase + i * 2
        bead(
            np.array([-6, y + 11, -24])
            + tilt @ np.array([cos(a) * (36 + i * 3), sin(a) * (36 + i * 3), 0.0]),
            3.2 + i * 0.55,
            ["+f77044", ICE, star][i],
        )
    for s in [-1, 1]:
        for i in range(3):
            rod((s * 8, 9, 0), (s * 9 + 3 * i - 3, 3, 10 + i), 2.8, GOLD, 0.5)
    lathe(
        (0, y, 0),
        [(-43, 0), (-42, 23), (-38, 24), (-17, 15), (1, 19), (8, 13)],
        midnight,
        48,
        width=0.74,
        pleats=0.06,
    )
    for j in range(3):
        ring(
            (0, y - 39 + j * 3, 0),
            23 - j,
            0.65,
            GOLD if j != 1 else violet,
            rx(pi / 2) @ np.diag([1, 0.76, 1]),
        )
    for i in range(9):
        x = (i % 3 - 1) * 6
        bead((x, y - 18 - 6 * (i // 3), 15), 1 if i % 2 else 1.7, star)
    for s in [-1, 1]:
        for i in range(7):
            a = s * (0.11 + i * 0.106 + 0.15 * m.wave + 0.87 * m.attack)
            pin = (
                s * (14 + i * 1.42) + sin(a) * 10,
                y - 12 + i * 2 + 16 * m.attack,
                2 + i * 0.9,
            )
            bead(pin, (5, 22 - i * 0.87, 5), [midnight, violet, BLUE][i % 3], rz(a))
            bead(
                np.add(pin, (sin(a) * 14, -cos(a) * 14, 2)),
                (3.2, 6, 3.1),
                GOLD if i % 3 == 0 else "+626ebc",
                rz(a),
            )
        bead((s * 12, y, 9), (10, 12, 7), violet, rz(s * 0.5))
        bead((s * 12, y + 4, 15), 3, GOLD)
    bead((0, y + 16, 3), (20, 17, 15), midnight)
    for s in [-1, 1]:
        bead((s * 9, y + 15, 14), (10, 11, 6), BONE, rz(-s * 0.5))
        bead((s * 9, y + 16, 17), (8, 8, 5), INK)
        ring((s * 9, y + 16, 21), 6.6, 1, GOLD)
        bead((s * 9, y + 16, 22), (4.5, 5 * m.lid, 2), star)
        bead((s * 9 - 1, y + 16, 24), (2, 4 * m.lid, 1), BLACK)
        bead((s * 12, y + 25, 14), (13, 3, 3), violet, rz(s * 0.55))
        stone((s * 17, y + 27, 8), 5, 12, midnight, -s * 0.55)
    rod((0, y + 14, 21), (0, y + 6, 25), 3.7, BRASS, 0.2)
    stone((0, y + 27, 17), 3.8, 6, ICE)
    orb = (-m.swing * 0.54, y - 5, 25 + m.attack * 14)
    bead(orb, 8.6, "+110e2a")
    ring(orb, 9.3, 0.96, star)
    ring(orb, 12, 0.62, GOLD, rz(m.phase * 0.85) @ ry(1.13))


def rook(m):
    # A mobile keep on four granite legs with a telescoping battering ram.
    y = 40 + m.lift * 0.6
    rock, iron, flag = "7f799d", "+443d62", "c33732"
    for i in [-1, 1]:
        for j in [-1, 1]:
            knee = (i * 22, 17 + 2 * j * m.wave, j * 16)
            rod((i * 11, y - 10, j * 9), knee, 7.4, iron, 5)
            bead(knee, 8, BRASS)
            lathe(
                (i * 23, 0, j * 17),
                [(1, 0), (1, 11), (4, 11), (13, 8), (16, 5)],
                rock,
                7,
            )
            rod((i * 23, 4, j * 17), (i * 23, 6, j * 17), 10.8, iron, 10.8, 7)
    for j in range(5):
        h = y - 14 + j * 8
        r = [25, 24, 21, 21, 26][j]
        lathe(
            (0, h, 0),
            [(-4, r - 2), (-3, r), (3, r), (4, r - 2)],
            rock if j != 0 else iron,
            12,
        )
        for k in range(7):
            a = (k + 0.5 * (j % 2)) * pi / 6
            rod(
                (r * cos(a), h - 3, r * sin(a)),
                (r * cos(a), h + 3, r * sin(a)),
                0.63,
                iron,
            )
    for i in range(8):
        a = i * pi / 4
        lathe(
            (21 * cos(a), y + 23, 21 * sin(a)),
            [(-3, 6), (7, 6), (8, 5), (8, 0)],
            "b5b4cb",
            4,
            ry(-a),
        )
    for j in [-1, 1]:
        bead((j * 8, y + 9, 20), (6, 3.8, 2), INK, rz(j * 0.22))
        bead((j * 8, y + 9, 22), (4, 1.3 * m.lid, 1), EMBER, rz(j * 0.22))
    rod((0, y + 19, 0), (0, y + 50, 0), 1.2, BRONZE)
    bead((0, y + 50, 0), 2, GOLD)
    for i in range(12):
        h = y + 42 + sin(i * 0.46 - m.phase) * 1.6
        rod((i * 2, h + 6, 1), (i * 2, h - 6 + 0.55 * i, 1), 1.25, flag, 1.4)
    end = (-6 - m.swing * 0.58, y - 4, 32 + m.attack * 20)
    rod((0, y - 4, 10), end, 8, iron, 8, 10)
    ring((0, y - 4, 21), 10, 2, GOLD)
    rod(end, np.add(end, (-2, 0, 6)), 9, BRASS, 10, 8)
    for i in range(6):
        a = i * tau / 6
        bead(np.add(end, (-2 + 6 * cos(a), 6 * sin(a), 6)), 1.3, GOLD)


def bishop(m):
    # A floating ivory jackal with a split mitre, a crescent crook and a star map.
    y = 42 + 1.6 * m.lift
    cloth, trim, ivory = "106c78", "35c9ba", "fff5cf"
    for j in range(2):
        lathe(
            (0, y, 0),
            [(-36 + j * 10, 0), (-34 + j * 10, 16 + j * 4), (-16, 14), (7, 9)],
            BLUE if not j else cloth,
            48,
            width=0.72,
            pleats=0.1,
        )
    for i in range(5):
        a = i * tau / 5 + m.phase
        stone((19 * cos(a), y - 35 + 2 * sin(a), 16 * sin(a)), 1.6, 4, MINT, 0.2)
    for s in [-1, 1]:
        cord([(0, y, 10), (s * 5, y - 10, 13), (s * 9, y - 21, 15)], 1.2, GOLD)
        bead((s * 9, y, 0), (8, 10, 10), trim)
        wrist = (s * 24 - m.swing * 0.56, y - 7 + 7 * m.attack + s * 2 * m.wave, 13)
        rod((s * 9, y, 1), wrist, 5.6, cloth, 8)
        bead(wrist, 5, ivory)
        if s < 0:
            end = np.add(wrist, (-5 - 11 * m.attack, 30 - m.attack * 12, 0))
            rod(np.add(wrist, (4, -25, 0)), end, 1.7, GOLD)
            ring(end + (0, 7, 0), 8, 1.7, GOLD, rz(1.69), 1.72 * pi)
            stone(end + (0, 7, 1), 3, 5, MINT, m.wave * 0.4)
        else:
            bead(np.add(wrist, (0, 9, 0)), 5.5, "+5a39a4")
            ring(np.add(wrist, (0, 9, 0)), 8, 0.8, MINT, rz(0.48) @ rx(1.3))
    bead((0, y + 7, 2), (15, 5, 11), GOLD)
    bead((0, y + 16, 3), (12, 11, 11), "302342")
    for s in [-1, 1]:
        stone((s * 12, y + 27, 2), 5.2, 13, INK, -s * 0.2)
        stone((s * 12, y + 27, 5), 2.6, 9, trim, -s * 0.2)
        bead((s * 6, y + 16, 12), (3.4, 1.7 * m.lid, 1.7), MINT, rz(0.25 * s))
        ring((s * 12, y + 11, 7), 3, 0.7, GOLD)
    rod((0, y + 13, 8), (0, y + 11, 22), 6, INK, 2.7)
    bead((0, y + 11, 22), 2.7, BLACK)
    lathe((0, y + 24, 0), [(-2, 12), (0, 14), (2, 13), (14, 10), (24, 1)], ivory, 16)
    rod((-6, y + 26, 12), (4, y + 41, 7), 1.4, cloth)
    lathe((0, y + 24, 0), [(-2, 13), (1, 14)], GOLD)
    stone((0, y + 24, 15), 3, 6, "+5cedf1")


def queen(m):
    # Red dragon sovereign. Layered garnet scales and a gilded crown of blades.
    y = 49 + m.lift
    ruby, scarlet, velvet = "+bd1642", "fa4536", "550f38"
    cord(
        [
            (0, y - 20, -4),
            (18, 15, -9),
            (30, 12, -7),
            (38, 19 + m.wave * 4, -5),
            (37, 31 + m.wave * 6, 0),
        ],
        7,
        velvet,
        0.85,
    )
    stone((37, 33 + m.wave * 6, 0), 4, 7, scarlet)
    lathe(
        (0, y, 0),
        [(-46, 0), (-45, 24), (-42, 25), (-27, 18), (-10, 10), (2, 14)],
        velvet,
        48,
        width=0.76,
        pleats=0.09,
    )
    for i in range(9):
        a = i * pi / 8
        pos = np.array([17 * cos(a), y - 29, 14 * sin(a)])
        stone(pos, 6, 17, ruby if i % 2 else WINE, cos(a) * 0.32)
        stone(pos + (0, -8, 4), 2.3, 5, GOLD)
    bead((0, y - 4, 0), (12, 14, 9), ruby)
    for j in range(3):
        bead((0, y - 6 - j * 4, 7), (11 - j, 2.5, 4), BRASS)
    for s in [-1, 1]:
        wing = (s * (26 + 8 * m.attack), y + 26 + m.wave * 3, -8)
        for j in range(9):
            end = (wing[0] + s * (6 - j * 1.1), wing[1] - j * 4, -10)
            rod((s * 6, y - 8, -10), end, 2.6, WINE, 2, 6)
        cord(
            [(s * 5, y + 2, -9), wing, np.add(wing, (s * 11, 8, -2))], 3.2, velvet, 0.1
        )
        for j in range(3):
            stone(
                (s * (13 + 2 * j), y + 4 + j * 2, 3),
                5,
                8,
                scarlet if j == 2 else ruby,
                -s * 0.78,
            )
        hand = (s * 24 - m.swing * 0.45, y - 12 + 19 * m.attack + 2 * m.wave * s, 14)
        rod((s * 13, y + 1, 0), hand, 4.2, velvet, 3.1)
        bead(hand, 4.4, GOLD)
        for j in [-1, 0, 1]:
            rod(
                np.add(hand, (j * 2, 1, 1)), np.add(hand, (j * 3, 7, 3)), 1.5, BONE, 0.1
            )
        stone(
            np.add(hand, (0, 13 + 2 * m.wave, 3)),
            4.6,
            8,
            "*ff434f" if s < 0 else "*ffbd43",
            s * m.wave * 0.42,
        )
    bead((0, y + 16, 3), (14, 13, 12), scarlet)
    for s in [-1, 1]:
        cord(
            [(s * 10, y + 19, 0), (s * 18, y + 28, -5), (s * 18, y + 36, -8)],
            4.6,
            GOLD,
            0,
        )
        bead((s * 7, y + 16, 13), (5, 3.7, 2.6), INK, rz(0.26 * s))
        bead((s * 7, y + 16, 15), (3.7, 1.9 * m.lid, 1.6), "*ffe363", rz(0.26 * s))
        bead((s * 7, y + 16, 16.3), (0.8, 2 * m.lid, 0.7), BLACK)
        bead((s * 9, y + 20, 12), (8, 2, 3), ruby, rz(s * 0.42))
    bead((0, y + 10, 17), (8, 5, 7), ruby)
    for s in [-1, 1]:
        bead((s * 3, y + 12, 23), (1, 1.35, 0.8), INK)
        rod((s * 5, y + 9, 19), (s * 5, y + 3, 19), 1.6, BONE, 0)
    lathe((0, y + 26, 2), [(-2, 11), (1, 13), (3, 13)], GOLD, 12)
    for i in range(5):
        a = pi * i / 4
        stone(
            (11 * cos(a), y + 32, 2 + 11 * sin(a)),
            3.3,
            8 + (i % 2) * 2,
            GOLD,
            -cos(a) * 0.4,
        )
    stone((0, y + 29, 15), 3.7, 6, "+e42550")


def render(name, number, action, frame):
    global zbuffer, canvas, camera, origin
    size = 1200
    zbuffer = np.full((size, size), -10000.0, dtype=np.float32)
    canvas = np.zeros((size, size, 4), dtype=np.uint8)
    m = Pose(number, action, frame)
    turn = -0.61 + 0.06 * m.wave - 0.16 * m.attack + 0.15 * m.prep
    lean = -0.14 * m.hit + 0.1 * m.attack - (1.46 + 0.03 * (number % 3)) * m.fall
    camera = np.diag([6.7, -6.7, 6.7]) @ rx(0.114) @ rz(lean) @ ry(turn)
    origin = np.array([680 - 410 * sin(m.fall * pi / 2), 902 - 130 * m.fall, 0])
    globals()[name](m)
    shade(zbuffer, canvas)
    result = Image.fromarray(canvas)
    if m.fall:
        dy = round((904 - result.getbbox()[3]) * min(1, m.fall * 3))
        ground = Image.new("RGBA", result.size)
        ground.paste(result, (0, dy))
        result = ground
    bounds = result.getbbox()
    if min(bounds[0], bounds[1], size - bounds[2], size - bounds[3]) < 10:
        print("EDGE", name, action, frame, bounds, flush=True)
    return result


def sigil(name):
    """Render a distinct spell indicator at a scale legible inside the initiative dial."""
    global zbuffer, canvas, camera, origin
    zbuffer = np.full((512, 512), -10000.0, dtype=np.float32)
    canvas = np.zeros((512, 512, 4), dtype=np.uint8)
    camera = np.diag([10.0, -10.0, 10.0])
    origin = np.array([256.0, 256.0, 0])
    if name == "weaver":
        for i in range(6):
            a = i * pi / 3
            stone((-11 * sin(a), 11 * cos(a), 0), 3.7, 11, ICE, a)
        bead((0, 0, 2), 6, SNOW)
    elif name == "scribe":
        bead((0, -7, 0), 12, "+ea6bda")
        rod((0, -6, 0), (0, 21, 0), 12, "+ea6bda", 0)
        bead((-5, -6, 10), 3, SNOW)
    elif name == "bell":
        ring((0, 15, 0), 5, 2, GOLD)
        lathe(
            (0, 0, 0),
            [(-13, 18), (-10, 18), (-5, 12), (9, 10), (13, 5), (13, 0)],
            BRASS,
        )
        bead((0, -14, 0), 6, GOLD)
    elif name == "oracle":
        bead((0, 0, 0), (21, 15, 9), "*ceff43")
        stone((0, 0, 10), 6, 14, INK)
    elif name == "diver":
        bead((0, -6, 0), 14, "+ff255a")
        rod((0, 4, 0), (0, 17, 0), 6, ICE)
        rod((0, 13, 0), (0, 19, 0), 9, GOLD)
    elif name == "eclipse":
        bead((0, 0, 0), 16, INK)
        ring((0, 0, 2), 17, 3, GOLD)
        ring((0, 0, 3), 23, 2, ICE, rz(0.51) @ rx(1.23))
    elif name == "rook":
        lathe(
            (0, 0, 0),
            [(-19, 16), (-13, 16), (-9, 11), (8, 11), (8, 17), (14, 17)],
            STEEL,
        )
        for i in [-1, 0, 1]:
            rod((11 * i, 10, 0), (11 * i, 20, 0), 4, BONE)
    elif name == "bishop":
        ring((0, 1, 0), 17, 3, MINT, rz(1.8), pi * 1.63)
        stone((0, 0, 0), 7, 13, ICE)
    else:
        for i in [-1, 0, 1]:
            rod((10 * i, -13, 0), (18 * i, 18 - 5 * abs(i), 0), 8, "+ff3636", 1)
        rod((-15, -12, 4), (15, -12, 4), 4, GOLD)
        stone((0, 0, 5), 4, 7, GOLD)
    shade(zbuffer, canvas)
    image = Image.fromarray(canvas)
    target = OUT / "sigils"
    target.mkdir(exist_ok=True, parents=True)
    image.save(target / f"{name}.png")
    image.resize((96, 96), Image.Resampling.LANCZOS).save(
        f"assets/ui/intencion_{name}.png"
    )


def build(name):
    number = NAMES.index(name)
    if "--render" not in sys.argv:
        for action, i in [("reposo", 0), ("ataque", 9), ("muerte", 13)]:
            render(name, number, action, i).save(PREVIEW / f"{name}-{action}.png")
        return
    frames = []
    for action, count in ANIMS.items():
        path = OUT / name / action
        path.mkdir(exist_ok=True, parents=True)
        for i in range(count):
            im = render(name, number, action, i)
            im.save(path / f"{i + 1:02}.png", compress_level=2)
            frames.append((im, action, i + 1, im.getbbox()))
    left, top, right, bottom = zip(*(f[3] for f in frames))
    box = (
        max(0, min(left) - 50),
        max(0, min(top) - 50),
        min(1200, max(right) + 50),
        min(1200, max(bottom) + 50),
    )
    target = Path("assets/personajes") / name
    for im, action, i, _ in frames:
        (target / action).mkdir(parents=True, exist_ok=True)
        image = im.crop(box)
        image.thumbnail((480, 480), Image.Resampling.LANCZOS)
        image.save(target / action / f"{i:02}.png")
    print(name, box, flush=True)


NAMES = [
    "weaver",
    "scribe",
    "bell",
    "oracle",
    "diver",
    "eclipse",
    "rook",
    "bishop",
    "queen",
]
if __name__ == "__main__":
    PREVIEW.mkdir(exist_ok=True, parents=True)
    for name in [n for n in sys.argv if n in NAMES] or NAMES:
        sigil(name) if "--sigils" in sys.argv else build(name)
