TERMUX_PKG_HOMEPAGE="https://sourceforge.net/projects/searchandrescue/"
TERMUX_PKG_DESCRIPTION="Helicopter rescue flight simulator"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.7.0"
TERMUX_PKG_SRCURL=(
	"https://downloads.sourceforge.net/project/searchandrescue/Program/SearchAndRescue-${TERMUX_PKG_VERSION}.tar.gz"
	"https://downloads.sourceforge.net/project/searchandrescue/Data_Files/SearchAndRescue-data-${TERMUX_PKG_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	e49268d0f3ccb45a7a6bd7be788b8ead13e7bfe0aba3cd5849161588df84df14
	e4d628f04d73fb185968984003f21c9e829cedc2e48d96ecf7a80c8bc5431fbf
)
TERMUX_PKG_DEPENDS="glu, libice, libsm, libx11, libxext, libxmu, libxpm, libxxf86vm, opengl, sdl, sdl-mixer, searchandrescue-data"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology

termux_step_configure() { :; }

termux_step_make() {
	make -C sar -j "$TERMUX_PKG_MAKE_PROCESSES" \
		CC="$CC" CPP="$CXX" INC_DIRS="" LIB_DIRS="$LDFLAGS" \
		CFLAGS="$CPPFLAGS $CFLAGS -D__USE_BSD -DHAVE_SDL_MIXER -Wno-write-strings -DUSE_XSHM -DHAVE_MWMUTIL_H -DHAVE_LIBXPM -DHAVE_XF86_VIDMODE -DSAR_DEF_GLOBAL_DATA_DIR=\\\"$TERMUX_PREFIX/share/games/searchandrescue\\\" -DSAR_DEF_SAR_ICON_FILE=\\\"$TERMUX_PREFIX/share/pixmaps/SearchAndRescue.xpm\\\" $($PKG_CONFIG --cflags sdl SDL_mixer)" \
		LIBS="-lm $($PKG_CONFIG --libs sdl SDL_mixer) -lSM -lICE -lX11 -lXext -lXmu -lXpm -lXxf86vm -lGL -lGLU -lpthread"
}

termux_step_make_install() {
	install -Dm755 sar/SearchAndRescue "$TERMUX_PREFIX/bin/SearchAndRescue"
	install -Dm644 SearchAndRescue.desktop -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 SearchAndRescue.xpm -t "$TERMUX_PREFIX/share/pixmaps"
	mkdir -p "$TERMUX_PREFIX/share/man/man6" "$TERMUX_PREFIX/share/games/searchandrescue"
	bzcat sar/man/SearchAndRescue.6.bz2 > "$TERMUX_PREFIX/share/man/man6/SearchAndRescue.6"
	cp -r aircrafts automobiles control_panels human.ini images missions music music.ini objects scenery sounds textures textures.ini vessels weather.ini "$TERMUX_PREFIX/share/games/searchandrescue/"
}
