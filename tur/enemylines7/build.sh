# Upstream homepage (http://proj.phk.at/el/7) redirects to a dead domain.
TERMUX_PKG_HOMEPAGE=https://tracker.debian.org/pkg/enemylines7
TERMUX_PKG_DESCRIPTION="Semi-abstract first person 3d-shooter game"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=0.6
TERMUX_PKG_SRCURL=https://deb.debian.org/debian/pool/main/e/enemylines7/enemylines7_${TERMUX_PKG_VERSION}.orig.tar.gz
TERMUX_PKG_SHA256=97e9c0e33826baef3e06983a0e11b896bfa32cb3ddae6191ac1df83b7ce238c9
TERMUX_PKG_DEPENDS="glu, libc++, opengl, sdl, sdl-image, sdl-mixer"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	install -Dm700 enemylines7 "$TERMUX_PREFIX/bin/enemylines7"
	install -Dm600 -t "$TERMUX_PREFIX/share/enemylines7" data/*
	install -Dm600 -t "$TERMUX_PREFIX/share/applications" "$TERMUX_PKG_BUILDER_DIR/enemylines7.desktop"
	# Icon: conversion of Debian's enemylines7.xpm (game is GPL-2.0).
	install -Dm600 -t "$TERMUX_PREFIX/share/pixmaps" "$TERMUX_PKG_BUILDER_DIR/enemylines7.png"
}
