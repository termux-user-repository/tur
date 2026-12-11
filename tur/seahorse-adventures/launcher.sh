#!/bin/sh
# The game chdirs to the directory of sys.argv[0] (run_game.py), so the
# launcher must cd into the game directory first (like Debian's wrapper).
GAME_DIR="$(dirname "$(readlink -f "$0")")/../share/seahorse-adventures"
cd "$GAME_DIR" || exit 1
exec python3 run_game.py "$@"
