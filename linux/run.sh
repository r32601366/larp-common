#!/usr/bin/env bash
# Starts larp-common under Proton (umu-run). Usage: ./run.sh [s] [intro] [truekeys]
#   s = Xbox Series S (default Series X); intro = keep the intro video; truekeys = with truekeys (linux/truekeys.sh).
# Variables: PROTONPATH (default: proton-cachyos-slr if installed, else UMU-Proton downloaded by umu),
#   LARP_FG_BACKEND=streamline|ngx, LARP_FRAME_RATE=30|40|60; see docs/environment-variables.md for the rest.
set -u
D="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
w() { printf 'Z:%s' "$(printf '%s' "$1" | tr '/' '\\')"; }
GAME_DIR=$(cat "$D/game-dir.txt")
# truekeys (experimental, see linux/truekeys.sh): the game from the mirror folder, larp's own key prompts off.
if [[ " $* " == *" truekeys "* ]]; then
    [ -f "$D/game-truekeys/game_scarlett_master.exe" ] || { echo "truekeys is not installed: run linux/truekeys.sh $D"; exit 1; }
    GAME_DIR="$D/game-truekeys"
    export LARP_PROMPTS=xbox
    # larp's direct mouse camera would turn the camera too; as a stick it goes to the gamepad, which truekeys ignores.
    export LARP_MOUSE_CAMERA=stick
fi
export WINEPREFIX=${WINEPREFIX:-$D/prefix} GAMEID=umu-default
if [ -z "${PROTONPATH:-}" ] && [ -d /usr/share/steam/compatibilitytools.d/proton-cachyos-slr ]; then
    export PROTONPATH=/usr/share/steam/compatibilitytools.d/proton-cachyos-slr
fi
export PROTON_ENABLE_NVAPI=1 PROTON_HIDE_NVIDIA_GPU=0 VKD3D_CONFIG=${VKD3D_CONFIG-dxr}
export WINEDEBUG=${WINEDEBUG:--all,err+vulkan}
export WINEDLLOVERRIDES="d3d12,d3d12core=n,b"          # our vkd3d-proton (bin/), not Proton's
export LARP_CACHE_DIR=$(w "$D/cache") LARP_DATA_DIR=$(w "$D/data") LARP_FRAME_RATE=${LARP_FRAME_RATE:-60}
export LARP_CONTROLS=${LARP_CONTROLS:-mnk}               # keyboard/mouse (otherwise a detected gamepad takes over)
# larp-common defaults (all opt-in upstream): direct 1:1 mouse camera, keyboard driving, no vehicle camera
# auto-center, frame generation through Streamline (better pacing under Proton than larp's NGX path).
export LARP_MOUSE_CAMERA=${LARP_MOUSE_CAMERA:-direct} LARP_KEYBOARD_DRIVING=${LARP_KEYBOARD_DRIVING:-1}
export LARP_VEHICLE_AUTO_CENTER=${LARP_VEHICLE_AUTO_CENTER:-0} LARP_FG_BACKEND=${LARP_FG_BACKEND:-streamline}
export LARP_SDL_PATH=$(w "$D/bin/no-sdl")                # no SDL3: gamepads through XInput
export LARP_DLSS_PATH=$(w "$D/bin/streamline") LARP_STREAMLINE_DIR=$(w "$D/bin/streamline")
A=(run "$(w "$GAME_DIR/game_scarlett_master.exe")" --execute)
[[ " $* " == *" s "* ]] && A+=(--console series-s)
A+=(--)
[[ " $* " == *" intro "* ]] || A+=(-skipToIIS)
mkdir -p "$D/logs" "$D/bin/no-sdl"
cd "$D" || exit 1
# Under umu larp's output never reaches the terminal: cmd redirects it to logs/larp.log.
exec umu-run cmd /c "$(w "$D/bin/larp-common.exe") ${A[*]} > $(w "$D/logs/larp.log") 2>&1" > "$D/logs/proton.log" 2>&1
