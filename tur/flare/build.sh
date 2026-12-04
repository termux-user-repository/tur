TERMUX_PKG_HOMEPAGE="https://flarerpg.org/"
TERMUX_PKG_DESCRIPTION="Free Libre Action Roleplaying Engine and the Empyrean Campaign"
TERMUX_PKG_LICENSE="GPL-3.0, custom"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.15"
TERMUX_PKG_LICENSE_FILE="COPYING, flare-game-v${TERMUX_PKG_VERSION}/LICENSE.txt, flare-game-v${TERMUX_PKG_VERSION}/CREDITS.txt"
TERMUX_PKG_SRCURL=(
	"https://github.com/flareteam/flare-game/releases/download/v${TERMUX_PKG_VERSION}/flare-engine-v${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/flareteam/flare-game/releases/download/v${TERMUX_PKG_VERSION}/flare-game-v${TERMUX_PKG_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	fe298ea0aec8ebe94b4b86daa5e963911bdaaddc73335a7f5f840d0d8fca57b1
	247ce2a547f5015e9a8d56eb79fcd22241ee2b7461d50c1b0087f2583e02c503
)
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="flare-data, libc++, sdl2, sdl2-image, sdl2-mixer, sdl2-ttf"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DBINDIR=bin"

termux_step_post_make_install() {
	cp -r "$TERMUX_PKG_SRCDIR/flare-game-v${TERMUX_PKG_VERSION}/mods/"{fantasycore,empyrean_campaign,centered_statbars} \
		"$TERMUX_PREFIX/share/games/flare/mods/"
	install -Dm644 -t "$TERMUX_PREFIX/share/metainfo" \
		"$TERMUX_PKG_SRCDIR/flare-game-v${TERMUX_PKG_VERSION}/distribution/org.flarerpg.Flare.appdata.xml"
}
