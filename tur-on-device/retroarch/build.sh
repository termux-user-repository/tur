TERMUX_PKG_HOMEPAGE="https://www.retroarch.com"
TERMUX_PKG_DESCRIPTION="Frontend for emulators, game engines and media players"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="1.22.2"
TERMUX_PKG_SRCURL="https://github.com/libretro/RetroArch/archive/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256="245ef18c8fa8fbd9fbb5eb25cf43e17c6aace2f95c1ed99873cbd794012bb232"
TERMUX_PKG_DEPENDS="libandroid-shmem, fontconfig, libzip, libx11, libxrandr, libxext, freetype, pulseaudio, sdl2, sdl2-ttf, libglvnd, ffmpeg, libsixel, zlib, libxcb, vulkan-loader, libwayland, libxkbcommon, libdecor"
TERMUX_PKG_BUILD_DEPENDS="mesa-dev, vulkan-headers, libwayland-protocols"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-ffmpeg
--enable-vulkan
--disable-opengl
--enable-opengles
--enable-egl
--disable-alsa
--enable-pulse
--enable-x11
--enable-sdl2
--enable-microphone
--enable-wayland
"

termux_step_pre_configure() {
	export CROSS_COMPILE="$TERMUX_HOST_PLATFORM-"
	export PKG_CONF_PATH="$PKG_CONFIG"
	export CFLAGS+=" $CPPFLAGS"
	export CXXFLAGS+=" $CPPFLAGS"
	export LDFLAGS+=" -landroid-shmem"

	# 1. Patch linux_common.c for Android Bionic (missing pthread_cancel / pthread_setcancelstate)
	sed -i '1i #include <signal.h>' input/common/linux_common.c
	sed -i 's/pthread_setcancelstate(PTHREAD_CANCEL_DISABLE, NULL);/#ifndef __ANDROID__\n\t\tpthread_setcancelstate(PTHREAD_CANCEL_DISABLE, NULL);\n#endif/' input/common/linux_common.c
	sed -i 's/pthread_setcancelstate(PTHREAD_CANCEL_ENABLE, NULL);/#ifndef __ANDROID__\n\t\tpthread_setcancelstate(PTHREAD_CANCEL_ENABLE, NULL);\n#endif/' input/common/linux_common.c
	sed -i 's/if (pthread_cancel(thread) != 0)/#ifdef __ANDROID__\n      if (pthread_kill(thread, SIGUSR1) != 0)\n#else\n      if (pthread_cancel(thread) != 0)\n#endif/' input/common/linux_common.c

	# 2. Add Termux's shm_open / shm_unlink shim (same as PPSSPP) to wayland_common.c
	cat << 'EOF' > wayland_shm_shim.h
#ifdef __ANDROID__
#include <alloca.h>
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <unistd.h>

static int shm_unlink(const char *name) {
	size_t namelen;
	char *fname;
	while (name[0] == '/') ++name;
	if (name[0] == '\0') {
		errno = EINVAL;
		return -1;
	}
	namelen = strlen(name);
	fname = (char *)alloca(sizeof("@TERMUX_PREFIX@/tmp/") - 1 + namelen + 1);
	memcpy(fname, "@TERMUX_PREFIX@/tmp/", sizeof("@TERMUX_PREFIX@/tmp/") - 1);
	memcpy(fname + sizeof("@TERMUX_PREFIX@/tmp/") - 1, name, namelen + 1);
	return unlink(fname);
}

static int shm_open(const char *name, int oflag, mode_t mode) {
	size_t namelen;
	char *fname;
	int fd;
	while (name[0] == '/') ++name;
	if (name[0] == '\0') {
		errno = EINVAL;
		return -1;
	}
	namelen = strlen(name);
	fname = (char *)alloca(sizeof("@TERMUX_PREFIX@/tmp/") - 1 + namelen + 1);
	memcpy(fname, "@TERMUX_PREFIX@/tmp/", sizeof("@TERMUX_PREFIX@/tmp/") - 1);
	memcpy(fname + sizeof("@TERMUX_PREFIX@/tmp/") - 1, name, namelen + 1);
	fd = open(fname, oflag, mode);
	if (fd != -1) {
		int flags = fcntl(fd, F_GETFD, 0);
		flags |= FD_CLOEXEC;
		if (fcntl(fd, F_SETFD, flags) == -1) {
			int save_errno = errno;
			close(fd);
			fd = -1;
			errno = save_errno;
		}
	}
	return fd;
}
#endif
EOF
	sed -i "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" wayland_shm_shim.h
	sed -i '1i #include "wayland_shm_shim.h"' gfx/common/wayland_common.c
}

termux_step_configure() {
	./configure --prefix="$TERMUX_PREFIX" $TERMUX_PKG_EXTRA_CONFIGURE_ARGS
}
