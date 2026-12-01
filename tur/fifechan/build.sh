TERMUX_PKG_HOMEPAGE=https://github.com/fifengine/fifechan
TERMUX_PKG_DESCRIPTION="FifeGUI (fifechan) - C++ GUI library designed for games, used by the FIFE engine"
TERMUX_PKG_LICENSE="LGPL-2.1-or-later"
TERMUX_PKG_LICENSE_FILE="LICENSE.md"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.1.5"
TERMUX_PKG_SRCURL=https://github.com/fifengine/fifechan/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=29be5ff4b379e2fc4f88ef7d8bc172342130dd3e77a3061f64c8a75efe4eba73
TERMUX_PKG_DEPENDS="opengl, sdl2, sdl2-image"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
