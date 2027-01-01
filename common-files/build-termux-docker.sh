#!/bin/bash
set -euo pipefail

: ${TERMUX_BUILDER_IMAGE_NAME:="termux/termux-docker:$ARCH"}
: ${CONTAINER_NAME:="termux-$ARCH"}

CONTAINER_HOME_DIR=/data/data/com.termux/files/home
REPOROOT="$(dirname $(readlink -f "$0"))/../"

if [ -n "${TERMUX_DOCKER_USE_SUDO-}" ]; then
	SUDO="sudo"
else
	SUDO=""
fi

echo "Running container '$CONTAINER_NAME' from image '$TERMUX_BUILDER_IMAGE_NAME'..."

# Check whether attached to tty and adjust docker flags accordingly.
if [ -t 1 ]; then
	DOCKER_TTY=" --tty"
else
	DOCKER_TTY=""
fi

# On 64-bit-only aarch64 hosts (e.g. Neoverse-V3) running 32-bit arm via qemu-arm,
# the host kernel rejects personality(PER_LINUX32) with EINVAL, which causes 32-bit
# Android Bionic libc to abort on startup. Use a minimal seccomp profile that allows
# everything except returning 0 for personality(PER_LINUX32).
USE_ARM_QEMU_SECCOMP=false
DOCKER_SECCOMP_OPT="seccomp=unconfined"
if [ "${ARCH:-}" = "arm" ] && [ "$(uname -m)" = "aarch64" ]; then
	if ! setarch linux32 true >/dev/null 2>&1; then
		USE_ARM_QEMU_SECCOMP=true
		DOCKER_SECCOMP_OPT="seccomp=$(readlink -f "$REPOROOT/common-files/seccomp-arm-qemu.json")"
	fi
fi

__change_container_pid_max() {
	echo "Changing /proc/sys/kernel/pid_max to 65535 for packages that need to run native executables using aosp-libs (for 32-bit architectures)"
	if [[ "$($SUDO docker exec $CONTAINER_NAME cat /proc/sys/kernel/pid_max)" -le 65535 ]]; then
		echo "No need to change /proc/sys/kernel/pid_max, current value is $($SUDO docker exec $DOCKER_TTY $CONTAINER_NAME cat /proc/sys/kernel/pid_max)"
	elif [ "$USE_ARM_QEMU_SECCOMP" = true ]; then
		# --privileged disables seccomp, so running the 32-bit arm image inside it would hit PER_LINUX32 EINVAL.
		# Since the main container uses --pid=host, setting pid_max on the host takes effect in the container.
		if ( echo 65535 | sudo tee /proc/sys/kernel/pid_max >/dev/null ); then
			echo "Successfully changed /proc/sys/kernel/pid_max on host"
		else
			echo "Failed to change /proc/sys/kernel/pid_max on host, some packages that need to run native executables using aosp-libs (for 32-bit architectures) may not work properly"
		fi
	else
		# On kernel versions >= 6.14, the pid_max value is pid namespaced, so we need to set it in the container namespace instead of host.
		# But some distributions may backport the pid namespacing to older kernels, so we check whether it's effective by checking the value in the container after setting it.
		$SUDO docker run --privileged --entrypoint /entrypoint_root.sh --pid="container:$CONTAINER_NAME" --rm "$TERMUX_BUILDER_IMAGE_NAME" sh -c "echo 65535 | tee /proc/sys/kernel/pid_max > /dev/null" || :
		if [[ "$($SUDO docker exec $CONTAINER_NAME cat /proc/sys/kernel/pid_max)" -eq 65535 ]]; then
			echo "Successfully changed /proc/sys/kernel/pid_max for container namespace"
		else
			echo "Failed to change /proc/sys/kernel/pid_max for container, falling back to setting it on host..."
			if ( echo 65535 | sudo tee /proc/sys/kernel/pid_max >/dev/null ); then
				echo "Successfully changed /proc/sys/kernel/pid_max on host, but it may affect other processes on the host system"
			else
				echo "Failed to change /proc/sys/kernel/pid_max on host as well, some packages that need to run native executables using aosp-libs (for 32-bit architectures) may not work properly"
			fi
		fi
	fi
}

if ! $SUDO docker container inspect $CONTAINER_NAME > /dev/null 2>&1; then
	echo "Creating new container..."
	$SUDO docker run \
		--interactive \
		--detach \
		--name $CONTAINER_NAME \
		--volume $REPOROOT:$CONTAINER_HOME_DIR/termux-packages \
		--security-opt "$DOCKER_SECCOMP_OPT" \
		--pid=host \
		--tty \
		-w $CONTAINER_HOME_DIR/termux-packages \
		$TERMUX_BUILDER_IMAGE_NAME
	__change_container_pid_max
fi

if [[ "$($SUDO docker container inspect -f '{{ .State.Running }}' $CONTAINER_NAME)" == "false" ]]; then
	$SUDO docker start $CONTAINER_NAME >/dev/null 2>&1
	__change_container_pid_max
fi

if [ "$#" -eq  "0" ]; then
	$SUDO docker exec --interactive $DOCKER_TTY $CONTAINER_NAME /entrypoint.sh
else
	$SUDO docker exec --interactive $DOCKER_TTY $CONTAINER_NAME /entrypoint.sh "$@"
fi
