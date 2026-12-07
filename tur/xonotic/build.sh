TERMUX_PKG_HOMEPAGE="https://xonotic.org/"
TERMUX_PKG_DESCRIPTION="A free, fast-paced first-person shooter"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, GPL-3.0-or-later"
TERMUX_PKG_LICENSE_FILE="COPYING, GPL-2, GPL-3"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.8.6"
TERMUX_PKG_SRCURL="https://dl.xonotic.org/xonotic-${TERMUX_PKG_VERSION}.zip"
TERMUX_PKG_SHA256=50850f8d800e7499722f6ea61e478e96464a375494b5a24da93aa0598cbe964d
TERMUX_PKG_DEPENDS="freetype, libcurl, libgmp, libjpeg-turbo, libogg, libpng, libtheora, libvorbis, libx11, opengl, sdl2 | sdl2-compat, xonotic-data, zlib"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology

termux_extract_src_archive() {
	rm -rf "$TERMUX_PKG_SRCDIR" Xonotic
	unzip -q "$TERMUX_PKG_CACHEDIR/$(basename "$TERMUX_PKG_SRCURL")"
	mv Xonotic "$TERMUX_PKG_SRCDIR"
}

termux_step_configure() {
	(cd source/d0_blind_id && ./configure --host="$TERMUX_HOST_PLATFORM" --prefix="$TERMUX_PREFIX" --enable-static --disable-shared)
}

termux_step_make() {
	make -C source/d0_blind_id -j "$TERMUX_PKG_MAKE_PROCESSES"

	local dp_sse=0
	[[ $TERMUX_ARCH == x86_64 || $TERMUX_ARCH == i686 ]] && dp_sse=1

	make -C source/darkplaces -j "$TERMUX_PKG_MAKE_PROCESSES" \
		DP_MAKE_TARGET=linux \
		DP_SSE="$dp_sse" \
		DP_FS_BASEDIR="$TERMUX_PREFIX/share/games/xonotic" \
		DP_PRELOAD_DEPENDENCIES=1 \
		DP_LINK_ZLIB=shared \
		DP_LINK_JPEG=shared \
		DP_LINK_CRYPTO=foo \
		DP_LINK_CRYPTO_RIJNDAEL=shared \
		CFLAGS_CRYPTO="-DLINK_TO_CRYPTO -I$TERMUX_PKG_SRCDIR/source" \
		LIB_CRYPTO="-L$TERMUX_PKG_SRCDIR/source/d0_blind_id/.libs -ld0_blind_id -lgmp" \
		CFLAGS_EXTRA="$CPPFLAGS $CFLAGS" \
		EXTRALDFLAGS="$LDFLAGS" \
		SDLCONFIG_UNIXCFLAGS="$($PKG_CONFIG --cflags sdl2)" \
		SDLCONFIG_UNIXLIBS="$($PKG_CONFIG --libs sdl2)" \
		STRIP=: \
		sdl-release sv-release
}

termux_step_make_install() {
	install -Dm755 source/darkplaces/darkplaces-sdl "$TERMUX_PREFIX/bin/xonotic-sdl"
	install -Dm755 source/darkplaces/darkplaces-dedicated "$TERMUX_PREFIX/bin/xonotic-dedicated"
	install -Dm644 misc/logos/xonotic.desktop -t "$TERMUX_PREFIX/share/applications"

	local size
	for size in 16 22 24 32 48 64 128 256 512; do
		install -Dm644 "misc/logos/icons_png/xonotic_${size}.png" \
			"$TERMUX_PREFIX/share/icons/hicolor/${size}x${size}/apps/xonotic.png"
	done
	install -Dm644 misc/logos/xonotic_icon.svg "$TERMUX_PREFIX/share/icons/hicolor/scalable/apps/xonotic.svg"
	install -Dm644 misc/logos/xonotic_icon.svg "$TERMUX_PREFIX/share/pixmaps/xonotic.svg"
	install -Dm644 key_0.d0pk -t "$TERMUX_PREFIX/share/games/xonotic"
	install -Dm644 data/*.pk3 -t "$TERMUX_PREFIX/share/games/xonotic/data"
}
