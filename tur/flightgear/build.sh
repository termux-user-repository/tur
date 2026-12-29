TERMUX_PKG_HOMEPAGE=https://www.flightgear.org
TERMUX_PKG_DESCRIPTION="Free open-source flight simulator"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION=2024.1.8
TERMUX_PKG_SRCURL=https://gitlab.com/flightgear/flightgear/-/archive/${TERMUX_PKG_VERSION}/flightgear-${TERMUX_PKG_VERSION}.tar.bz2
TERMUX_PKG_SHA256=1d9bd96ac413fb1c72628ec74fdcbe5115d331168fda7e78500a1847d1554988
TERMUX_PKG_DEPENDS="boost, mesa, openscenegraph, plib, simgear, libandroid-execinfo, openal-soft, qt6-qtbase, qt6-qtdeclarative, qt6-qtsvg"
TERMUX_PKG_BUILD_IN_SRC=true

TERMUX_PKG_EXTRA_CONFIGURE_ARGS='
-DCHECK_FOR_QT6=ON
-DCMAKE_SYSTEM_NAME=Linux
-DCROSS_COMPILING=ON
-DWITH_FGPANEL=ON
-DSYSTEM_SQLITE=ON
'

termux_step_pre_configure() {
	export LDFLAGS+=" -landroid-execinfo"
}
