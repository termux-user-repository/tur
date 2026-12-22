#!/usr/bin/env bash
set -e -u -o pipefail

REPO_DIR="$(cd "$(realpath "$(dirname "$0")")"; pwd)"
TERMUX_BASE_DIR="/data/data/com.termux/files"
TERMUX_HOME="$TERMUX_BASE_DIR/home"
TERMUX_PREFIX="$TERMUX_BASE_DIR/usr"

: "${TERMUX_ARCH:=x86_64}"
: "${TERMUX_VERSION:=0.118.3}"
: "${REDROID_IMAGE:=redroid/redroid:11.0.0-latest}"
: "${CONTAINER_NAME:=redroid-${TERMUX_ARCH}}"

if [ -z "${PACKAGE_TO_BUILD:-}" ]; then
	echo "ERROR: PACKAGE_TO_BUILD is not set." >&2
	exit 1
fi

echo "Architecture: $TERMUX_ARCH"
echo "Redroid image: $REDROID_IMAGE"
echo "Package(s) to build: $PACKAGE_TO_BUILD"

HOST_UID="$(id -u)"
HOST_GID="$(id -g)"
TMP_DIR="$(mktemp -d)"

__cleanup() {
	local exit_code=$?
	echo "Cleaning up Redroid container '$CONTAINER_NAME'..."
	sudo chown -R "${HOST_UID}:${HOST_GID}" "$REPO_DIR" || true
	docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
	rm -rf "$TMP_DIR" || true
	exit "$exit_code"
}
trap __cleanup EXIT

__run_as_termux() {
	docker exec "$CONTAINER_NAME" /tur/common-files/run-as-termux.sh "$@"
}

__dump_redroid_diagnostics() {
	echo "=== Container state ===" >&2
	docker inspect --format 'Status={{.State.Status}} ExitCode={{.State.ExitCode}} OOMKilled={{.State.OOMKilled}} Error={{.State.Error}}' "$CONTAINER_NAME" >&2 || true
	echo "=== Container logs ===" >&2
	docker logs --tail 100 "$CONTAINER_NAME" >&2 || true
	echo "=== Kernel dmesg (tail) ===" >&2
	sudo dmesg | tail -n 100 >&2 || true
}

__start_redroid() {
	lscpu | grep -iE 'architecture|model name|op-mode|flags' || true
	local attempt
	local max_attempts=3
	for attempt in $(seq 1 "$max_attempts"); do
		echo "Starting Redroid container '$CONTAINER_NAME' (attempt $attempt/$max_attempts)..."
		docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
		docker run -d --privileged \
			--name "$CONTAINER_NAME" \
			--volume "$REPO_DIR":/tur \
			"$REDROID_IMAGE" \
			androidboot.redroid_width=720 \
			androidboot.redroid_height=1280 \
			androidboot.redroid_gpu_mode=guest \
			androidboot.use_memfd=1 \
			androidboot.redroid_net_ndns=1 \
			androidboot.redroid_net_dns1=8.8.8.8

		echo "Waiting for Android to complete boot..."
		local counter=0
		local maxcnt=60
		local booted=false
		while true; do
			local running
			running="$(docker inspect -f '{{.State.Running}}' "$CONTAINER_NAME" 2>/dev/null || echo false)"
			if [ "$running" != "true" ]; then
				echo "WARN: Redroid container '$CONTAINER_NAME' exited unexpectedly during boot (attempt $attempt/$max_attempts)." >&2
				__dump_redroid_diagnostics
				break
			fi
			local boot_completed
			boot_completed="$(docker exec "$CONTAINER_NAME" getprop sys.boot_completed 2>/dev/null | tr -d '\r\n' || true)"
			if [ "$boot_completed" = "1" ] && docker exec "$CONTAINER_NAME" pm path android >/dev/null 2>&1; then
				echo "Android boot completed."
				docker exec "$CONTAINER_NAME" getprop ro.product.cpu.abilist || true
				# Disable Android 12+ Phantom Process Killer (no-op on Android 11)
				docker exec "$CONTAINER_NAME" sh -c '
					device_config set_sync_disabled_for_tests persistent 2>/dev/null || true
					device_config put activity_manager max_phantom_processes 2147483647 2>/dev/null || true
					settings put global settings_enable_monitor_phantom_procs false 2>/dev/null || true
				' || true
				booted=true
				break
			fi
			counter=$((counter + 1))
			if [ "$counter" -ge "$maxcnt" ]; then
				echo "WARN: Timed out waiting for Redroid boot (attempt $attempt/$max_attempts)." >&2
				__dump_redroid_diagnostics
				break
			fi
			sleep 3
		done

		if [ "$booted" = "true" ]; then
			return 0
		fi
		docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
		if [ "$attempt" -lt "$max_attempts" ]; then
			echo "Retrying Redroid startup in 3s..."
			sleep 3
		fi
	done

	echo "ERROR: Redroid failed to boot after $max_attempts attempts." >&2
	exit 1
}

__install_termux() {
	local abi
	case "$TERMUX_ARCH" in
		aarch64)
			abi="arm64-v8a"
			;;
		arm)
			abi="armeabi-v7a"
			;;
		i686)
			abi="x86"
			;;
		x86_64)
			abi="x86_64"
			;;
		*)
			echo "ERROR: Invalid arch '$TERMUX_ARCH'." >&2
			exit 1
			;;
	esac

	local apk_name="termux-app_v${TERMUX_VERSION}+github-debug_${abi}.apk"
	local url="https://github.com/termux/termux-app/releases/download/v${TERMUX_VERSION}/${apk_name}"
	echo "Downloading $url ..."
	curl -fSLo "$TMP_DIR/$apk_name" "$url"

	docker cp "$TMP_DIR/$apk_name" "$CONTAINER_NAME:/data/local/tmp/termux.apk"
	docker exec "$CONTAINER_NAME" pm install -r -g /data/local/tmp/termux.apk
	docker exec "$CONTAINER_NAME" rm -f /data/local/tmp/termux.apk
	rm -f "$TMP_DIR/$apk_name"

	echo "Launching Termux to extract bootstrap..."
	docker exec "$CONTAINER_NAME" am start -n com.termux/com.termux.app.TermuxActivity

	local counter=0
	local maxcnt=60
	while ! docker exec "$CONTAINER_NAME" sh -c "[ -x '$TERMUX_PREFIX/bin/bash' ] && [ -d '$TERMUX_HOME' ]" >/dev/null 2>&1; do
		counter=$((counter + 1))
		echo "Waiting for Termux bootstrap ($counter/$maxcnt)..."
		if [ "$counter" -ge "$maxcnt" ]; then
			echo "ERROR: Timed out waiting for Termux bootstrap." >&2
			docker exec "$CONTAINER_NAME" logcat -d -t 100 || true
			exit 1
		fi
		sleep 5
	done

	# Give bootstrap finalization a moment, then stop the UI activity
	sleep 3
	docker exec "$CONTAINER_NAME" am force-stop com.termux
}

__build_package() {
	local termux_uid termux_gid
	termux_uid="$(docker exec "$CONTAINER_NAME" stat -c %u "$TERMUX_BASE_DIR" | tr -d '\r\n')"
	termux_gid="$(docker exec "$CONTAINER_NAME" stat -c %g "$TERMUX_BASE_DIR" | tr -d '\r\n')"
	echo "Termux UID:GID = ${termux_uid}:${termux_gid}"

	# Ensure Termux user owns the bind-mounted repo and helper script is executable
	chmod +x "$REPO_DIR/common-files/run-as-termux.sh"
	sudo chown -R "${termux_uid}:${termux_gid}" "$REPO_DIR"

	# Fallback static setgroups/setgid/setuid helper if the Redroid image has no su binary
	if ! docker exec "$CONTAINER_NAME" sh -c '[ -x /system/xbin/su ] || [ -x /system/bin/su ]'; then
		echo "No su binary found in Redroid image; building fallback su-termux helper..."
		cat << 'EOF' > "$TMP_DIR/su-termux.c"
#define _GNU_SOURCE
#include <grp.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
	if (argc < 4) {
		fprintf(stderr, "Usage: %s <uid> <gid> <prog> [args...]\n", argv[0]);
		return 1;
	}
	uid_t uid = (uid_t)strtoul(argv[1], NULL, 10);
	gid_t gid = (gid_t)strtoul(argv[2], NULL, 10);
	gid_t groups[] = { gid, 3003, 9997 };
	if (setgroups(3, groups) != 0) { perror("setgroups"); return 1; }
	if (setgid(gid) != 0) { perror("setgid"); return 1; }
	if (setuid(uid) != 0) { perror("setuid"); return 1; }
	execv(argv[3], &argv[3]);
	perror("execv");
	return 127;
}
EOF
		gcc -O2 -static "$TMP_DIR/su-termux.c" -o "$TMP_DIR/su-termux"
		docker cp "$TMP_DIR/su-termux" "$CONTAINER_NAME:/data/local/tmp/su-termux"
		docker exec "$CONTAINER_NAME" chmod 755 /data/local/tmp/su-termux
	fi

	echo "Verifying Termux execution environment and network access..."
	__run_as_termux -c 'id && uname -a && curl -fsI https://packages-cf.termux.dev/apt/termux-main/dists/stable/Release | head -n 5'

	echo "Setting up Termux build environment..."
	__run_as_termux -c 'cd /tur && ./scripts/setup-termux.sh'

	echo "Building package(s): $PACKAGE_TO_BUILD"
	__run_as_termux -c "cd /tur && ./build-package.sh -I $PACKAGE_TO_BUILD"
}

__start_redroid
__install_termux
__build_package
