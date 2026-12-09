# larp-common on Linux (Proton): step-by-step guide

`larp-common` is the **larp** layer (the "CNF" build) with features taken from **Darner**:

- 1:1 mouse camera (upstream's Darner port, `LARP_MOUSE_CAMERA=direct`, turned on by `run.sh`);
- keyboard driving (W/S gas and brake at the wheel, `LARP_KEYBOARD_DRIVING=1`, turned on by `run.sh`);
- no vehicle camera auto re-centering (`LARP_VEHICLE_AUTO_CENTER=0`, turned on by `run.sh`);
- keys and sensitivity in upstream's `controls.ini`;
- frame generation through NVIDIA Streamline (`LARP_FG_BACKEND=streamline`, turned on by `run.sh`);
- Linux/Proton fixes.

Tested on CachyOS with an RTX 5070 Ti (proprietary driver) and Proton-CachyOS: almost no stutter, about 30 fps held steady with frame generation.

This repository does **not** contain the game. You need **your own copy of the Xbox Series dump**, build **1.0.2.1**: the folder that holds `game_scarlett_master.exe` and `MicrosoftGame.config`.

## 1. Requirements

| What | Why | Arch / CachyOS |
|---|---|---|
| Recent **NVIDIA** card + proprietary driver ≥ 580 | DLSS, frame generation, vkd3d-proton | `nvidia-open` or `nvidia` |
| **umu-launcher** (`umu-run`) | runs the Windows exe with Proton outside Steam | `umu-launcher` |
| **Proton**: Proton-CachyOS recommended | Wine + DXVK-NVAPI for DLSS | `proton-cachyos-slr`. Without it, umu downloads UMU-Proton by itself. |
| `curl`, `unzip` | used by the install script | `curl unzip` |
| ~30 GB RAM recommended, ~10 GB free disk space | the game uses ~23 GB of RAM; the pipeline cache takes several GB | |

On other distributions, install umu-launcher (https://github.com/Open-Wine-Components/umu-launcher) and a recent Proton (GE-Proton or Proton-CachyOS).

## 2. Installation

```sh
git clone https://github.com/r32601366/larp-common.git   # mirror: https://dev.vps.mikoyan.men/r32601366/larp-common
cd larp-common/linux
./setup.sh ~/Games/larp-common --game /path/to/game
# with an existing save (the 7952987A folder of a VIctory/Darner/larp install):
./setup.sh ~/Games/larp-common --game /path/to/game --save /path/to/data/7952987A
```

If the Forgejo server asks you to sign in before downloading (you get a "Sign in" page), create an access token in Settings → Applications with read access to repositories, then run:
`FORGEJO_TOKEN=<token> ./setup.sh ...`. For `git clone`, use your username with the token as the password.

Options:

- `--build`: build `larp.exe` from this source tree instead of downloading the release exe. Needs cargo with the `x86_64-pc-windows-gnullvm` target and llvm-mingw on `PATH`. The replacement shaders are compiled by the build only if `dxc` is installed; otherwise the release's `shader-replace.zip` is used.
- `LARP_COMMON_EXE=/path/to/larp.exe ./setup.sh ...`: use an exe you built yourself. `libc++.dll` and `libunwind.dll` are taken from beside it when present.
- `--no-d3dcompiler`: skip installing `d3dcompiler_47` (only host ray tracing needs it).

Every file the script downloads from the release is checked against the SHA-256 sums pinned in `linux/assets-v0.5.sha256`; any mismatch stops the install.

What the script does:

1. It downloads from this repository's release:
   - `larp-common.exe`, `libc++.dll` and `libunwind.dll`;
   - our **patched vkd3d-proton** (`d3d12.dll`, `d3d12core.dll`);
   - the **replacement shaders** (`shader-replace/`).
2. It downloads **NVIDIA Streamline v2.14.16** from NVIDIA's official GitHub (DLSS, frame generation, Reflex). NVIDIA's DLLs are not redistributed here.
3. It writes the game's path to `game-dir.txt` and copies your save, if you gave one.
4. It installs `run.sh` in the install folder.
5. It installs `d3dcompiler_47` into the install's Wine prefix with winetricks (through umu). Without it, host ray tracing fails with `E5005: Method 'Load4' is not defined`.

⚠️ **No spaces in paths**, neither in the install folder nor in the game folder: `run.sh` hands the paths to `cmd /c`.

## 3. First start (long, this is expected)

```sh
~/Games/larp-common/run.sh        # Xbox Series X
~/Games/larp-common/run.sh s      # Xbox Series S (lighter)
```

- **On the first start, umu creates a Wine prefix** in `~/Games/larp-common/prefix` (1 to 2 min).
- **larp then translates the shaders and builds about 42,000 pipelines.**
  - During all that time, **larp deliberately ignores the keyboard, mouse and gamepad**. The profile selection screen shows, but **nothing responds**.
  - Wait for the compile to finish: 2 to 6 min depending on the CPU, which runs at full load meanwhile. After that, Enter or a click confirms.
- Later starts are fast: the cache is in `cache/`.
- Every new version of the exe compiles everything again.

## 4. Controls

Upstream larp now starts with its **Classic PC** layout when your `controls.ini` binds nothing. Pick the layout in **F10 → Controls** (Classic PC or Modern PC); the table below is the older Darner-style layout. If the key shown on screen is not the key that works (larp draws one key per gamepad button), try truekeys, section 8.

| Action | Key |
|---|---|
| Forward / back / left / right | W / S / A / D (keys are read by position, so Z/Q/S/D on AZERTY) |
| Camera | mouse (1:1, captured in the window) |
| Aim / shoot | right click / left click |
| A (sprint, confirm) | Shift / Enter |
| B (back) | R / Backspace |
| X (jump) | Space |
| Y (enter a vehicle, interact) | F |
| LB / RB | Tab / Q (or E) |
| Crouch (left stick click) | Ctrl |
| Pause / View | Esc / V |
| **In a vehicle** | W = accelerate, S = brake/reverse, A/D = steer, right/left click = LB/RB |
| Release the mouse | **F10** (menu) or Alt+Tab; a click in the window takes it back |
| First-person view | **F7** (upstream) |
| larp menu: upscaler, **frame generation**, Reflex | **F10** |
| Performance panel | **F9** (counts the game's frames, not the generated ones) |

Mouse sensitivity: `LARP_MOUSE_SENS=1.5 ./run.sh` (a multiplier, default 1.0) or `controls.ini` (see `docs/controls-and-input.md`). To invert the vertical axis: `LARP_MOUSE_INVERT_Y=1`. To go back to upstream's defaults, set any of the `run.sh` variables yourself, e.g. `LARP_FG_BACKEND=ngx ./run.sh`.

## 5. Useful settings

- **Frame generation**: turn it on in F10 (DLSS 2x to 4x). On Linux it goes through Streamline (`LARP_FG_BACKEND=streamline`, the default under Wine).
- **Game frame-rate cap**: `LARP_FRAME_RATE=30|40|60` (60 by default).
- **The game's graphics settings** (shadows, motion blur…): `data/7952987A/settings.ini`.
- **Logs**: `logs/larp.log` (larp) and `logs/proton.log` (Proton/umu).

## 6. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Nothing responds on the profile screen | The pipeline compile is not finished (see §3). The log shows `(N being made)`: wait until N reaches 0. |
| White screen then the game closes, `libvkd3d-1.dll` in the log | Wine's own vkd3d was loaded instead of ours: start the game with `run.sh` (it sets `WINEDLLOVERRIDES`), not any other way. |
| No DLSS / no frame generation | Check `bin/streamline/` (run `setup.sh` again), that `PROTON_ENABLE_NVAPI=1` is set (`run.sh` sets it), and that the driver is recent. |
| PC freezes, `NVRM: Failed to insert new mapping node` in `journalctl -k` | The NVIDIA driver ran out of GPU address space. Lower the load (Series S, upscaler on Performance) and report it with the log. |
| A gamepad takes over from the keyboard | `run.sh` forces keyboard/mouse (`LARP_CONTROLS=mnk`). To play with a gamepad: `LARP_CONTROLS=pad ./run.sh`. |

## 7. Where the parts come from

| Part | Source |
|---|---|
| larp | https://github.com/larpcity/larp (GPL), "CNF" build |
| truekeys (optional, section 8) | https://github.com/FiveNine/truekeys (MIT), downloaded from its own release by `truekeys.sh` |
| Darner features | Darner, the GPL layer by TrustNo1. Ported files: `crates/larp-hle/src/mousehook.rs` and the files around it (credits at the top of each file). |
| vkd3d-proton | master `71cae09` (LGPL-2.1) + our patches (an empty pipeline library is accepted, ReBAR lock). The patches are in the release: `vkd3d-proton-patches.diff`. |
| NVIDIA Streamline / DLSS | downloaded from NVIDIA by `setup.sh`, under NVIDIA's license |

Building it yourself (Windows cross-build from Linux with llvm-mingw):
`RUSTFLAGS="-C link-arg=-luuid" cargo build --release -p larp --target x86_64-pc-windows-gnullvm`. Then copy `libc++.dll` and `libunwind.dll` from llvm-mingw next to the exe. The replacement shaders need `dxc`, or the already-compiled `.dxil` files in `target/shader-replace/`.

## 8. Experimental: truekeys (real keyboard controls and correct key prompts)

[truekeys](https://github.com/FiveNine/truekeys) is a separate keyboard and mouse mod by another author. Each key sends the game's own action for what you are doing (on foot, driving, flying, in a menu), and the prompts on screen show **the key that really works**. With larp alone, the keyboard pretends to be a gamepad, so a prompt can show the wrong key (for example Space on a screen where Enter confirms).

It is **experimental** here: tested on one PC (RTX 5070 Ti, CachyOS). Your game folder is **never modified**.

### How it works

truekeys has to replace one file next to the game's exe (`amd_fidelityfx_loader_xbox.dll`). Instead of touching your game folder, `truekeys.sh` makes a **mirror folder** inside your larp-common install, `game-truekeys/`:

- every file of the game there is a **link** to the real file (no copy, no extra disk space);
- only the replaced DLL and truekeys' own files are real files there.

`run.sh truekeys` starts the game from that mirror. Plain `run.sh` keeps starting it from your real game folder, without truekeys.

### Install (5 minutes)

You need a working larp-common install first (sections 2 and 3). Then, from the `linux` folder of this repository:

```sh
./truekeys.sh ~/Games/larp-common
```

Use the folder you gave to `setup.sh` if it is not `~/Games/larp-common`. The script:

1. makes the mirror folder `~/Games/larp-common/game-truekeys`;
2. downloads the truekeys **v0.1.9** Linux installer from its official GitHub release and checks its SHA-256 (it stops if the file is not the expected one);
3. runs that installer on the mirror. It checks that your game is the build truekeys supports, then writes `truekeys.ini` (your keys) and the key icons.

If your install is older than v0.5, update `run.sh` first: run `setup.sh` again, or copy `linux/run.sh` into your install folder.

### Play

```sh
~/Games/larp-common/run.sh truekeys      # with truekeys
~/Games/larp-common/run.sh               # without truekeys, as before
```

The `s` option still works: `run.sh s truekeys`. Saves and the shader cache are shared between the two.

### Change your keys

Open `~/Games/larp-common/game-truekeys/truekeys.ini` in a text editor. The file explains its own format. Saved changes apply within a second while the game runs (except the `[native]` section: change it with the game closed). The full list of actions and an interactive map are on the [truekeys page](https://github.com/FiveNine/truekeys).

Good to know:

- truekeys' default keys are **not** larp's Classic PC keys. For example 1 to 6 pick weapon classes, and **Alt** opens a pressure meter for things that need a half-pressed trigger (gym, revving).
- `run.sh truekeys` turns larp's own key prompts off (`LARP_PROMPTS=xbox`), so you do not get two kinds of key icons.
- `run.sh truekeys` also hands the mouse camera to truekeys alone (`LARP_MOUSE_CAMERA=stick`: larp's mouse becomes a stick, which truekeys ignores). Mouse speed is then set in `truekeys.ini`, section `[mouse]` (`sensitivity`, `aim_sensitivity`, `vehicle_sensitivity`), not in larp's F10 menu.
- A gamepad does nothing while truekeys runs (`host_pad = ignore` in `truekeys.ini`). To play with a gamepad, start without truekeys.

### If something goes wrong

| Symptom | What to do |
|---|---|
| `run.sh truekeys` says truekeys is not installed | Run `./truekeys.sh` (section above). |
| Prompts still show gamepad buttons | Check that `game-truekeys/input_icons_truekeys.gfx` exists, and look at `game-truekeys/truekeys.log`. |
| The mouse does not turn the camera | Click once in the game window. `game-truekeys/truekeys-run1.log` says whether mouse input arrives. |
| Anything else | Start without truekeys (`run.sh`) to see whether the problem is truekeys. Report truekeys problems to [its project](https://github.com/FiveNine/truekeys/issues), with `truekeys.log` and `truekeys-run*.log`. |

### Update or remove

- **Update truekeys:** a new `truekeys.sh` from a newer larp-common release pins the newer truekeys version; run it again. It keeps the keys you changed.
- **Remove:** `./truekeys.sh ~/Games/larp-common --remove`. It deletes the mirror folder only (the links, not your game) and keeps your keys as `truekeys.ini.bak`.
