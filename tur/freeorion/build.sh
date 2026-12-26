TERMUX_PKG_HOMEPAGE="https://www.freeorion.org/"
TERMUX_PKG_DESCRIPTION="Turn-based space empire and galactic conquest (4X) computer game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, custom"
TERMUX_PKG_LICENSE_FILE="default/COPYING"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.5.1.2"
TERMUX_PKG_SRCURL="https://github.com/freeorion/freeorion/releases/download/v${TERMUX_PKG_VERSION}/FreeOrion-v${TERMUX_PKG_VERSION}_Source.tar.gz"
TERMUX_PKG_SHA256=fe6c2577cd2a6a9f88bfe8a69f4c6efa204a85111cb7675d61a1a6d341fdda65
TERMUX_PKG_DEPENDS="boost, freeorion-data, freetype, glew, libc++, libogg, libpng, libvorbis, openal-soft, opengl, python, sdl2, zlib"
TERMUX_PKG_BUILD_DEPENDS="boost-headers"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DOpenGL_GL_PREFERENCE=GLVND"

termux_step_pre_configure() {
	termux_setup_python_pip
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DPython3_EXECUTABLE=$(command -v cross-python)"
	CPPFLAGS+=" -DBOOST_ALL_DYN_LINK"
	LDFLAGS+=" -Wl,-rpath=$TERMUX_PREFIX/lib/freeorion"
}
