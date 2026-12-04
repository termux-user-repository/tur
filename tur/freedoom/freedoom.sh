#!/usr/bin/env sh
waddir="$(dirname "$(realpath "$0")")/../share/games/doom"
case "$(basename "$0")" in
	freedoom1) iwad="freedoom1.wad" ;;
	freedm)    iwad="freedm.wad" ;;
	*)         iwad="freedoom2.wad" ;;
esac

if [ -n "${DOOM_ENGINE:-}" ]; then
	if command -v "$DOOM_ENGINE" >/dev/null 2>&1; then
		exec "$DOOM_ENGINE" -iwad "$waddir/$iwad" "$@"
	fi
	echo "freedoom: DOOM_ENGINE '$DOOM_ENGINE' not found" >&2
	exit 1
fi

for engine in gzdoom dsda-doom prboom-plus crispy-doom woof odamex chocolate-doom; do
	if command -v "$engine" >/dev/null 2>&1; then
		exec "$engine" -iwad "$waddir/$iwad" "$@"
	fi
done

echo "freedoom: no Doom engine found (install chocolate-doom)" >&2
exit 1
