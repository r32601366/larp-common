#!/usr/bin/env bash
# EXPERIMENTAL: adds truekeys (https://github.com/FiveNine/truekeys, MIT) to a larp-common install,
# without changing anything in your game folder.
#
# truekeys replaces one DLL beside the game's exe. To keep your game folder untouched, this script
# makes a "mirror" folder inside the install (INSTALL/game-truekeys): every file of the game is a
# symbolic link to the real one, and only the DLL truekeys replaces is a real file there.
#
# Usage: ./truekeys.sh [INSTALL]            install or update (INSTALL defaults to ~/Games/larp-common)
#        ./truekeys.sh [INSTALL] --remove   remove the mirror (your truekeys.ini is kept as INSTALL/truekeys.ini.bak)
# Then start the game with: INSTALL/run.sh truekeys
set -euo pipefail
DEST=$HOME/Games/larp-common; REMOVE=0
for a in "$@"; do
    case "$a" in
        --remove) REMOVE=1 ;;
        *) DEST=$a ;;
    esac
done
# The truekeys release this script was checked against: its Linux installer and that file's SHA-256.
TK_TAG=${TK_TAG:-v0.1.9}
TK_SHA256=${TK_SHA256:-572da075b14b1e507d564630468ea2c278b8ff3f38c79a464bb1f4eff2de51af}
LOADER=amd_fidelityfx_loader_xbox.dll
MIRROR="$DEST/game-truekeys"

[ -f "$DEST/game-dir.txt" ] || { echo "no larp-common install in $DEST (run setup.sh first)"; exit 1; }
GAME=$(cat "$DEST/game-dir.txt")
[ -f "$GAME/game_scarlett_master.exe" ] || { echo "no game_scarlett_master.exe in $GAME (see $DEST/game-dir.txt)"; exit 1; }

if [ "$REMOVE" = 1 ]; then
    [ -d "$MIRROR" ] || { echo "nothing to remove: $MIRROR does not exist"; exit 0; }
    [ -f "$MIRROR/truekeys.ini" ] && cp "$MIRROR/truekeys.ini" "$DEST/truekeys.ini.bak" && echo "kept your bindings as $DEST/truekeys.ini.bak"
    # Only links and truekeys' own files live here; rm does not follow the links into the game folder.
    rm -rf -- "$MIRROR"
    echo "removed $MIRROR. Start the game without truekeys: $DEST/run.sh"
    exit 0
fi

# 1. The mirror: a link to each entry of the game folder, except the DLL truekeys replaces.
mkdir -p "$MIRROR"
for e in "$GAME"/*; do
    n=$(basename "$e")
    [ "$n" = "$LOADER" ] && continue
    [ -e "$MIRROR/$n" ] || [ -L "$MIRROR/$n" ] || ln -s "$e" "$MIRROR/$n"
done
# The game's own loader as a real copy, so the installer renames the copy and never the original.
if [ ! -e "$MIRROR/$LOADER" ] && [ ! -e "$MIRROR/${LOADER%.dll}_original.dll" ]; then
    cp "$GAME/$LOADER" "$MIRROR/$LOADER"
fi
echo "mirror ready: $MIRROR (links to $GAME, which is not modified)"

# 2. The truekeys installer from its official release, checked against the pinned SHA-256.
mkdir -p "$DEST/truekeys"
INST="$DEST/truekeys/truekeys-installer-$TK_TAG"
if [ ! -f "$INST" ]; then
    echo "== downloading the truekeys $TK_TAG installer from github.com/FiveNine/truekeys"
    curl -fL --progress-bar -o "$INST.part" "https://github.com/FiveNine/truekeys/releases/download/$TK_TAG/truekeys-installer"
    mv "$INST.part" "$INST"
fi
have=$(sha256sum "$INST" | cut -d' ' -f1)
if [ "$have" != "$TK_SHA256" ]; then
    rm -f "$INST"
    echo "SHA-256 mismatch for the truekeys installer (expected $TK_SHA256, got $have); nothing installed"
    exit 1
fi
chmod +x "$INST"

# 3. Install truekeys into the mirror (it checks the game build itself).
"$INST" --install "$MIRROR"
echo
echo "Done. Start the game with truekeys:   $DEST/run.sh truekeys"
echo "Without truekeys, as before:          $DEST/run.sh"
echo "Your keys:                            $MIRROR/truekeys.ini (changes apply while the game runs)"
