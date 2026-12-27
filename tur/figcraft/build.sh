TERMUX_PKG_HOMEPAGE="https://getartcraft.com/apps/figcraft"
TERMUX_PKG_DESCRIPTION="An open-source interface design and prototyping tool in pure Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Graphics"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.21.0"
TERMUX_PKG_SRCURL="https://github.com/storytold/figcraft/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1a83289567de6ec860426f3020d9d572a42180b6744894024b0dc6466a112527
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libwayland, libx11, libxcb, libxcursor, libxi, libxkbcommon, libxrandr, vulkan-loader-generic"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme, pulseaudio, vulkan-icd, xdg-utils"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Crates edited for Android; egui, winit and smithay-client-toolkit are found after vendoring.
_FIGCRAFT_PATCHED_CRATES="arboard craft-font-catalog craft-platform craft-tablet craft-ui-contract craft-wayland craft-window rfd rustls-platform-verifier wayland-cursor webbrowser wgpu wgpu-hal x11rb-protocol xkbcommon-dl"

termux_step_post_get_source() {
	# Treat Android as desktop Linux in FigCraft's own crates.
	grep -rlE 'target_os ?= ?"(android|linux)"' --include='*.rs' --include=Cargo.toml apps/figcraft crates |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?"android"/target_os = "disabled_on_android"/g' \
			-e 's/target_os ?= ?"linux"/any(target_os = "linux", target_os = "android")/g'
}

termux_step_pre_configure() {
	termux_setup_rust

	if [[ "$TERMUX_ARCH" == "x86_64" ]]; then
		RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	cargo vendor vendor-tur > /dev/null

	local crate dir
	local patched="$_FIGCRAFT_PATCHED_CRATES"
	for dir in vendor-tur/{ecolor,emath,epaint*,eframe,egui*,winit,smithay-client-toolkit*}; do
		[[ -f "$dir/Cargo.toml" ]] && patched+=" ${dir##*/}"
	done
	for dir in vendor-tur/*; do
		[[ " $patched " == *" ${dir##*/} "* ]] || rm -rf "$dir"
	done
	for crate in $patched; do
		[[ -d vendor-tur/$crate ]] || termux_error_exit "$crate was not vendored"
	done

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		echo "Applying patch: $diff"
		sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$diff" | patch --silent -p1
	done

	# Treat Android as desktop Linux; \1 keeps the escaped quotes some Cargo.toml files use.
	grep -rlE 'target_os ?= ?\\?"(android|linux)' --include='*.rs' --include=Cargo.toml \
		vendor-tur/{arboard,craft-tablet,craft-wayland,craft-window,eframe,egui-winit,rfd,rustls-platform-verifier,webbrowser,winit,wgpu,wgpu-hal,x11rb-protocol,xkbcommon-dl,wayland-cursor,smithay-client-toolkit*} |
		xargs -r sed -i -E \
			-e 's/target_os ?= ?(\\?)"android\\?"/target_os = \1"disabled_on_android\1"/g' \
			-e 's/target_os ?= ?(\\?)"linux\\?"/any(target_os = \1"linux\1", target_os = \1"android\1")/g'
	sed -i 's|cfg!(target_os = "android") \|\| ||' vendor-tur/craft-font-catalog/src/env.rs
	sed -i 's|target_os = "android", ||g' vendor-tur/craft-platform/Cargo.toml
	sed -i 's/"linux" | "freebsd"/"linux" | "android" | "freebsd"/' vendor-tur/rfd/build.rs

	# Termux ships these libraries without a versioned soname.
	grep -rlE 'libxcb\.so\.1|libxkbcommon(-x11)?\.so\.0' vendor-tur |
		xargs -r sed -i -E 's/(libxcb)\.so\.1/\1.so/g; s/(libxkbcommon(-x11)?)\.so\.0/\1.so/g'

	# After the path patch, which needs the original line as context.
	sed -i 's|std::os::linux::net|std::os::android::net|g' apps/figcraft/src/xwayland_pen.rs

	# Drop the git patch entries and redirect the crates to the edited copies.
	sed -i '/git = "https:\/\/github\.com\/storytold\/\(egui\|winit\)\.git"/d' Cargo.toml

	local entries="" craft_entries="" craft_rev version
	craft_rev="$(sed -n 's/^craft-ui = .*rev = "\([^"]*\)".*/\1/p' Cargo.toml)"
	[[ -n "$craft_rev" ]] || termux_error_exit "Cannot determine the craft-libs revision"
	for crate in $patched; do
		case "$crate" in
		craft-*)
			# Point sibling path dependencies back at the craft-libs repository.
			sed -i -E \
				-e "s|^path = \"\.\./[^\"/]+\"$|git = \"https://github.com/storytold/craft-libs\"\nrev = \"$craft_rev\"|" \
				-e "s|path = \"\.\./[^\"/]+\"|git = \"https://github.com/storytold/craft-libs\", rev = \"$craft_rev\"|g" \
				"vendor-tur/$crate/Cargo.toml"
			craft_entries+="$crate = { path = \"vendor-tur/$crate\" }"$'\n'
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
	printf '\n[patch."https://github.com/storytold/craft-libs"]\n%s' "$craft_entries" >> Cargo.toml

	cargo fetch --target "$CARGO_TARGET_NAME"
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release \
		-p figcraft -p figcraft-cli
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" \
		"target/$CARGO_TARGET_NAME/release/figcraft" \
		"target/$CARGO_TARGET_NAME/release/figcraft-cli"
	install -Dm644 -t "$TERMUX_PREFIX/share/applications" packaging/linux/ai.storyteller.figcraft.desktop
	install -Dm644 packaging/linux/ai.storyteller.figcraft.mime.xml \
		"$TERMUX_PREFIX/share/mime/packages/ai.storyteller.figcraft.xml"
	mkdir -p "$TERMUX_PREFIX/share/icons"
	cp -r assets/app-icon/hicolor "$TERMUX_PREFIX/share/icons/"
}
