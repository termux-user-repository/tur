TERMUX_PKG_HOMEPAGE="https://github.com/IntinteDAO/FretsOnFire-Songs-GuitarMaster"
TERMUX_PKG_DESCRIPTION="GuitarMaster song pack for Frets on Fire"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="1.01AfterTheFlames/LICENSE.md"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
_COMMIT=afc3f9520d5976bd526e2b48203faa974563337d
TERMUX_PKG_VERSION="2025.09.16"
TERMUX_PKG_SRCURL="https://github.com/IntinteDAO/FretsOnFire-Songs-GuitarMaster/archive/${_COMMIT}.tar.gz"
TERMUX_PKG_SHA256=053bcf025532de9a6ae0adcc47bdf2d96df304e4dea43b2c44a5e624807c3504
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
	mkdir -p "$TERMUX_PREFIX/share/fretsonfire/data/songs"
	cp -a ./* "$TERMUX_PREFIX/share/fretsonfire/data/songs/"
}
