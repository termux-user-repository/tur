TERMUX_PKG_HOMEPAGE="http://cubeengine.com/"
TERMUX_PKG_DESCRIPTION="3D first-person shooter game engine with BananaBread demo data"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="ZLIB, custom"
TERMUX_PKG_LICENSE_FILE="readme_source.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
_DATA_VERSION="1.3"
TERMUX_PKG_VERSION="0.0.20201229"
TERMUX_PKG_SRCURL=(
	"https://deb.debian.org/debian/pool/main/c/cube2/cube2_${TERMUX_PKG_VERSION}+dfsg.orig.tar.xz"
	"https://gitlab.com/cube2-data/cube2-data/-/archive/${_DATA_VERSION}/cube2-data-${_DATA_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	700db8806b9af5901efdf0e28a31ed9cae816e7296da1b0e3871310c625721cb
	d4352ef2b947c62f6beba821b9386c1e6eacf86b24924deb5bba12d45b73d86a
)
TERMUX_PKG_DEPENDS="cube2-data, libc++, libenet, libx11, opengl, sdl2 | sdl2-compat, sdl2-image, sdl2-mixer, zlib"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	make -j"$TERMUX_PKG_MAKE_PROCESSES" \
		CXX="$CXX" \
		CXXFLAGS="$CPPFLAGS $CXXFLAGS" \
		LDFLAGS="$LDFLAGS" \
		client server
}

termux_step_make_install() {
	install -Dm755 sauer_client "$TERMUX_PREFIX/libexec/cube2_client"
	install -Dm755 sauer_server "$TERMUX_PREFIX/bin/cube2_server"
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/cube2" -t "$TERMUX_PREFIX/bin"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/cube2.desktop" -t "$TERMUX_PREFIX/share/applications"

	local datadir="cube2-data-${_DATA_VERSION}"
	mkdir -p "$TERMUX_PREFIX/share/cube2"
	cp -a "$datadir/data" "$datadir/packages" "$TERMUX_PREFIX/share/cube2/"
	install -Dm644 "$datadir/data/background_decal.png" "$TERMUX_PREFIX/share/pixmaps/cube2.png"
}
