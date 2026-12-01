TERMUX_PKG_HOMEPAGE=https://github.com/fifengine/fifengine
TERMUX_PKG_DESCRIPTION="FIFE - Flexible Isometric Free Engine, an isometric game engine with Python bindings"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_LICENSE_FILE="LICENSE.md"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.4.3"
TERMUX_PKG_SRCURL=https://github.com/fifengine/fifengine/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=a2a9f9fe10673462ac1660b62c313116632c9b030f66b98cc7e5d51d92d28543
TERMUX_PKG_DEPENDS="boost, fifechan, glew, libogg, libpng, libtinyxml, libvorbis, openal-soft, opengl, python, sdl2, sdl2-image, sdl2-ttf, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
-DPython3_INCLUDE_DIR=$TERMUX_PREFIX/include/python$TERMUX_PYTHON_VERSION
-DPython3_LIBRARY=$TERMUX_PREFIX/lib/libpython$TERMUX_PYTHON_VERSION.so
-DPYTHON_SITE_PACKAGES=lib/python$TERMUX_PYTHON_VERSION/site-packages
-DPYTHON_VERSION_MAJOR=3
"
