TERMUX_PKG_HOMEPAGE=https://github.com/Irithell/sonik
TERMUX_PKG_DESCRIPTION="Chromaprint acoustic fingerprinting and PCM signal extraction CLI and stdio worker"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@Irithell"
TERMUX_PKG_VERSION="0.2.4"
TERMUX_PKG_SRCURL="https://github.com/Irithell/sonik/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ccfd358e62381f0fac9bb17079894037bde7e5241d333a274bb9168f5ad34a0d
TERMUX_PKG_DEPENDS="chromaprint, ffmpeg"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_golang
}

termux_step_make() {
	go build -trimpath \
		-ldflags="-s -w -X main.version=v${TERMUX_PKG_VERSION} -X main.updateMode=managed -X main.packageManager=termux" \
		-o sonik ./cmd/sonik
}

termux_step_make_install() {
	install -Dm700 sonik "$TERMUX_PREFIX/bin/sonik"
}
