TERMUX_PKG_HOMEPAGE="https://solidcraft.io"
TERMUX_PKG_DESCRIPTION="An open-source parametric 3D CAD application built in pure Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Science"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.78.0"
TERMUX_PKG_SRCURL="https://github.com/tangency-labs/solidcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=15a18522c356fcc73405872b11d23c9cbe4e73731f56facfc4c56e1820b750f8
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, vulkan-icd, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android. winit and egui are already in the source tree.
_SOLIDCRAFT_PATCHED_CRATES="arboard keyring rfd rquickjs-sys rustls-platform-verifier wayland-cursor webbrowser wgpu-hal x11rb-protocol xkbcommon-dl"

termux_step_post_get_source() {
	# Treat Android as desktop Linux in the app and its in-tree winit and egui.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml \
		apps crates vendor/winit vendor/egui |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
}

termux_step_pre_configure() {
	# Use the toolchain Termux sets up, not the one upstream pins.
	rm -f rust-toolchain.toml
	termux_setup_rust

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# Upstream's vendor/ holds its own forks, so vendor elsewhere.
	cargo vendor vendor-tur > /dev/null

	local crate dir
	local patched="$_SOLIDCRAFT_PATCHED_CRATES"
	for dir in vendor-tur/smithay-client-toolkit*; do
		patched+=" ${dir##*/}"
	done
	for dir in vendor-tur/*; do
		[[ " $patched " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $patched; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	# rquickjs-sys ships no bindings for Android: reuse the Linux ones of the same arch.
	local bindings
	case "$TERMUX_ARCH" in
	aarch64) bindings="aarch64-unknown-linux-gnu" ;;
	arm) bindings="armv7-unknown-linux-gnueabi" ;;
	i686) bindings="i686-unknown-linux-gnu" ;;
	x86_64) bindings="x86_64-unknown-linux-gnu" ;;
	*) termux_error_exit "Unsupported arch: $TERMUX_ARCH" ;;
	esac
	cp "vendor-tur/rquickjs-sys/src/bindings/$bindings.rs" \
		"vendor-tur/rquickjs-sys/src/bindings/$CARGO_TARGET_NAME.rs"

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		patch --silent -p1 < "$diff"
	done

	# Treat Android as desktop Linux; \1 keeps the escaped quotes some Cargo.toml files use.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml vendor-tur |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
	sed -i 's/"linux" | "freebsd"/"linux" | "android" | "freebsd"/' vendor-tur/rfd/build.rs

	# Termux ships these libraries without a versioned soname.
	grep -rlE 'libxcb\.so\.1|libxkbcommon(-x11)?\.so\.0' vendor-tur vendor/winit |
		xargs -r sed -i -E 's/(libxcb)\.so\.1/\1.so/g; s/(libxkbcommon(-x11)?)\.so\.0/\1.so/g'

	# wgpu-hal comes from a git workspace: point its sibling paths back at it.
	local wgpu_rev
	wgpu_rev="$(sed -n 's/^wgpu = { git = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml | head -n1)"
	[[ -n "$wgpu_rev" ]] || termux_error_exit "Cannot determine the wgpu revision"
	sed -i -E \
		-e "s|^path = \"\.\./[^\"]+\"$|git = \"https://github.com/gfx-rs/wgpu\"\nrev = \"$wgpu_rev\"|" \
		-e "s|path = \"\.\./[^\"]+\"|git = \"https://github.com/gfx-rs/wgpu\", rev = \"$wgpu_rev\"|g" \
		vendor-tur/wgpu-hal/Cargo.toml

	local entries="" version
	for crate in $patched; do
		case "$crate" in
		wgpu-hal)
			# A git dependency, so it needs its own patch section.
			;;
		smithay-client-toolkit*)
			version=$(awk -F'"' '/^version = / { print $2; exit }' "vendor-tur/$crate/Cargo.toml")
			entries+="sctk_${version//./_} = { package = \"smithay-client-toolkit\", path = \"vendor-tur/$crate\" }"$'\n'
			;;
		*)
			entries+="$crate = { path = \"vendor-tur/$crate\" }"$'\n'
			;;
		esac
	done
	awk -v add="$entries" '{ print } /^\[patch\.crates-io\]/ { printf "%s", add }' Cargo.toml > Cargo.toml.new
	mv Cargo.toml.new Cargo.toml
	printf '\n[patch."https://github.com/gfx-rs/wgpu"]\nwgpu-hal = { path = "vendor-tur/wgpu-hal" }\n' >> Cargo.toml

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	# solidcraft-engine gets OOM-killed on aarch64 and i686 with parallel jobs.
	local jobs="$TERMUX_PKG_MAKE_PROCESSES"
	if [[ "$TERMUX_ARCH" == "aarch64" || "$TERMUX_ARCH" == "i686" ]]; then
		jobs=1
	fi

	# Upstream asks for line tables; leave them out to save memory when linking.
	CARGO_PROFILE_RELEASE_DEBUG=false \
		cargo build --jobs "$jobs" --target "$CARGO_TARGET_NAME" --release \
		-p solidcraft -p solidcraft-cli --bin solidcraft --bin solidcraft-cli-bundle
}

termux_step_make_install() {
	local target="target/$CARGO_TARGET_NAME/release"
	local assets="assets/platforms/linux"
	local app="io.tangencylabs.solidcraft"

	install -Dm755 "$target/solidcraft" "$TERMUX_PREFIX/bin/solidcraft"
	# As upstream does: the CLI command is a small launcher for the one engine binary.
	install -Dm755 "$target/solidcraft-cli-bundle" "$TERMUX_PREFIX/bin/solidcraft-cli"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" \
		"$assets/$app.desktop" "$assets/$app.workshop-links.desktop"
	install -Dm644 "$assets/$app.mime.xml" "$TERMUX_PREFIX/share/mime/packages/$app.xml"

	local size dir
	for size in 16 24 32 48 64 128 256 512; do
		dir="share/icons/hicolor/${size}x${size}"
		install -Dm644 -t "$TERMUX_PREFIX/$dir/apps" "assets/icons/app/linux/exports/hicolor/${size}x${size}/apps/$app.png"
		install -Dm644 -t "$TERMUX_PREFIX/$dir/mimetypes" assets/icons/documents/linux/exports/hicolor/${size}x${size}/mimetypes/*.png
	done
}
