TERMUX_PKG_HOMEPAGE="https://quakespasm.sourceforge.net/"
TERMUX_PKG_DESCRIPTION="A modern cross-platform Quake 1 engine based on FitzQuake"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.97.0"
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/project/quakespasm/Source/quakespasm-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9e1b38b91ca98b36951114361209dcfdea84dc9c8e5f9737113d33fe6f7fc284
TERMUX_PKG_DEPENDS="libflac, libmpg123, libogg, libvorbis, libxmp, opengl, opusfile, sdl2 | sdl2-compat"
TERMUX_PKG_RECOMMENDS="librequake"
TERMUX_PKG_BUILD_DEPENDS="libopus"
TERMUX_PKG_ANTI_BUILD_DEPENDS="sdl2-compat"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	make -C Quake -j "$TERMUX_PKG_MAKE_PROCESSES" \
		DO_USERDIRS=1 \
		USE_SDL2=1 \
		USE_CODEC_FLAC=1 \
		USE_CODEC_OPUS=1 \
		MP3LIB=mpg123 \
		USE_CODEC_XMP=1 \
		USE_CODEC_UMX=1 \
		STRIP=: \
		DFLAGS="$CPPFLAGS" \
		SDL_CFLAGS="$($PKG_CONFIG --cflags sdl2)" \
		SDL_LIBS="$($PKG_CONFIG --libs sdl2)"
	make -C Misc/qs_pak
}

termux_step_make_install() {
	install -Dm755 Quake/quakespasm "$TERMUX_PREFIX/bin/quakespasm"
	install -Dm644 Misc/qs_pak/quakespasm.pak "$TERMUX_PREFIX/share/games/quake/quakespasm.pak"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/quakespasm.desktop" \
		"$TERMUX_PREFIX/share/applications/quakespasm.desktop"
	install -Dm644 Misc/QuakeSpasm_512.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/quakespasm.png"
	install -Dm644 Misc/QuakeSpasm_512.png \
		"$TERMUX_PREFIX/share/pixmaps/quakespasm.png"
}
