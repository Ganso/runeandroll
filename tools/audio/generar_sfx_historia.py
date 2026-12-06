#!/usr/bin/env python3
"""Generates 6 dry Chapter 1 / Story SFX via Stable Audio Open 1.0 (ROCm Docker)."""
import os
import subprocess
import sys

STORY_SFX = [
    ("cosme_laud", "Warm cheerful medieval wooden lute short chord strum, clean studio acoustic pluck, no singing, no drums, no reverb", 1.6, 701),
    ("mapa_paso", "Crisp wooden tabletop pawn tap on thick parchment map with subtle paper rustle, dry studio close-mic sound effect, no music", 0.9, 702),
    ("hoguera_descanso", "Cozy crackling woodland campfire flames with gentle warm wood pops, dry close-mic sound effect, no music, no voices", 2.2, 703),
    ("monedas_bolsa", "Crisp gold coins clinking and jingling into a leather pouch, dry close-mic fantasy merchant sound effect, no music", 1.3, 704),
    ("suceso_exito", "Short bright medieval harp and chime success flourish, warm fantasy adventure reward stinger, clean studio sound, no drums", 1.6, 705),
    ("esqueleto_huesos", "Dry rattling skeleton bones clacking and reassembling sharply, fantasy creature sound effect, completely dry close-mic, no music", 1.6, 706),
]

NEG = "music track, singing, vocals, drums, heavy reverb, echo, crowd, background noise, distortion, low quality"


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

    for name, prompt, secs, seed in STORY_SFX:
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
    raw_dir = os.path.join(root, "tools", "arte", "generado", "sfx_historia")
    dst_dir = os.path.join(root, "assets", "audio")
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
        "-v", f"{os.path.abspath(__file__)}:/app/generar_sfx_historia.py",
        "--entrypoint", "/opt/venv/bin/python3",
        "ghcr.io/debpalash/omnivoice-studio:rocm",
        "/app/generar_sfx_historia.py", "--inner",
    ]
    subprocess.run(cmd, check=True)

    trimmed_files = []
    for name, _, _, _ in STORY_SFX:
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
        filter_parts.append(f"[{i}:a]apad=pad_dur=0.45[a{i}]")
    concat_in = "".join(f"[a{i}]" for i in range(len(trimmed_files)))
    fc = ";".join(filter_parts) + f";{concat_in}concat=n={len(trimmed_files)}:v=0:a=1[out]"
    preview = os.path.join(raw_dir, "muestra_sfx_historia.mp3")
    subprocess.run(["carga_segura", "ffmpeg", "-y", *inputs, "-filter_complex", fc, "-map", "[out]", "-c:a", "libmp3lame", "-b:a", "160k", preview], check=True)

    subprocess.run(["bash", os.path.join(root, "tools", "arte", "respaldar.sh")], check=False)

    secrets = {}
    for line in open(os.path.expanduser("~/.config/telegram_secrets.env")):
        if "=" in line:
            k, v = line.strip().split("=", 1)
            secrets[k] = v.strip("'\"")
    subprocess.run([
        "curl", "-s", "-4", "-X", "POST", f"https://api.telegram.org/bot{secrets['TELEGRAM_TOKEN']}/sendAudio",
        "-F", f"chat_id={secrets['TELEGRAM_CHAT_ID']}",
        "-F", f"audio=@{preview}",
        "-F", "title=SFX Historia 0.9.1 (laud, paso, hoguera, monedas, suceso, esqueleto)",
        "-F", "performer=Rune & Roll (Stable Audio Open)",
        "-F", "caption=Muestra de los 6 nuevos SFX orgánicos para el Modo Historia (0.9.1)."
    ], check=False)
    print("ALL 6 STORY SFX READY IN assets/audio/")


if __name__ == "__main__":
    if "--inner" in sys.argv:
        run_inner()
    else:
        run_host()
