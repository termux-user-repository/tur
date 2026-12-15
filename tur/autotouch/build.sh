TERMUX_PKG_HOMEPAGE=https://www.autotouch.ai
TERMUX_PKG_DESCRIPTION="Official CLI for the Autotouch AI REST API"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@nicolonic"
TERMUX_PKG_VERSION="0.2.0"
TERMUX_PKG_SRCURL=https://github.com/Autotouch-AI/autotouch-go/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=d718227d956c933a1a849d53585a96aaa8231030b8a0eb158f8f97acfd2dd876
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	termux_setup_golang

	go build -trimpath -ldflags="-s -w -X main.version=${TERMUX_PKG_VERSION}" -o autotouch ./cmd/autotouch
}

termux_step_make_install() {
	install -Dm700 autotouch -t "${TERMUX_PREFIX}/bin/"
}
