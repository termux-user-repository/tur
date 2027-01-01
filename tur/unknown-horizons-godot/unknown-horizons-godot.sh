#!/usr/bin/env sh
exec godot --main-pack "$(dirname "$(readlink -f "$0")")/../share/games/unknown-horizons-godot/unknown-horizons-godot.pck" "$@"
