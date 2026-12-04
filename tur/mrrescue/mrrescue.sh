#!/usr/bin/env sh
exec love "$(dirname "$(realpath "$0")")/../share/games/mrrescue/mrrescue.love" "$@"
