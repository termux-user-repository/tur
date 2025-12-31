TERMUX_PKG_HOMEPAGE=https://www.flightgear.org/
TERMUX_PKG_DESCRIPTION="SimGear - simulation libraries for FlightGear"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="2024.1.8"
TERMUX_PKG_SRCURL=https://gitlab.com/flightgear/simgear/-/archive/${TERMUX_PKG_VERSION}/simgear-${TERMUX_PKG_VERSION}.tar.bz2
TERMUX_PKG_SHA256=d8dafbe6986bc7e6eed5dad15e920cea21bde4904af9320fad5a0d8af798c6af
TERMUX_PKG_DEPENDS="boost, mesa, openal-soft, openscenegraph, libcurl, c-ares"
TERMUX_PKG_BUILD_DEPENDS="libglvnd-dev, mesa-dev"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	export CPPFLAGS+=" -DXML_POOR_ENTROPY -D_LIBCPP_HAS_NO_COND_CLOCKWAIT"
	export CFLAGS+=" $CPPFLAGS"
	export CXXFLAGS+=" $CPPFLAGS"

	export LDFLAGS+=" -Wl,--no-as-needed,-lOpenSLES,--as-needed"
}
