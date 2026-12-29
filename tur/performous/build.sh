TERMUX_PKG_HOMEPAGE="https://performous.org"
TERMUX_PKG_DESCRIPTION="Open-source karaoke, band, and dancing rhythm game"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0, Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE.md, ced/LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.3.1"
_CED_COMMIT="28f46c18c60b851773b0ff61f3ce416fb09adcf3"
TERMUX_PKG_SRCURL=(
	"https://github.com/performous/performous/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/performous/compact_enc_det/archive/${_CED_COMMIT}.tar.gz"
)
TERMUX_PKG_SHA256=(
	865c4d346e8ec81173de8ae3c283b54cb87f02ebb429578b924cf987c94d3737
	3a1dc470d476d45ed14737798bfa5f85432ac62c60191ba58230cbf0848544a4
)
TERMUX_PKG_DEPENDS="aubio, boost, ffmpeg, fftw, fmt, fontconfig, glib, libc++, libcairo, libepoxy, libglibmm-2.68, libicu, libjpeg-turbo, libpng, librsvg, libsigc++-3.0, libxml++-5.0, libxml2, pango, portaudio, portmidi, sdl2, zlib"
TERMUX_PKG_BUILD_DEPENDS="boost-headers, glm, nlohmann-json"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
-DENABLE_WEBSERVER=OFF
-DENABLE_WEBCAM=OFF
-DENABLE_MIDI=ON
-DSELF_BUILT_AUBIO=NEVER
-DSELF_BUILT_JSON=NEVER
"

termux_extract_src_archive() {
	mkdir -p "$TERMUX_PKG_SRCDIR/ced"
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[0]}")" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[1]}")" \
		-C "$TERMUX_PKG_SRCDIR/ced" --strip-components=1
}
