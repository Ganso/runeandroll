#!/usr/bin/env python3
"""Generates 10 dry combat voice/shout/taunt/grunt SFX via Stable Audio Open 1.0 (ROCm Docker)."""
import os
import subprocess
import sys

VOICES = [
    ("voz_heroe_ataque_1", "Short energetic warrior battle shout, sharp martial effort yell Hah, heroic fantasy voice, completely dry studio close-mic, no music, no reverb", 2.0, 501),
    ("voz_heroe_ataque_2", "Short fierce fantasy fighter grunt and battle cry Hyah, energetic effort vocal, completely dry studio close-mic, no music, no reverb", 2.0, 502),
    ("voz_heroe_critico", "Triumphant heroic fantasy battle war cry For glory shout, bold energetic voice, completely dry studio close-mic, no music, no reverb", 2.4, 503),
    ("voz_heroe_golpe", "Short sharp pain grunt Ugh from taking a hit in combat, male warrior voice, completely dry studio close-mic, no music, no reverb", 1.6, 504),
    ("voz_heroe_victoria", "Cheerful triumphant heroic laugh and victory cheer Haha Yes, fantasy adventurer voice, completely dry studio close-mic, no music, no reverb", 2.4, 505),
    ("voz_goblin_burla_1", "Mischievous high-pitched raspy goblin cackle and mocking taunt laugh Hehehehe, comic fantasy monster voice, completely dry studio close-mic, no music, no reverb", 2.2, 506),
    ("voz_goblin_burla_2", "Nasty giggling goblin snicker and silly taunt Kikiki, comic fantasy creature voice, completely dry studio close-mic, no music, no reverb", 2.0, 507),
    ("voz_goblin_ataque", "High-pitched sneaky goblin attack shriek and battle yelp Yaaah, comic monster voice, completely dry studio close-mic, no music, no reverb", 1.8, 508),
    ("voz_goblin_muerte", "Comical high-pitched goblin defeat groan and squeal Aaaargh, funny monster knockout sound, completely dry studio close-mic, no music, no reverb", 2.2, 509),
    ("voz_kobold_burla", "Raspy reptilian lizard kobold hiss and maniacal little cackle Hssss-hehe, comic fantasy creature voice, completely dry studio close-mic, no music, no reverb", 2.2, 510),
]

NEG = "music, melody, instruments, drums, reverb, echo, background noise, hiss, crowd, low quality, distortion"


def run_inner():
    sys.path.insert(0, "/venv/lib/python3.12/site-packages")
    import torch
    import soundfile as sf
    from diffusers import StableAudioPipeline

    os.makedirs("/out", exist_ok=True)
    pipe = StableAudioPipeline.from_pretrained("cudabenchmarktest/stable-audio-open-1.0", torch_dtype=torch.float32)
    pipe = pipe.to("cuda")
    pipe.vae = pipe.vae.to("cpu")

    for name, prompt, secs, seed in VOICES:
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
        "-e", "PYTHONPATH=/venv/lib/python3.12/site-packages:/opt/venv/lib/python3.12/site-packages",
        "-v", "/home/ganso/docker/StableAudio/venv:/venv",
        "-v", "/home/ganso/docker/StableAudio/data:/root/.cache/huggingface",
        "-v", f"{raw_dir}:/out",
        "-v", f"{os.path.abspath(__file__)}:/app/generar_voces.py",
        "--entrypoint", "/opt/venv/bin/python3",
        "ghcr.io/debpalash/omnivoice-studio:rocm",
        "/app/generar_voces.py", "--inner",
    ]
    subprocess.run(cmd, check=True)

    trimmed_files = []
    for name, _, _, _ in VOICES:
        src = os.path.join(raw_dir, f"{name}.wav")
        dst = os.path.join(dst_dir, f"{name}.wav")
        subprocess.run([
            "carga_segura", "ffmpeg", "-y", "-i", src,
            "-af", "silenceremove=start_periods=1:start_threshold=-40dB:stop_periods=-1:stop_duration=0.18:stop_threshold=-40dB,loudnorm=I=-16:TP=-1.5",
            "-ac", "1", "-ar", "22050", "-c:a", "pcm_s16le", dst,
        ], check=True)
        trimmed_files.append(dst)

    # Concatenate with 0.35s silence gaps for a quick Telegram preview
    inputs = []
    filter_parts = []
    for i, f in enumerate(trimmed_files):
        inputs.extend(["-i", f])
        filter_parts.append(f"[{i}:a]apad=pad_dur=0.35[a{i}]")
    concat_in = "".join(f"[a{i}]" for i in range(len(trimmed_files)))
    fc = ";".join(filter_parts) + f";{concat_in}concat=n={len(trimmed_files)}:v=0:a=1[out]"
    preview = os.path.join(raw_dir, "muestra_voces.mp3")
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
        "-F", "title=Voces, gritos y burlas (10 muestras)",
        "-F", "performer=Rune & Roll (Stable Audio Open)",
        "-F", "caption=Muestra concatenada de las 10 voces de combate (ataques, crítico, daño, victoria, burlas goblin y kobold)."
    ], check=False)
    print("ALL 10 VOICES READY IN assets/audio/voces/")


if __name__ == "__main__":
    if "--inner" in sys.argv:
        run_inner()
    else:
        run_host()
