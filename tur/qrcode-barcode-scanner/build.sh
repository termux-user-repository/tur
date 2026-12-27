TERMUX_PKG_HOMEPAGE=https://qrcode-ai.com/en-US/qr-code-scanner/cli
TERMUX_PKG_DESCRIPTION="Read QR codes, Data Matrix and barcodes from images on the command line (qrscan)"
TERMUX_PKG_LICENSE="MIT, Apache-2.0, ISC"
TERMUX_PKG_LICENSE_FILE="LICENSE, LICENSING.md, crates/qrcode-ai-scanner/LICENSE-APACHE-2.0, crates/qrcode-ai-scanner/THIRD-PARTY.md, crates/qrcode-ai-gs1/third_party/gs1-syntax-dictionary/NOTICE"
TERMUX_PKG_MAINTAINER="@ThibautMelen"
TERMUX_PKG_VERSION="0.15.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/qrcode-ai-com/qrcode-barcode-scanner-rust/releases/download/v${TERMUX_PKG_VERSION}/qrcode-barcode-scanner-cli-${TERMUX_PKG_VERSION}-source.tar.gz"
TERMUX_PKG_SHA256=ce877c009b615fb3c29c62d3e69746af91277f1bfb684edf3ee710b3df3e1655
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_pkg_auto_update() {
	local api="https://api.github.com/repos/qrcode-ai-com/qrcode-barcode-scanner-rust"
	local -a curl_opts=(-fsSL -H "Accept: application/vnd.github+json")
	if [[ -n "${GITHUB_TOKEN:-}" ]]; then
		curl_opts+=(-H "Authorization: token ${GITHUB_TOKEN}")
	fi

	local latest_version
	latest_version="$(
		curl "${curl_opts[@]}" "${api}/git/matching-refs/tags/v" | jq -r '.[].ref' |
			sed 's|^refs/tags/||' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sed 's/^v//' |
			sort -V | tail -n1
	)" || latest_version=""
	if [[ -z "${latest_version}" ]]; then
		echo "WARN: Unable to get the vX.Y.Z tags from upstream. Try again later." >&2
		return
	fi

	local source_archive="qrcode-barcode-scanner-cli-${latest_version}-source.tar.gz"
	local has_source
	has_source="$(
		curl "${curl_opts[@]}" "${api}/releases/tags/v${latest_version}" |
			jq -r --arg name "${source_archive}" 'any(.assets[]?; .name == $name)'
	)" || has_source=false
	if [[ "${has_source}" != true ]]; then
		echo "WARN: Release v${latest_version} has no ${source_archive} yet. Try again later." >&2
		return
	fi

	termux_pkg_upgrade_version "${latest_version}"
}

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--locked \
		-p qrcode-barcode-scanner-cli
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/qrscan" \
		"${TERMUX_PREFIX}/bin/qrscan"
}
