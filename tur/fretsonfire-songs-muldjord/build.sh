TERMUX_PKG_HOMEPAGE="https://packages.debian.org/source/stable/fretsonfire-songs-muldjord"
TERMUX_PKG_DESCRIPTION="Muldjord's song pack for Frets on Fire"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="armygeddon/license.txt"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2"
TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/f/fretsonfire-songs-muldjord/fretsonfire-songs-muldjord_${TERMUX_PKG_VERSION}.dfsg.orig.tar.gz"
TERMUX_PKG_SHA256=321c0f674d8d0d17981416eb46e030ef82b9420ac405febae753e66ed35468c7
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	mkdir -p "$TERMUX_PREFIX/share/fretsonfire/data/songs"
	cp -a ./* "$TERMUX_PREFIX/share/fretsonfire/data/songs/"
}
