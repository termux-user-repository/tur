TERMUX_PKG_HOMEPAGE="https://vinegarhq.org/"
TERMUX_PKG_DESCRIPTION="An open-source, configurable, fast bootstrapper for running Roblox Studio"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="1.9.4"
TERMUX_PKG_SRCURL="https://github.com/vinegarhq/vinegar/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=4e0b6d102f2ae49eed61f5735e719eb35ffecf0abb08f710dcbc14eb337f316f
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, graphene, gtk4, hicolor-icon-theme, libadwaita, libc++, libcairo, pango, vulkan-loader"
TERMUX_PKG_BUILD_DEPENDS="gettext, vulkan-headers"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true
# purego (used by puregotk) only supports arm64, amd64, and loong64.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"

termux_step_pre_configure() {
	termux_setup_golang
}

termux_step_make() {
	glib-compile-resources --sourcedir=data \
		--target=internal/gutil/vinegar.gresource \
		data/vinegar.gresource.xml

	# go-gettext does not support GOOS=android and panics in i18n.Local() when
	# its C function pointers fail to initialize. Stub it to pass through strings.
	mkdir -p third_party/go-gettext/pkg/i18n
	cat > third_party/go-gettext/go.mod <<-EOF
		module github.com/pojntfx/go-gettext

		go 1.21
	EOF
	cat > third_party/go-gettext/pkg/i18n/gettext.go <<-EOF
		package i18n

		import "log/slog"

		func InitI18n(domain, dir string, logger *slog.Logger) error { return nil }
		func BindI18n(domain, dir string, logger *slog.Logger) error { return nil }
		func Local(input string) string                              { return input }
		func LocalDomain(domain, input string) string                { return input }

		var (
			L  = Local
			LD = LocalDomain
		)
	EOF
	go mod edit -replace=github.com/pojntfx/go-gettext=./third_party/go-gettext

	go build \
		-ldflags="-s -w -X main.LocaleDir=\"${TERMUX_PREFIX}/share/locale\"" \
		-o vinegar ./cmd/vinegar

	"$CXX" $CPPFLAGS $CXXFLAGS $LDFLAGS -shared -fPIC \
		-I"${TERMUX_PREFIX}/include" \
		layer/vinegar_layer.cpp \
		-o layer/libVkLayer_VINEGAR_VinegarLayer.so
}

termux_step_make_install() {
	local id="org.vinegarhq.Vinegar"

	install -Dm755 vinegar "${TERMUX_PREFIX}/libexec/vinegar"

	# puregotk does not have an android library search path and Termux ships
	# unversioned libadwaita-1.so / libgraphene-1.0.so.
	cat > "${TERMUX_PREFIX}/bin/vinegar" <<-EOF
		#!${TERMUX_PREFIX}/bin/sh
		export PUREGOTK_LIB_FOLDER="\${PUREGOTK_LIB_FOLDER:-${TERMUX_PREFIX}/lib}"
		export PUREGOTK_ADW_PATH="\${PUREGOTK_ADW_PATH:-${TERMUX_PREFIX}/lib/libadwaita-1.so}"
		export PUREGOTK_GRAPHENE_PATH="\${PUREGOTK_GRAPHENE_PATH:-${TERMUX_PREFIX}/lib/libgraphene-1.0.so}"
		exec "${TERMUX_PREFIX}/libexec/vinegar" "\$@"
	EOF
	chmod 755 "${TERMUX_PREFIX}/bin/vinegar"

	install -Dm644 "data/${id}.metainfo.xml" -t "${TERMUX_PREFIX}/share/metainfo"
	install -Dm644 "data/${id}.desktop" -t "${TERMUX_PREFIX}/share/applications"
	install -Dm644 "data/${id}-studio.xml" -t "${TERMUX_PREFIX}/share/mime/packages"
	install -Dm644 data/icons/vinegar.svg "${TERMUX_PREFIX}/share/icons/hicolor/scalable/apps/${id}.svg"
	install -Dm644 data/icons/roblox-studio.svg "${TERMUX_PREFIX}/share/icons/hicolor/scalable/apps/${id}.studio.svg"
	install -Dm644 layer/libVkLayer_VINEGAR_VinegarLayer.so -t "${TERMUX_PREFIX}/lib"
	install -Dm644 layer/VkLayer_VINEGAR_VinegarLayer.json -t "${TERMUX_PREFIX}/share/vulkan/explicit_layer.d"

	local po lang
	for po in data/po/*.po; do
		[ -f "$po" ] || continue
		lang="$(basename "$po" .po)"
		install -d "${TERMUX_PREFIX}/share/locale/${lang}/LC_MESSAGES"
		msgfmt "$po" -o "${TERMUX_PREFIX}/share/locale/${lang}/LC_MESSAGES/vinegar.mo"
	done
}
