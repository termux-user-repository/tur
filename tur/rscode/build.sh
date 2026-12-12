TERMUX_PKG_HOMEPAGE="https://github.com/rokartur/rscode"
TERMUX_PKG_DESCRIPTION="VS Code rebuilt as a native app in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="Apache-2.0, MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE.txt, NOTICE.txt"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.150.0.1"
# The second source is the VS Code release that RSCode is built from.
TERMUX_PKG_SRCURL=(
	"https://github.com/rokartur/rscode/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/microsoft/vscode/archive/refs/tags/${TERMUX_PKG_VERSION%.*}.tar.gz"
)
TERMUX_PKG_SHA256=(
	c19809f7f381a0c3fbb93398d6dbfa427f13a09817dead5ade23b4fd30da4906
	37db3a563d4bf30d756377cdd7cc0ca89afa459bacddbd97093344e157ee9159
)
TERMUX_PKG_DEPENDS="bun, curl, fontconfig, gdk-pixbuf, glib, gtk3, krb5, libc++, libcairo, libsoup3, libsqlite, libwayland, libx11, libxcb, libxkbcommon, openssl, pango, procps, ripgrep, vulkan-loader-generic, webkit2gtk-4.1, zlib"
TERMUX_PKG_BUILD_DEPENDS="libwayland-protocols, nodejs-lts"
TERMUX_PKG_RECOMMENDS="git, vulkan-icd"
# The extension host runs on Bun, which Termux does not build for arm and i686.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_post_get_source() {
	mv "vscode-${TERMUX_PKG_VERSION%.*}" upstream

	# No self-updates, and tombi's prebuilt server does not target bionic.
	jq 'del(.updateUrl) | del(.portBuiltInExtensions[] | select(.name == "tombi-toml.tombi"))' \
		port/product.json > port/product.json.tmp
	mv port/product.json.tmp port/product.json
}

_rscode_linux_cfg() {
	find "$@" \( -name '*.rs' -o -name Cargo.toml \) -exec sed -i \
		's|target_os = "linux"|any(target_os = "linux", target_os = "android")|g' '{}' +
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_cmake
	termux_setup_zig
	termux_setup_nodejs
	termux_setup_bun

	# Target flags would leak into host build scripts; node-gyp gets CXXFLAGS back later.
	_RSCODE_CXXFLAGS="$CXXFLAGS"
	unset CFLAGS CXXFLAGS

	export ANDROID_NDK_HOME="$NDK"
	export CARGO_PROFILE_RELEASE_LTO=off
	export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
	export CARGO_PROFILE_RELEASE_DEBUG=0

	cd native
	# The pinned toolchain has no Android std, use the one from termux_setup_rust.
	rm rust-toolchain.toml

	# A static patch for these cfgs would touch over 80 files.
	_rscode_linux_cfg crates vendor

	cargo vendor vendor-termux > /dev/null

	local crate keep="fontdb fontdb-0.23.0 gpui_platform gpui_wgpu libghostty-vt-sys trash"
	keep+=" wasmtime-internal-jit-icache-coherence wayland-cursor wgpu-hal x11rb-protocol"
	for crate in $keep; do
		[[ -d vendor-termux/$crate ]] || termux_error_exit "$crate was not vendored"
	done
	for crate in vendor-termux/*; do
		[[ " $keep " == *" ${crate##*/} "* ]] || rm -rf "$crate"
	done

	_rscode_linux_cfg vendor-termux/gpui_platform vendor-termux/gpui_wgpu

	# Vendoring leaves "../name" paths behind, point them back at their git repository.
	local gpui_rev wgpu_rev
	gpui_rev=$(sed -n 's|^gpui = { git = .*rev = "\([0-9a-f]*\)".*|\1|p' Cargo.toml)
	wgpu_rev=$(grep -A1 'gfx-rs/wgpu' vendor-termux/gpui_wgpu/Cargo.toml | sed -n 's|^rev = "\([0-9a-f]*\)"|\1|p' | sed -n 1p)
	[[ -n $gpui_rev && -n $wgpu_rev ]] || termux_error_exit "gpui or wgpu revision not found"
	sed -i "s|^path = \"\.\./.*\"|git = \"https://github.com/longbridge/gpui-fast\"\nrev = \"$gpui_rev\"|" \
		vendor-termux/gpui_platform/Cargo.toml vendor-termux/gpui_wgpu/Cargo.toml
	sed -i "s|^path = \"\.\./.*\"|git = \"https://github.com/gfx-rs/wgpu\"\nrev = \"$wgpu_rev\"|" \
		vendor-termux/wgpu-hal/Cargo.toml

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed -e "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" \
			-e "s|@TERMUX_PKG_API_LEVEL@|$TERMUX_PKG_API_LEVEL|g" \
			"$diff" | patch --silent -p1
	done

	cargo fetch --target "$CARGO_TARGET_NAME"
	cd "$TERMUX_PKG_SRCDIR"
}

termux_step_make() {
	# Run from native/ so that its .cargo/config.toml applies.
	(
		cd native
		cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p app
	)

	# VS Code's built-in extensions are JavaScript, so build them with the host environment.
	(
		unset CC CXX CPP LD AR AS RANLIB READELF STRIP CPPFLAGS LDFLAGS PREFIX prefix
		npm install --prefix "$TERMUX_PKG_TMPDIR/pnpm" pnpm@12.16.0
		export PATH="$TERMUX_PKG_TMPDIR/pnpm/node_modules/.bin:$PATH"
		cd upstream
		# Install scripts would compile Electron's native modules, which are not needed.
		pnpm install --frozen-lockfile --ignore-scripts
		pnpm -C build install --frozen-lockfile --ignore-scripts
		pnpm run gulp compile-extensions compile-extension-media
	)

	bun port/tools/build-exthost
}

termux_step_make_install() {
	local arch=arm64
	[[ $TERMUX_ARCH == x86_64 ]] && arch=x64
	local out="$TERMUX_PREFIX/lib/rscode"

	(
		unset PREFIX prefix VERSION
		# Link kerberos at build time, its dlopen() sonames are glibc's.
		export GYP_DEFINES="android_ndk_path=$NDK kerberos_use_rtld=false"
		export CXXFLAGS="$_RSCODE_CXXFLAGS -DSPDLOG_USE_STD_FORMAT=1"
		export TARGET_ARCH="$arch" TARGET_NODEDIR="$TERMUX_PREFIX" OUT="$out"
		export CARGO_TARGET_DIR="$TERMUX_PKG_SRCDIR/native/target/$CARGO_TARGET_NAME"
		# The tarball has no .git, but GitHub stores the commit id in it.
		BUILD_SOURCEVERSION=$(gzip -dc "$TERMUX_PKG_CACHEDIR/v$TERMUX_PKG_VERSION.tar.gz" 2> /dev/null | git get-tar-commit-id) || true
		[[ -n $BUILD_SOURCEVERSION ]] || termux_error_exit "commit id not found in the source tarball"
		export BUILD_SOURCEVERSION
		bun port/tools/package-linux
	)

	find "$out/resources/app/node_modules" -path '*/ripgrep-universal/bin/*/rg' \
		-exec ln -sfv "$TERMUX_PREFIX/bin/rg" '{}' \;

	# Android apps may not read /proc/version.
	sed -i -e "1s|.*|#!$TERMUX_PREFIX/bin/sh|" -e 's|/proc/version|/dev/null|g' "$out/bin/rscode"
	ln -sfr "$out/bin/rscode" "$TERMUX_PREFIX/bin/rscode"

	install -Dm644 -t "$TERMUX_PREFIX/share/applications" "$out/com.rokartur.rscode.desktop"
	install -Dm644 "$out/rscode.png" "$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/rscode.png"
	rm "$out/com.rokartur.rscode.desktop" "$out/rscode.png"
}
