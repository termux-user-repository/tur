TERMUX_PKG_HOMEPAGE="https://naev.org/"
TERMUX_PKG_DESCRIPTION="2D space trading and combat game"
TERMUX_PKG_LICENSE="GPL-3.0, custom"
TERMUX_PKG_LICENSE_FILE="gpl.txt, LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="0.13.5"
TERMUX_PKG_SRCURL="https://codeberg.org/naev/naev/releases/download/v${TERMUX_PKG_VERSION}/naev-${TERMUX_PKG_VERSION}-source.tar.xz"
TERMUX_PKG_SHA256=5949876562d3855c49ace33762689629fcb59aee33c63c0ad8700920f7841a20
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="cmark, freetype, glpk, libc++, libdav1d, libenet, libogg, libopenblas, libopus, libvorbis, libxml2, luajit, naev-data, openal-soft, pcre2, sdl3, suitesparse"
TERMUX_PKG_GROUPS="games"
# Upstream transmutes 64-bit thunderdome::Index to *const c_void
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Ddocs_c=disabled
-Ddocs_lua=disabled
-Ddocs_lore=disabled
-Dforce_fallback_for=libunibreak
-Dphysfs:default_library=static
"
TERMUX_PKG_RM_AFTER_INSTALL="include/ lib/"

termux_step_pre_configure() {
	local _CFLAGS="$CFLAGS"
	termux_setup_rust
	export CFLAGS="$_CFLAGS"
	termux_setup_meson

	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot"
	cargo install --force --locked bindgen-cli
	$TERMUX_MESON subprojects download physfs libunibreak
	patch -p1 -d subprojects/physfs-release-3.2.0 \
		< "$TERMUX_PKG_BUILDER_DIR/physfs-termux-unix.patch.diff"
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -Dtarget_triplet=$CARGO_TARGET_NAME"
}
