TERMUX_PKG_HOMEPAGE="https://recoilengine.org/"
TERMUX_PKG_DESCRIPTION="Open-source RTS game engine (Spring fork) powering Zero-K and Beyond All Reason"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, GPL-3.0-or-later"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2026.09.03"
TERMUX_PKG_SRCURL="git+https://github.com/beyond-all-reason/RecoilEngine"
TERMUX_PKG_GIT_BRANCH="$TERMUX_PKG_VERSION"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_DEPENDS="fontconfig, freetype, libandroid-execinfo, libandroid-wordexp, libc++, libcurl, libdevil, libexpat, liblzma, libogg, libvorbis, libx11, libxcursor, openal-soft, opengl, sdl2 | sdl2-compat, zlib"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DINSTALL_PORTABLE=FALSE
-DBUILD_TESTING=OFF
-DUSE_MIMALLOC=OFF
-DSEVENZIP_BIN=$TERMUX_PKG_TMPDIR/7z
"

termux_step_pre_configure() {
	LDFLAGS+=" -landroid-execinfo -landroid-wordexp"
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DLIBUNWIND_LIBRARY=$($CC -print-file-name=libunwind.a)"
	cat <<- 'EOF' > "$TERMUX_PKG_TMPDIR/7z"
		#!/bin/sh
		shift 2
		out="$1"; shift
		exec zip -q -r "$out" "$@"
	EOF
	chmod +x "$TERMUX_PKG_TMPDIR/7z"
}
