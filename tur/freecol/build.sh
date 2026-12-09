TERMUX_PKG_HOMEPAGE="https://www.freecol.org/"
TERMUX_PKG_DESCRIPTION="Turn-based strategy game based on Sid Meier's Colonization"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@IntinteDAO"
TERMUX_PKG_VERSION="1.2.0"
TERMUX_PKG_SRCURL="https://github.com/FreeCol/freecol/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=21f5c0cddb885dc24756b4fb93728d53c4b20eb12fcad98757a66ec35b78710f
TERMUX_PKG_DEPENDS="openjdk-21, openjdk-21-x"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	mkdir -p build
	javac -cp "jars/*" -d build --release 11 $(find src -name '*.java')
	jar cfe FreeCol.jar net.sf.freecol.FreeCol -C build .
}

termux_step_make_install() {
	install -Dm644 FreeCol.jar "$TERMUX_PREFIX/share/freecol/FreeCol.jar"
	cp -a jars data "$TERMUX_PREFIX/share/freecol/"

	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/freecol" -t "$TERMUX_PREFIX/bin"

	install -Dm644 packaging/common/freecol.desktop -t "$TERMUX_PREFIX/share/applications"
	install -Dm644 packaging/common/freecol.svg -t "$TERMUX_PREFIX/share/icons/hicolor/scalable/apps"
	install -Dm644 packaging/common/freecol.xpm -t "$TERMUX_PREFIX/share/pixmaps"
	install -Dm644 packaging/common/freecol.appdata.xml -t "$TERMUX_PREFIX/share/metainfo"
}
