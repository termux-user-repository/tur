TERMUX_PKG_HOMEPAGE="https://github.com/ketansingrole/KChess"
TERMUX_PKG_DESCRIPTION="Chess app with Stockfish analysis, Lichess play and puzzles"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Games"
TERMUX_PKG_LICENSE="GPL-3.0-or-later"
TERMUX_PKG_LICENSE_FILE="LICENSE, THIRD_PARTY_NOTICES.md"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2026.12.2"
TERMUX_PKG_SRCURL="https://github.com/ketansingrole/KChess/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=953d2e833d3974b6daf894cc59e09a691e97530443fce35450ee09dfcb873c33
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="alsa-lib, alsa-plugins, fontconfig, freetype, libc++, libwayland, libx11, libxcb, libxkbcommon, pulseaudio, stockfish, vulkan-loader, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Variant engine, pinned by upstream in tooling/xtask/src/pinned.rs.
_FAIRY_COMMIT=4779441312a5ddfbee5e340ce46a6b95d23cd421
_FAIRY_SHA256=82cdabd255275fb8b948d92052cf200980d415ddb5ce8a1fade16c510f93ca3a
_KCHESS_PATCHED_CRATES="ash calloop cosmic-text cpal fontdb-0.23.0 freetype-sys gpui-base gpui-kit gpui_platform gpui_renderer_wgpu keyring khronos-egl rustls-platform-verifier wayland-cursor wgpu wgpu-core wgpu-hal x11rb-protocol zed-font-kit-0.3.0"

termux_pkg_auto_update() {
	local tag latest_version
	tag="$(termux_github_api_get_tag)"
	latest_version="${tag#v}"

	if termux_pkg_is_update_needed "${TERMUX_PKG_VERSION#*:}" "$latest_version" &&
		[[ "$BUILD_PACKAGES" != "false" && -z "${TERMUX_PKG_UPGRADE_VERSION_DRY_RUN:-}" ]]; then
		# Take the Fairy-Stockfish pin from the new release.
		local pin commit sha256
		pin="$(curl -fsSL "https://raw.githubusercontent.com/ketansingrole/KChess/$tag/tooling/xtask/src/pinned.rs" |
			sed -n '/const FAIRY_STOCKFISH: Pin/,/};/p')"
		commit="$(sed -nE 's/.*version: "([0-9a-f]{40})".*/\1/p' <<< "$pin")"
		sha256="$(sed -nE 's/.*sha256: "([0-9a-f]{64})".*/\1/p' <<< "$pin")"
		[[ -n "$commit" && -n "$sha256" ]] || termux_error_exit "Fairy-Stockfish pin not found in $tag"
		sed -i -e "s/^_FAIRY_COMMIT=.*/_FAIRY_COMMIT=$commit/" \
			-e "s/^_FAIRY_SHA256=.*/_FAIRY_SHA256=$sha256/" "$TERMUX_PKG_BUILDER_DIR/build.sh"
	fi

	termux_pkg_upgrade_version "$latest_version"
}

termux_step_post_get_source() {
	rm -f rust-toolchain.toml
	grep -q "$_FAIRY_COMMIT" tooling/xtask/src/pinned.rs ||
		termux_error_exit "Fairy-Stockfish pin changed, update _FAIRY_COMMIT"

	local fairy="$TERMUX_PKG_CACHEDIR/fairy-stockfish-$_FAIRY_COMMIT.tar.gz"
	termux_download "https://github.com/fairy-stockfish/Fairy-Stockfish/archive/$_FAIRY_COMMIT.tar.gz" \
		"$fairy" "$_FAIRY_SHA256"
	mkdir -p fairy-stockfish
	tar -xzf "$fairy" -C fairy-stockfish --strip-components=1

	# Treat Android as Linux; \1 keeps escaped quotes.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml apps crates vendor | xargs -r sed -i -E \
		-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
		-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
}

termux_step_pre_configure() {
	termux_setup_rust

	# Fat LTO may exhaust the CI runner's memory on the arm build.
	if [[ "$TERMUX_ARCH" == "arm" ]]; then
		export CARGO_PROFILE_RELEASE_LTO=thin
	fi

	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	cargo vendor --locked vendor-termux > /dev/null

	local crate keep=""
	for crate in $_KCHESS_PATCHED_CRATES; do
		[[ -f vendor-termux/$crate/Cargo.toml ]] || termux_error_exit "$crate was not vendored"
		keep+=" $crate"
	done
	for crate in vendor-termux/*; do
		[[ " $keep " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done

	# Same rewrite for the crates kept above.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml vendor-termux | xargs -r sed -i -E \
		-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
		-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Redirect the crates to the patched copies.
	local entries="" name version
	for crate in $_KCHESS_PATCHED_CRATES; do
		name=$(awk -F'"' '/^name = / { print $2; exit }' "vendor-termux/$crate/Cargo.toml")
		if [[ "$name" == "$crate" ]]; then
			entries+="$name = { path = \"vendor-termux/$crate\" }"$'\n'
		else
			version=${crate#"$name"-}
			entries+="${name}_${version//./_} = { package = \"$name\", path = \"vendor-termux/$crate\" }"$'\n'
		fi
	done
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	grep -q '^cpal = { path' Cargo.toml || termux_error_exit "Cargo.toml patch table was not updated"

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release \
		-p kchess-gpui -p kchess-service -p kchess-cli --features kchess-core/packaged

	local arch
	case "$TERMUX_ARCH" in
		aarch64) arch=armv8 ;;
		arm) arch=armv7-neon ;;
		x86_64) arch=x86-64-sse41-popcnt ;;
		i686) arch=x86-32-sse2 ;;
		*) termux_error_exit "Unsupported arch: $TERMUX_ARCH" ;;
	esac
	make -C fairy-stockfish/src -j "$TERMUX_PKG_MAKE_PROCESSES" build \
		ARCH="$arch" COMP=clang COMPCXX="$CXX" STRIP="$STRIP"
}

termux_step_make_install() {
	local libdir="$TERMUX_PREFIX/lib/kchess"
	local target="target/$CARGO_TARGET_NAME/release"

	# The app finds its helpers beside its own executable.
	install -Dm755 "$target/KChess" "$libdir/kchess"
	install -Dm755 -t "$libdir" "$target/kchess-service" "$target/kchess-cli"
	install -Dm755 fairy-stockfish/src/stockfish "$libdir/fairy-stockfish"
	ln -sfr "$TERMUX_PREFIX/bin/stockfish" "$libdir/stockfish"

	mkdir -p "$TERMUX_PREFIX/bin"
	ln -sfr "$libdir/kchess" "$TERMUX_PREFIX/bin/kchess"
	ln -sfr "$libdir/kchess-cli" "$TERMUX_PREFIX/bin/kchess-cli"

	install -Dm644 apps/gpui/build/icon.png "$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/kchess.png"
	install -Dm644 /dev/stdin "$TERMUX_PREFIX/share/applications/kchess.desktop" <<-DESKTOP
		[Desktop Entry]
		Name=KChess
		Comment=$TERMUX_PKG_DESCRIPTION
		Exec=kchess %U
		Icon=kchess
		Terminal=false
		Type=Application
		StartupWMClass=kchess
		Categories=Game;BoardGame;
	DESKTOP
}
