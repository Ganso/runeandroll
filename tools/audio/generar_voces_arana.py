#!/usr/bin/env python3
"""Generates 3 dry giant spider SFX (taunt, attack, death) via Stable Audio Open 1.0 (ROCm Docker)."""
import os
import subprocess
import sys

SPIDER_SFX = [
    ("voz_arana_ataque", "Giant monster spider fierce hissing shriek and sharp clicking fang bite snap, fantasy creature sound effect, completely dry studio close-mic, no music, no reverb", 1.8, 601),
    ("voz_arana_burla", "Creepy giant spider chittering mandibles and wet silk web-spray hiss, fantasy arachnid sound effect, completely dry studio close-mic, no music, no reverb", 2.0, 602),
    ("voz_arana_muerte", "Shrill giant monster spider defeat screech and collapsing chittering groan, fantasy arachnid knockout sound, completely dry studio close-mic, no music, no reverb", 2.2, 603),
]

NEG = "music, melody, instruments, drums, reverb, echo, background noise, crowd, human voice, talking, low quality, distortion"


def run_inner():
    sys.path.insert(0, "/venv/lib/python3.12/site-packages")
    import torch
    import soundfile as sf
    from diffusers import StableAudioPipeline

    os.makedirs("/out", exist_ok=True)
    pipe = StableAudioPipeline.from_pretrained(
        "cudabenchmarktest/stable-audio-open-1.0",
        torch_dtype=torch.float32,
        local_files_only=True,
    )
    pipe = pipe.to("cuda")
    pipe.vae = pipe.vae.to("cpu")

    for name, prompt, secs, seed in SPIDER_SFX:
        gen = torch.Generator("cuda").manual_seed(seed)
        audio = pipe(
            prompt,
            negative_prompt=NEG,
            num_inference_steps=50,
            audio_end_in_s=secs,
            num_waveforms_per_prompt=1,
            generator=gen,
        ).audios[0]
        wav_path = f"/out/{name}.wav"
        sf.write(wav_path, audio.T.float().cpu().numpy(), pipe.vae.sampling_rate)
        print("GENERATED", wav_path, flush=True)


def run_host():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    raw_dir = os.path.join(root, "tools", "arte", "generado", "voces")
    dst_dir = os.path.join(root, "assets", "audio", "voces")
    os.makedirs(raw_dir, exist_ok=True)
    os.makedirs(dst_dir, exist_ok=True)

    cmd = [
        "docker", "run", "--rm",
        "--device=/dev/kfd",
        "--device=/dev/dri",
        "--group-add", "44",
        "--group-add", "992",
        "--ipc=host",
        "-e", "HSA_OVERRIDE_GFX_VERSION=10.3.0",
        "-e", "HIP_VISIBLE_DEVICES=0",
        "-e", "HF_HUB_OFFLINE=1",
        "-e", "HF_HOME=/root/.cache/huggingface",
        "-e", "PYTHONPATH=/venv/lib/python3.12/site-packages:/opt/venv/lib/python3.12/site-packages",
        "-v", "/home/ganso/docker/StableAudio/venv:/venv",
        "-v", "/home/ganso/docker/StableAudio/data:/root/.cache/huggingface",
        "-v", f"{raw_dir}:/out",
        "-v", f"{os.path.abspath(__file__)}:/app/generar_voces_arana.py",
        "--entrypoint", "/opt/venv/bin/python3",
        "ghcr.io/debpalash/omnivoice-studio:rocm",
        "/app/generar_voces_arana.py", "--inner",
    ]
    subprocess.run(cmd, check=True)

    trimmed_files = []
    for name, _, _, _ in SPIDER_SFX:
        src = os.path.join(raw_dir, f"{name}.wav")
        dst = os.path.join(dst_dir, f"{name}.wav")
        subprocess.run([
            "carga_segura", "ffmpeg", "-y", "-i", src,
            "-af", "silenceremove=start_periods=1:start_threshold=-40dB:stop_periods=-1:stop_duration=0.18:stop_threshold=-40dB,loudnorm=I=-16:TP=-1.5",
            "-ac", "1", "-ar", "22050", "-c:a", "pcm_s16le", dst,
        ], check=True)
        trimmed_files.append(dst)

    inputs = []
    filter_parts = []
    for i, f in enumerate(trimmed_files):
        inputs.extend(["-i", f])
        filter_parts.append(f"[{i}:a]apad=pad_dur=0.35[a{i}]")
    concat_in = "".join(f"[a{i}]" for i in range(len(trimmed_files)))
    fc = ";".join(filter_parts) + f";{concat_in}concat=n={len(trimmed_files)}:v=0:a=1[out]"
    preview = os.path.join(raw_dir, "muestra_arana.mp3")
    subprocess.run(["carga_segura", "ffmpeg", "-y", *inputs, "-filter_complex", fc, "-map", "[out]", "-c:a", "libmp3lame", "-b:a", "160k", preview], check=True)

    secrets = {}
    for line in open(os.path.expanduser("~/.config/telegram_secrets.env")):
        if "=" in line:
            k, v = line.strip().split("=", 1)
            secrets[k] = v.strip("'\"")
    subprocess.run([
        "curl", "-s", "-4", "-X", "POST", f"https://api.telegram.org/bot{secrets['TELEGRAM_TOKEN']}/sendAudio",
        "-F", f"chat_id={secrets['TELEGRAM_CHAT_ID']}",
        "-F", f"audio=@{preview}",
        "-F", "title=Araña gigante (ataque, burla/telaraña, muerte)",
        "-F", "performer=Rune & Roll (Stable Audio Open)",
        "-F", "caption=Muestra de los 3 efectos de sonido propios de la araña gigante."
    ], check=False)
    print("ALL 3 SPIDER SFX READY IN assets/audio/voces/")


if __name__ == "__main__":
    if "--inner" in sys.argv:
        run_inner()
    else:
        run_host()
