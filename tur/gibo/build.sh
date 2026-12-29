TERMUX_PKG_HOMEPAGE="https://github.com/simonwhitaker/gibo"
TERMUX_PKG_DESCRIPTION="Fast access to .gitignore boilerplates"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="Unlicense"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.0.23"
TERMUX_PKG_SRCURL="https://github.com/simonwhitaker/gibo/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a529ad07de46728eafe3aecf01612128bee23ec8a856ad6484e94a21c98dd9e8
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_golang

	go build -trimpath \
		-ldflags="-s -w -X github.com/simonwhitaker/gibo/cmd.version=${TERMUX_PKG_VERSION}" \
		-o gibo .
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" gibo

	# Completions come from a host build
	unset GOOS GOARCH CGO_LDFLAGS
	unset CC CXX CFLAGS CXXFLAGS LDFLAGS
	mkdir -p "$TERMUX_PREFIX/share/bash-completion/completions" \
		"$TERMUX_PREFIX/share/zsh/site-functions" \
		"$TERMUX_PREFIX/share/fish/vendor_completions.d"
	go run . completion bash > "$TERMUX_PREFIX/share/bash-completion/completions/gibo"
	go run . completion zsh > "$TERMUX_PREFIX/share/zsh/site-functions/_gibo"
	go run . completion fish > "$TERMUX_PREFIX/share/fish/vendor_completions.d/gibo.fish"
}
