TERMUX_PKG_HOMEPAGE="https://ufoai.org/"
TERMUX_PKG_DESCRIPTION="Squad-based tactical strategy game"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2.5"
TERMUX_PKG_SRCURL=(
	"https://downloads.sourceforge.net/project/ufoai/UFO_AI%202.x/${TERMUX_PKG_VERSION}/ufoai-${TERMUX_PKG_VERSION}-source.tar.bz2"
	"https://downloads.sourceforge.net/project/ufoai/UFO_AI%202.x/${TERMUX_PKG_VERSION}/ufoai-${TERMUX_PKG_VERSION}-data.tar"
)
TERMUX_PKG_SHA256=(
	0c7cc3bc9efeb276f71cbe6ee8ff7c76f98d183de79f1a069fa63059cf182a8f
	5e706a424aff6a2ea30a4c798129d6304e897387eadf808528129b512b7dcdb0
)
TERMUX_PKG_DEPENDS="libc++, libcurl, libglvnd, libjpeg-turbo, libogg, libpng, libtheora, libvorbis, sdl2, sdl2-mixer, sdl2-ttf, ufoai-data, xvidcore, zlib"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	if compgen -G "*.pk3" > /dev/null; then
		mv *.pk3 base/
	fi
}

termux_step_configure() {
	CFLAGS+=" $CPPFLAGS"
	CXXFLAGS+=" $CPPFLAGS -std=gnu++14 -Wno-c++11-narrowing"
	./configure \
		--target-os=linux \
		--prefix="$TERMUX_PREFIX" \
		--datadir="$TERMUX_PREFIX/share/ufoai" \
		--localedir="$TERMUX_PREFIX/share/locale" \
		--enable-release \
		--enable-hardlinkedgame \
		--disable-execinfo \
		--disable-uforadiant \
		--disable-testall \
		--disable-ufo2map \
		--disable-ufomodel \
		--disable-ufoslicer \
		--disable-memory
}

termux_step_make() {
	make -j"$TERMUX_PKG_MAKE_PROCESSES" \
		TARGET_ARCH="$TERMUX_ARCH" \
		MUMBLE_LIBS="" \
		all lang
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" ufo ufoded
	install -Dm644 -t "$TERMUX_PREFIX/share/ufoai/base" base/*.pk3
	local dir
	for dir in base/i18n/*; do
		if [ -f "$dir/LC_MESSAGES/ufoai.mo" ]; then
			install -Dm644 "$dir/LC_MESSAGES/ufoai.mo" \
				"$TERMUX_PREFIX/share/locale/$(basename "$dir")/LC_MESSAGES/ufoai.mo"
		fi
	done
}
