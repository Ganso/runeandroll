#!/usr/bin/env python3
"""Rune & Roll's art jobs on the local ComfyUI (docs/GDD.md §9.2).

    python3 tools/arte/comfy.py <encargo.json> [--solo nombre] [--desde nombre]

Two kinds of job, by the field `tipo`:
- "klein" (default): FLUX.2 klein 4B, text to image or edit by instruction with one or two reference
  pictures (`refs`, paths from the project root, "image 1" and "image 2" in the prompt). Fields: name,
  prompt, refs, seed, steps (4), w, h, n.
- "hy3d": Hunyuan3D 2.1, one picture (`imagen`, ideally the character alone on white, front view) to
  a mesh in .glb. Fields: name, imagen, seed, steps (30), cfg (5), octree (256).
Results land in tools/arte/generado/<name>.png or .glb. ComfyUI must be running
(~/docker/ComfyUI/start.sh). The originals go to the NAS after every batch (respaldar.sh).
"""
import io
import json
import os
import subprocess
import sys
import time
import urllib.parse
import urllib.request
import uuid

from PIL import Image

URL = "http://localhost:8188"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "tools", "arte", "generado")
MP = 1024 * 1024


def post(path, data):
    req = urllib.request.Request(URL + path, data=json.dumps(data).encode(), headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())


def get(path):
    return json.loads(urllib.request.urlopen(URL + path).read())


def fit(w, h):
    """About one megapixel with the same shape, in multiples of 16 (what klein was trained on)."""
    if w % 16 == 0 and h % 16 == 0 and 0.8 * MP <= w * h <= 1.2 * MP:
        return w, h
    k = (MP / float(w * h)) ** 0.5
    return max(16, int(round(w * k / 16.0)) * 16), max(16, int(round(h * k / 16.0)) * 16)


def upload(path, name, resize=True):
    im = Image.open(path)
    im = im.convert("RGBA" if im.mode in ("RGBA", "LA") else "RGB")
    if resize:
        im = im.resize(fit(*im.size), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "PNG")
    boundary = uuid.uuid4().hex
    body = (("--%s\r\nContent-Disposition: form-data; name=\"image\"; filename=\"%s\"\r\n"
             "Content-Type: image/png\r\n\r\n" % (boundary, name)).encode() + buf.getvalue()
            + ("\r\n--%s\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--%s--\r\n"
               % (boundary, boundary)).encode())
    req = urllib.request.Request(URL + "/upload/image", data=body,
                                 headers={"Content-Type": "multipart/form-data; boundary=" + boundary})
    return json.loads(urllib.request.urlopen(req).read())["name"], im.size


def klein(job, refs, size):
    w, h = size
    wf = {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux-2-klein-4b-fp8.safetensors", "weight_dtype": "default"}},
        # The text encoder on the CPU: next to the model on the GPU it does not fit with the desktop open.
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b.safetensors", "type": "flux2", "device": "cpu"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"text": job["prompt"], "clip": ["2", 0]}},
        "5": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["4", 0]}},
        "10": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": w, "height": h, "batch_size": job.get("n", 1)}},
        "11": {"class_type": "Flux2Scheduler", "inputs": {"steps": job.get("steps", 4), "width": w, "height": h}},
        "12": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "13": {"class_type": "RandomNoise", "inputs": {"noise_seed": job.get("seed", 1)}},
    }
    pos, neg = ["4", 0], ["5", 0]
    for i, ref in enumerate(refs):
        b = 20 + i * 10
        wf[str(b)] = {"class_type": "LoadImage", "inputs": {"image": ref}}
        wf[str(b + 1)] = {"class_type": "VAEEncode", "inputs": {"pixels": [str(b), 0], "vae": ["3", 0]}}
        wf[str(b + 2)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": pos, "latent": [str(b + 1), 0]}}
        wf[str(b + 3)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": neg, "latent": [str(b + 1), 0]}}
        pos, neg = [str(b + 2), 0], [str(b + 3), 0]
    wf["14"] = {"class_type": "CFGGuider", "inputs": {"model": ["1", 0], "positive": pos, "negative": neg, "cfg": 1.0}}
    wf["15"] = {"class_type": "SamplerCustomAdvanced", "inputs": {
        "noise": ["13", 0], "guider": ["14", 0], "sampler": ["12", 0], "sigmas": ["11", 0], "latent_image": ["10", 0]}}
    # Tiled decode: the whole-picture decode of a tall 1 MP image crashed ROCm («Memory access fault»,
    # 02-12-2026) with the desktop holding 2 GB of the card.
    wf["16"] = {"class_type": "VAEDecodeTiled", "inputs": {"samples": ["15", 0], "vae": ["3", 0], "tile_size": 512,
                                                           "overlap": 64, "temporal_size": 64, "temporal_overlap": 8}}
    wf["9"] = {"class_type": "SaveImage", "inputs": {"filename_prefix": "runeandroll/" + job["name"], "images": ["16", 0]}}
    return wf


def square_on_white(path, name, side=1024, border=0.08):
    """The subject cut out (rembg), centred on a white square with a margin. Hunyuan's image encoder
    crops the centre square: a tall picture lost the head and the feet (02-12-2026)."""
    from rembg import remove
    im = remove(Image.open(path).convert("RGB"))
    box = im.getchannel("A").point(lambda a: 255 if a > 16 else 0).getbbox()
    im = im.crop(box)
    k = side * (1 - 2 * border) / max(im.size)
    im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (side, side), (255, 255, 255, 255))
    out.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
    dest = os.path.join(OUT, name + "_entrada.png")
    out.convert("RGB").save(dest)
    return dest


def hy3d(job, image):
    return {
        "1": {"class_type": "ImageOnlyCheckpointLoader", "inputs": {"ckpt_name": "hunyuan_3d_v2.1.safetensors"}},
        "2": {"class_type": "LoadImage", "inputs": {"image": image}},
        "3": {"class_type": "CLIPVisionEncode", "inputs": {"clip_vision": ["1", 1], "image": ["2", 0], "crop": "center"}},
        "4": {"class_type": "Hunyuan3Dv2Conditioning", "inputs": {"clip_vision_output": ["3", 0]}},
        "5": {"class_type": "EmptyLatentHunyuan3Dv2", "inputs": {"resolution": 4096, "batch_size": 1}},
        "6": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["1", 0], "shift": 1.0}},
        "7": {"class_type": "KSampler", "inputs": {
            "model": ["6", 0], "seed": job.get("seed", 1), "steps": job.get("steps", 30), "cfg": job.get("cfg", 5.0),
            "sampler_name": "euler", "scheduler": "normal", "positive": ["4", 0], "negative": ["4", 1],
            "latent_image": ["5", 0], "denoise": 1.0}},
        "8": {"class_type": "VAEDecodeHunyuan3D", "inputs": {
            "samples": ["7", 0], "vae": ["1", 2], "num_chunks": 8000, "octree_resolution": job.get("octree", 256)}},
        "9": {"class_type": "VoxelToMesh", "inputs": {"voxel": ["8", 0], "algorithm": "surface net", "threshold": 0.6}},
        "10": {"class_type": "SaveGLB", "inputs": {"mesh": ["9", 0], "filename_prefix": "runeandroll/" + job["name"]}},
    }


def wait(pid, name, limit=2400):
    t0 = time.time()
    while True:
        h = get("/history/" + pid)
        if pid in h and (h[pid].get("outputs") or h[pid].get("status", {}).get("completed")
                         or h[pid].get("status", {}).get("status_str") == "error"):
            break
        if time.time() - t0 > limit:
            raise RuntimeError("ComfyUI no ha terminado a tiempo: " + name)
        time.sleep(1.0)
    if h[pid].get("status", {}).get("status_str") == "error":
        raise RuntimeError("ComfyUI ha fallado en %s: %s" % (name, json.dumps(h[pid]["status"])[:900]))
    return h[pid], time.time() - t0


def fetch(item, dest):
    q = "/view?" + urllib.parse.urlencode({"filename": item["filename"], "subfolder": item.get("subfolder", ""),
                                           "type": item.get("type", "output")})
    with open(dest, "wb") as fh:
        fh.write(urllib.request.urlopen(URL + q).read())


def run(job):
    kind = job.get("tipo", "klein")
    if kind == "hy3d":
        square = square_on_white(os.path.join(ROOT, job["imagen"]), job["name"])
        image, _ = upload(square, "rr_hy3d_%s.png" % job["name"], resize=False)
        pid = post("/prompt", {"prompt": hy3d(job, image)})["prompt_id"]
        h, secs = wait(pid, job["name"])
        files = []
        for node in h["outputs"].values():
            for key in ("3d", "meshes", "result", "glb"):
                for item in node.get(key, []) if isinstance(node.get(key), list) else []:
                    if isinstance(item, dict) and item.get("filename", "").endswith(".glb"):
                        dest = os.path.join(OUT, job["name"] + ".glb")
                        fetch(item, dest)
                        files.append(dest)
        if not files:
            raise RuntimeError("Sin .glb en la salida de %s: %s" % (job["name"], json.dumps(h["outputs"])[:600]))
        print(f"  {job['name']}: malla en {secs:.1f} s")
        return files
    refs, size = [], None
    for i, path in enumerate(job.get("refs", [])):
        name, sz = upload(os.path.join(ROOT, path), "rr_ref_%s_%d.png" % (job["name"], i + 1))
        refs.append(name)
        size = size or sz
    if "w" in job and "h" in job:
        size = (job["w"], job["h"])
    pid = post("/prompt", {"prompt": klein(job, refs, size or (1024, 1024))})["prompt_id"]
    h, secs = wait(pid, job["name"])
    files = []
    for node in h["outputs"].values():
        for i, im in enumerate(node.get("images", [])):
            suffix = "" if job.get("n", 1) == 1 else "_%d" % (i + 1)
            dest = os.path.join(OUT, job["name"] + suffix + ".png")
            fetch(im, dest)
            files.append(dest)
    print(f"  {job['name']}: {len(files)} imagen(es) en {secs:.1f} s")
    return files


def backup():
    subprocess.run(["bash", os.path.join(ROOT, "tools", "arte", "respaldar.sh")], check=False)


def main():
    os.makedirs(OUT, exist_ok=True)
    jobs = json.load(open(sys.argv[1], encoding="utf-8"))
    only = sys.argv[sys.argv.index("--solo") + 1] if "--solo" in sys.argv else None
    since = sys.argv[sys.argv.index("--desde") + 1] if "--desde" in sys.argv else None
    started = since is None
    for job in jobs:
        started = started or job["name"] == since
        if (only and job["name"] != only.split(",")[0] and job["name"] not in only.split(",")) or not started:
            continue
        run(job)


if __name__ == "__main__":
    main()
    backup()
