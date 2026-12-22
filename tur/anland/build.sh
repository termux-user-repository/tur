TERMUX_PKG_HOMEPAGE=https://github.com/lfdevs/anland-termux
TERMUX_PKG_DESCRIPTION="Anland display daemon"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@lfdevs"
TERMUX_PKG_VERSION="5.13.5"
TERMUX_PKG_SRCURL="https://github.com/lfdevs/anland-termux/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=860b22cc6df4ebefd82e734fcb073dd0f0d290acfd3886c624ee8446d51c9366
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	local src_dir="$TERMUX_PKG_SRCDIR/termux/anland"
	make -f "$src_dir/Makefile" \
		SRC_DIR="$src_dir" BUILD_DIR="$PWD" \
		CC="$CC" CPPFLAGS="$CPPFLAGS" CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS" \
		-j "$TERMUX_PKG_MAKE_PROCESSES" all
}

termux_step_make_install() {
	local src_dir="$TERMUX_PKG_SRCDIR/termux/anland"
	ANDROID_HOME="$ANDROID_HOME" AIDL="${TERMUX_D8%/*}/aidl" D8="$TERMUX_D8" \
	make -f "$src_dir/Makefile" \
		SRC_DIR="$src_dir" BUILD_DIR="$PWD" \
		CC="$CC" CPPFLAGS="$CPPFLAGS" CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS" \
		-j 1 PREFIX="$TERMUX_PREFIX" DESTDIR= install
}

termux_step_post_massage() {
	if [[ "$TERMUX_PACKAGE_FORMAT" == "pacman" ]]; then
		chmod 0444 libexec/anland/anland-bridge.jar
	fi
}

termux_step_create_debscripts() {
	[[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]] || return 0

	# Termux dpkg reopens the extracted file for writing during unpack.
	# Remove write permission only after unpack so ART can load the JAR.
	cat > postinst <<-EOF
		#!$TERMUX_PREFIX/bin/sh
		set -eu
		if [ "\$1" = configure ]; then
			chmod 0444 "\${DPKG_ROOT:-}$TERMUX_PREFIX/libexec/anland/anland-bridge.jar"
		fi
	EOF
	chmod 0755 postinst
}
