TERMUX_PKG_HOMEPAGE="https://github.com/IntinteDAO/fofix-AI"
TERMUX_PKG_DESCRIPTION="Frets on Fire X: rhythm game fork with Python 3 support"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later, custom"
TERMUX_PKG_LICENSE_FILE="COPYING"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
_COMMIT=22a10fb97e7480b5dc89ebec8b80b9ed65b9f110
TERMUX_PKG_VERSION="4.0.0-git20261210"
TERMUX_PKG_SRCURL=(
	"https://github.com/IntinteDAO/fofix-AI/archive/${_COMMIT}.tar.gz"
	"https://files.pythonhosted.org/packages/7a/9c/2a9d328f01c8ba28f6ec349dd484758774d89b7b41366991bf3444982fce/mixstream-1.1.0.tar.gz"
	"https://files.pythonhosted.org/packages/3a/e3/2a1146c44128c8e58b0be3bfa212ee93f379e7a3fde61865c57c1fe0e770/Cerealizer-0.8.4.tar.gz"
	"https://files.pythonhosted.org/packages/94/e7/b2c673351809dca68a0e064b6af791aa332cf192da575fd474ed7d6f16a2/six-1.17.0.tar.gz"
	"https://files.pythonhosted.org/packages/5a/8d/52a5364a17eb96129962cae8d3ee7658775e085ad0ba38388684ad5944e9/pycollada-0.9.3.tar.gz"
	"https://files.pythonhosted.org/packages/66/c0/0c8b6ad9f17a802ee498c46e004a0eb49bc148f2fd230864601a86dcf6db/python-dateutil-2.9.0.post0.tar.gz"
)
TERMUX_PKG_SHA256=(
	0a57330b9a54fa9f80be5577e07a471a0b88c3ab6afd2737a7f3ff51f57d98a4
	1498d447284ae8111a4ba9c001550c74a4639c6c390a60bac8df022fb0d746e7
	8ad33be5038f0987646be093d387e9976937cf2f1016884a05f9fa7cac1fb52e
	ff70335d468e7eb6ec65b95b99d3a2836546063f63acc5171de367e834932a81
	c34d6dcf0fe2eba5896f71c96d37a1c0fe1a61f08440fa0cfcec3dc2895d3302
	37dd54208da7e1cd875388217d5e00ebd4179249f90fb72437e91a35459a0ad3
)
TERMUX_PKG_DEPENDS="glib, libc++, libsoundtouch, libvorbis, python, python-numpy, python-opengl, python-pillow, python-pygame, sdl2, sdl2-mixer"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="'Cython>=3.0'"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	local mixdir="mixstream-1.1.0/mixstream"
	python3 -m cython -3 "$mixdir/_MixStream.pyx" -o "$mixdir/_MixStream.c"

	local py_inc="-I$TERMUX_PREFIX/include/python$TERMUX_PYTHON_VERSION"
	local pkg_cflags pkg_libs
	pkg_cflags=$(pkg-config --cflags glib-2.0 gthread-2.0 soundtouch vorbisfile SDL2_mixer sdl2)
	pkg_libs=$(pkg-config --libs glib-2.0 gthread-2.0 soundtouch vorbisfile SDL2_mixer sdl2)

	$CC $CFLAGS $CPPFLAGS -fPIC $py_inc $pkg_cflags -I"$mixdir" -c "$mixdir/_MixStream.c" -o "$mixdir/_MixStream.o"
	$CC $CFLAGS $CPPFLAGS -fPIC $pkg_cflags -I"$mixdir" -c "$mixdir/MixStream.c" -o "$mixdir/MixStream.o"
	$CC $CFLAGS $CPPFLAGS -fPIC $pkg_cflags -I"$mixdir" -c "$mixdir/vorbis.c" -o "$mixdir/vorbis.o"
	$CXX $CXXFLAGS $CPPFLAGS -fPIC $pkg_cflags -I"$mixdir" -c "$mixdir/soundtouch-c.cpp" -o "$mixdir/soundtouch-c.o"
	$CXX $LDFLAGS -shared "$mixdir"/*.o -lpython"$TERMUX_PYTHON_VERSION" $pkg_libs -o "$mixdir/_MixStream.so"

	local po
	mkdir -p data/translations
	for po in data/po/*.po; do
		msgfmt -c -o "data/translations/$(basename "${po%.po}").mo" "$po"
	done
}

termux_step_make_install() {
	local dest="$TERMUX_PREFIX/share/fofix"
	mkdir -p "$dest/cerealizer" "$dest/mixstream"

	cp -a FoFiX.py fofix data six-1.17.0/six.py pycollada-0.9.3/collada python-dateutil-2.9.0.post0/src/dateutil "$dest/"
	cp -a Cerealizer-0.8.4/{__init__,datetime_handler}.{py,py3} "$dest/cerealizer/"
	cp -a mixstream-1.1.0/mixstream/{__init__.py,_MixStream.so} "$dest/mixstream/"

	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/fofix" -t "$TERMUX_PREFIX/bin"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/fofix.desktop" -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 data/fofix_icon.png "$TERMUX_PREFIX/share/pixmaps/fofix.png"
}
