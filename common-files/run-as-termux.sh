#!/system/bin/sh
set -e

export PATH="/system/bin:/system/xbin:$PATH"
BASE_DIR="/data/data/com.termux/files"

if [ "$(id -u)" = "0" ]; then
	TERMUX_UID="$(stat -c %u "$BASE_DIR")"
	TERMUX_GID="$(stat -c %g "$BASE_DIR")"
	SELF="$(realpath "$0")"
	# 3003 = AID_INET (access to /dev/socket/dnsproxyd & fwmarkd), 9997 = AID_EVERYBODY
	if [ -x /system/xbin/su ]; then
		exec /system/xbin/su "${TERMUX_UID},${TERMUX_GID},3003,9997" "$SELF" "$@"
	elif [ -x /system/bin/su ]; then
		exec /system/bin/su "${TERMUX_UID},${TERMUX_GID},3003,9997" "$SELF" "$@"
	elif [ -x /data/local/tmp/su-termux ]; then
		exec /data/local/tmp/su-termux "${TERMUX_UID}" "${TERMUX_GID}" "$SELF" "$@"
	else
		echo "ERROR: neither su nor /data/local/tmp/su-termux found." >&2
		exit 1
	fi
fi

export PREFIX="$BASE_DIR/usr"
export HOME="$BASE_DIR/home"
export TMPDIR="$BASE_DIR/usr/tmp"
export PATH="$PREFIX/bin:/system/bin:/system/xbin"
export TZ="UTC"
export LANG="en_US.UTF-8"
export TERM="xterm-256color"
export SHELL="$PREFIX/bin/bash"

# Redroid runs without SELinux W^X restrictions; tell termux-exec (v2+) that
# direct execve() is allowed (avoiding /apex/.../linker64 wrapping that breaks
# Perl $^X in intltool's CPAN postinst; see termux-exec-package#40).
export TERMUX_APP__TARGET_SDK="28"
export TERMUX_APP__SE_PROCESS_CONTEXT="u:r:untrusted_app_27:s0"
export TERMUX__SE_PROCESS_CONTEXT="u:r:untrusted_app_27:s0"

if [ -f "$PREFIX/lib/libtermux-exec-direct-ld-preload.so" ]; then
	export LD_PRELOAD="$PREFIX/lib/libtermux-exec-direct-ld-preload.so"
elif [ -f "$PREFIX/lib/libtermux-exec-ld-preload.so" ]; then
	export LD_PRELOAD="$PREFIX/lib/libtermux-exec-ld-preload.so"
elif [ -f "$PREFIX/lib/libtermux-exec.so" ]; then
	export LD_PRELOAD="$PREFIX/lib/libtermux-exec.so"
fi

exec "$SHELL" "$@"
