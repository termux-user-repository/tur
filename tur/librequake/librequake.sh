#!/usr/bin/env sh
gamedir="$(dirname "$(realpath "$0")")/../share/games/librequake"
for engine in "${QUAKE_ENGINE:-}" quakespasm vkquake; do
	if [ -n "$engine" ] && command -v "$engine" >/dev/null 2>&1; then
		exec "$engine" -basedir "$gamedir" "$@"
	fi
done
echo "librequake: no Quake engine found (install quakespasm or vkquake)" >&2
exit 1
