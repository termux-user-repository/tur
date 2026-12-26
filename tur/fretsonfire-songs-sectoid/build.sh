TERMUX_PKG_HOMEPAGE="https://packages.debian.org/source/stable/fretsonfire-songs-sectoid"
TERMUX_PKG_DESCRIPTION="Sectoid's song pack for Frets on Fire"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="Escape from chaosland/License.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1"
TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/f/fretsonfire-songs-sectoid/fretsonfire-songs-sectoid_${TERMUX_PKG_VERSION}.dfsg.orig.tar.gz"
TERMUX_PKG_SHA256=9022f68edeab22a602cb22de02bd1fba0cacdff940ea7a9977f32a1a7e5e43c7
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	mkdir -p "$TERMUX_PREFIX/share/fretsonfire/data/songs"
	cp -a ./* "$TERMUX_PREFIX/share/fretsonfire/data/songs/"
}
