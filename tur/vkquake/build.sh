TERMUX_PKG_HOMEPAGE="https://github.com/Novum/vkQuake"
TERMUX_PKG_DESCRIPTION="Vulkan Quake port based on QuakeSpasm"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.37.0"
TERMUX_PKG_SRCURL="https://github.com/Novum/vkQuake/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=955a7777ee9456973b1f3ea278d9f3b34538c788dc5938e42a734fad2e2d761a
TERMUX_PKG_DEPENDS="libandroid-execinfo, libflac, libmpg123, libogg, libopus, libvorbis, opusfile, sdl3, vulkan-loader"
TERMUX_PKG_RECOMMENDS="librequake"
TERMUX_PKG_BUILD_DEPENDS="vulkan-headers, vulkan-loader-generic"
TERMUX_PKG_ANTI_BUILD_DEPENDS="vulkan-loader"
TERMUX_PKG_GROUPS="games"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dwerror=false
-Duse_sdl3=enabled
-Ddo_userdirs=enabled
-Duse_codec_mp3=enabled
-Duse_codec_flac=enabled
-Duse_codec_vorbis=enabled
-Duse_codec_opus=enabled
"

termux_step_pre_configure() {
	LDFLAGS+=" -landroid-execinfo"
}

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_BUILDDIR/vkquake" "$TERMUX_PREFIX/bin/vkquake"
	install -Dm644 "$TERMUX_PKG_BUILDER_DIR/vkquake.desktop" \
		"$TERMUX_PREFIX/share/applications/vkquake.desktop"
	install -Dm644 "$TERMUX_PKG_SRCDIR/Misc/vkQuake_256.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/256x256/apps/vkquake.png"
	install -Dm644 "$TERMUX_PKG_SRCDIR/Misc/vkQuake_512.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/vkquake.png"
	install -Dm644 "$TERMUX_PKG_SRCDIR/Misc/vkQuake_512.png" \
		"$TERMUX_PREFIX/share/pixmaps/vkquake.png"
}
