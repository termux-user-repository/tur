TERMUX_PKG_HOMEPAGE=https://mattdm.org/icebreaker/
TERMUX_PKG_DESCRIPTION="Action-puzzle game in which you capture penguins by cutting pieces out of the ice floe"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2.2.0"
TERMUX_PKG_SRCURL=https://github.com/mattdm/icebreaker/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=7dbebf1ed51dddffa5206fb7b4c6b1a98042d88665fafc5ccd134452a756719c
TERMUX_PKG_DEPENDS="sdl, sdl-mixer"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_MAKE_ARGS="prefix=$TERMUX_PREFIX"

termux_step_pre_configure() {
	# sdl-config is not on PATH inside the build container; point at the sysroot copy.
	export SDLCONFIG="$TERMUX_PREFIX/bin/sdl-config"
}

termux_step_post_make_install() {
	# Upstream ships these in the source tree but does not install them.
	install -Dm644 "$TERMUX_PKG_SRCDIR/icebreaker.desktop" \
		"$TERMUX_PREFIX/share/applications/icebreaker.desktop"
}
