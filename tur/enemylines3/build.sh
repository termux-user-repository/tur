# Upstream homepage (http://proj.phk.at/el/3) redirects to a dead domain.
TERMUX_PKG_HOMEPAGE=https://tracker.debian.org/pkg/enemylines3
TERMUX_PKG_DESCRIPTION="Semi-abstract first person 3d-shooter game"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="Fervi <lordfervi@protonmail.com>"
TERMUX_PKG_VERSION=1.25
TERMUX_PKG_SRCURL=https://deb.debian.org/debian/pool/main/e/enemylines3/enemylines3_${TERMUX_PKG_VERSION}.orig.tar.gz
TERMUX_PKG_SHA256=af415890b6420a0289fcb10f606a5cc5e20d722c5cafdba171c281b3c0d6d8a7
TERMUX_PKG_DEPENDS="glu, libc++, libcurl, opengl, sdl, sdl-mixer, sdl-ttf"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	export SDL_CONFIG="$TERMUX_PREFIX/bin/sdl-config"
}

termux_step_make_install() {
	install -Dm700 enemylines3 "$TERMUX_PREFIX/bin/enemylines3"
	install -dm700 "$TERMUX_PREFIX/share/enemylines3"
	install -m600 data/* "$TERMUX_PREFIX/share/enemylines3/"
	install -Dm600 "$TERMUX_PKG_BUILDER_DIR/enemylines3.desktop" \
		"$TERMUX_PREFIX/share/applications/enemylines3.desktop"
	# Icon: conversion of Debian's enemylines3.xpm (game is GPL-2.0).
	install -Dm600 "$TERMUX_PKG_BUILDER_DIR/enemylines3.png" \
		"$TERMUX_PREFIX/share/pixmaps/enemylines3.png"
}
