# Art autogen on a local model (Steam Machine)

Status: needs-info. This is an experiment, not yet a ticket. If the test below passes, it replaces the paid-API route in tickets 05, 06 and 10.

## Idea

Generate the shot images on the user's Steam Machine with an open-weights image-edit model instead of a paid image API. Each image then costs £0; the only limits are time and electricity. The loop itself (`tools/art_autogen/`) does not change. Only the image backend and the scheduler differ:

- **Image backend:** ComfyUI runs on the Steam Machine as a local server with an HTTP API. A new `comfyui` adapter implements the existing `generate` / `edit` interface by sending ComfyUI a saved workflow with the prompt and reference images filled in. Cost records are £0. The spend caps become a time cap: stop at a set hour.
- **Model:** FLUX.2 [klein] 4B is the first candidate. It does image editing with up to 5 reference images and is built for consumer GPUs. Check its licence before using its output in a commercial game. Fallbacks:
  - a GGUF-quantised FLUX.1 Kontext [dev] (non-commercial licence);
  - a pixel-art fine-tune;
  - later, the Phase 3 style model.
- **Where the loop runs:** everything runs on the Steam Machine: a repo clone, Python, the Claude CLI (for the judge) and ComfyUI. A Linux timer replaces the Windows scheduled task, and results go back to the main PC through git. The alternative is ComfyUI on the Steam Machine with the Windows PC running the loop over the home network. That changes less code, but both machines must stay on overnight.

## What is known (Dec 2026)

- **Hardware:** the Steam Machine has an AMD RDNA3 GPU with 28 compute units, 8 GB of dedicated video memory (GDDR6) and 16 GB of system RAM. Its gaming performance is about RX 6600 / RTX 3060 level.
- **ComfyUI on AMD:** AMD's ComfyUI-on-Linux guide lists RDNA3 with 8 GB of video memory and 16 GB of RAM as the *minimum* setup. The Steam Machine sits exactly on that floor.
- **No reports:** nobody has published image generation on a Steam Machine, working or failing. This test would be the first.
- **Steam Deck precedent** (a different, older AMD chip): ComfyUI's ROCm path failed and fell back to the CPU at about 8 minutes per image. A Vulkan build of stable-diffusion.cpp did work.
- **Unknown chip support:** it is not known whether ROCm recognises the Steam Machine's GPU. If it doesn't, the `HSA_OVERRIDE_GFX_VERSION` workaround may be needed.
- **Memory needs of FLUX.2 klein 4B** are disputed: about 8 GB according to the BFL GitHub README, about 13 GB according to the BFL blog. FP8 versions cut that by up to 40%.
- **AMD limits:** the compressed-model (GGUF) path is reportedly weaker on AMD than on NVIDIA, and ComfyUI's dynamic memory-saving mode is NVIDIA-only.

Sources:
- [GamersNexus review](https://gamersnexus.net/pre-built-pc/valve-steam-machine-review-gpu-cpu-benchmarks-steamos-test-thermals-noise-and-price)
- [AMD ComfyUI on Radeon guide](https://rocm.blogs.amd.com/artificial-intelligence/comfyui-radeon-9000/README.html)
- [Steam Deck SD thread](https://steamcommunity.com/app/1675200/discussions/0/595134792309237790/)
- [FLUX.2 README](https://raw.githubusercontent.com/black-forest-labs/flux2/HEAD/README.md)
- [BFL klein blog](https://bfl.ai/blog/flux2-klein-towards-interactive-visual-intelligence)
- [8 GB Flux guide](https://localaimaster.com/blog/run-flux-on-low-vram-gpu)

## Pass bar

The test passes if all four of these hold:

1. **Runs on the GPU:** `torch.cuda.is_available()` is `True` and generation is not on the CPU.
2. **Fits in memory:** a 2–3 reference edit at the shot size completes without out-of-memory errors.
3. **Speed:** under about 3 minutes per take, which gives about 150 takes in an 8-hour night.
4. **Quality:** the art judge's style scores on a benchmark shot are roughly in line with hand-made ChatGPT drafts of the same shot. The user's eye is the final check.

If 1 fails, try the Vulkan fallback (step 9). If 2–4 fail, record the numbers here and stay on the ChatGPT semi-automated route.

## Setup and test, step by step

Expect one evening. Nothing here costs money or changes the repo.

### 1. Desktop mode and a terminal
1. On the Steam Machine, press the Steam button, then **Power**, then **Switch to Desktop**.
2. Open **Konsole** (the terminal) from the app launcher.
3. If you've never set a password, run `passwd` and set one. Some steps need it.
4. In **System Settings → Power Management**, turn off sleep while plugged in, so long runs aren't interrupted.

### 2. Make a container for the AI tools
SteamOS's system files are read-only and get reset by updates. Work inside a distrobox container instead; recent SteamOS versions include distrobox and podman.
```bash
distrobox --version            # if this fails, update SteamOS first
distrobox create --name ai --image ubuntu:24.04
distrobox enter ai
```
Everything below runs **inside** the container, where the prompt shows `ai`. Your home folder is shared with it.

### 3. Python and PyTorch for AMD (ROCm)
```bash
sudo apt update && sudo apt install -y python3-venv python3-pip git
mkdir -p ~/ai && cd ~/ai
python3 -m venv venv && source venv/bin/activate
pip install --upgrade pip
```
Get the current ROCm install command from https://pytorch.org/get-started/locally/ by choosing Linux, Pip, Python and ROCm. It looks like this, though the version number will differ:
```bash
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/rocm6.4
```

### 4. Does PyTorch see the GPU? (the key check)
```bash
python - <<'EOF'
import torch
print("gpu:", torch.cuda.is_available())
if torch.cuda.is_available():
    p = torch.cuda.get_device_properties(0)
    print(p.name, p.gcnArchName, round(p.total_memory/2**30, 1), "GB")
EOF
```
Write down the output, especially the `gfx…` name (the chip ID).
- **`gpu: True`:** go to step 5.
- **`gpu: False` or an error:** retry with the override. RDNA3 cards normally use `11.0.0`:
  ```bash
  export HSA_OVERRIDE_GFX_VERSION=11.0.0
  ```
  Run the check again. If it now works, add that `export` line to `~/.bashrc` inside the container.
- **Permission errors on `/dev/kfd`:** leave the container (`exit`) and run `ls -l /dev/kfd /dev/dri/renderD*` and `groups` on the host. Your user may need adding to the `render` and `video` groups; note what you see.
- **Still failing:** go to step 9 (Vulkan fallback).

### 5. Install ComfyUI
```bash
cd ~/ai
git clone https://github.com/comfyanonymous/ComfyUI
cd ComfyUI
pip install -r requirements.txt
python main.py --listen 0.0.0.0 --lowvram
```
Open `http://localhost:8188` in the Steam Machine's browser. From the Windows PC, use `http://<steam-machine-ip>:8188`; find the IP with `ip addr`.

### 6. Get the model
1. In ComfyUI, open **Workflow → Browse Templates** and look for a **FLUX.2 klein** image-edit template.
2. Open it. ComfyUI lists the missing model files with download links. Download them into the folders it names, all under `ComfyUI/models/`.
3. If the full model doesn't fit, look for an **FP8** or **GGUF Q4** version of the same model. GGUF needs the ComfyUI-GGUF custom node, installed through ComfyUI-Manager.
4. Note the licence shown on the model page.

### 7. Smoke test
1. In the template, generate one image from text only at 1024×1024.
2. While it runs, in a second Konsole tab (inside the container) run `watch -n1 rocm-smi`, or `amd-smi` if that's what's installed, to watch memory use.
3. Write down: time per image, peak memory, and whether it finished.

### 8. Real shot test (the quality check)
1. On the Windows PC, pick a shot from a storyboarded event that already has a ChatGPT draft with a verdict. The art-judge benchmark set is ideal.
2. From the storyboard tool, copy that shot's prompt and its reference images: the plate and the cast sheets.
3. In the ComfyUI edit template, load 2–3 of those references, paste the prompt and set the shot size. Generate 4 takes.
4. Copy the 4 images to the Windows PC as `assets/reference-plates/<saveAs stem>_vN.png`, using the next free version numbers.
5. On the Windows PC, from the repo root:
   ```
   python tools/art_judge/judge.py judge --board <eventId> --shot <S#>
   ```
6. Compare the scores of the new takes with the ChatGPT draft in the Shots tab. Then delete the test takes, or give them a verdict so they count as agreement data.

### 9. Fallback: Vulkan
Only do this if step 4 never shows the GPU. stable-diffusion.cpp has a Vulkan build that worked on the Steam Deck.
1. Check its README (https://github.com/leejet/stable-diffusion.cpp) to see whether it supports FLUX.2 klein or FLUX.1 Kontext, including reference-image edits.
2. If it does, build it with Vulkan enabled, following its README, and repeat steps 7–8 using its command line instead of ComfyUI.

### 10. Record results
Fill in the table below and tell Claude the outcome.

| Check | Result |
|---|---|
| SteamOS version | |
| GPU chip ID (`gcnArchName`) | |
| Override needed? | |
| Runtime used (ROCm / Vulkan) | |
| Model + variant (full / FP8 / GGUF Qn) and licence | |
| Text-to-image: seconds per image, peak memory | |
| Edit with 2–3 references at shot size: seconds per take, peak memory | |
| Judge scores (brief / style / cast) vs the ChatGPT draft | |
| Your eye: usable? | |

## If it passes: tickets to write

1. **ComfyUI image backend:** a `comfyui` adapter for `generate` / `edit`. It uses a saved workflow JSON with placeholders for the prompt, references and seed, and reports £0 cost and the time taken. It is tested against recorded ComfyUI API replies, with no GPU needed in the tests. Masked edits use ComfyUI inpainting, which fits ticket 07.
2. **Time cap:** a run stops cleanly at a configured clock time or after a set number of minutes. This mirrors the spend cap's stop-and-keep behaviour.
3. **Run on the Steam Machine:** a repo clone plus the Claude CLI logged in, a systemd user timer for the nightly run (replacing ticket 10's Windows task), and a git push of new takes, run logs and judgements in the morning. ComfyUI is started by the timer if it isn't already running.
4. **Bake-off (ticket 06)** compares local model variants against each other, and optionally against one paid API as a quality yardstick.

## If it fails

Record the numbers in the table above and fall back to the ChatGPT semi-automated route: a queue page with copyable prompts and references, and an inbox folder that auto-names and judges downloads. A used NVIDIA RTX 3060 12 GB in any PC remains the cheapest reliable local option.
