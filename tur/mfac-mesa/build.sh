TERMUX_PKG_HOMEPAGE=https://github.com/lfdevs/mesa-for-android-container
TERMUX_PKG_DESCRIPTION="A Mesa fork that adds the Freedreno KGSL backend and Anland support"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="docs/license.rst"
TERMUX_PKG_MAINTAINER="@lfdevs"
TERMUX_PKG_VERSION="27.0.0-devel-20261129-r1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL=(
	https://github.com/lfdevs/mesa-for-android-container/archive/refs/tags/mesa-${TERMUX_PKG_VERSION}.tar.gz
	https://gitlab.freedesktop.org/virgl/venus-protocol/-/archive/v1.1.3/venus-protocol-v1.1.3.tar.gz
	https://gitlab.freedesktop.org/wayland/wayland-protocols/-/releases/1.50/downloads/wayland-protocols-1.50.tar.xz
)
TERMUX_PKG_SHA256=(
	3ac3cf349b856144b817e81189075e7ec6c3422130ec2cea0bead63f35a5e140
	c5a362ca28e0a35042db1baeadaf9183500b216841e49d72714b80bae50b4445
	4460c20cfcf68b994a5ee206ed15fc19ad312f16c96075186e83b0e3f4aa48a5
)
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="^mesa-\\K[0-9].*"
TERMUX_PKG_DEPENDS="libandroid-shmem, libc++ (>= 30), libdrm, libglvnd, libllvm (<< $TERMUX_LLVM_NEXT_MAJOR_VERSION), libwayland, libx11, libxext, libxfixes, libxshmfence, libxxf86vm, ncurses, vulkan-loader, zlib, zstd"
TERMUX_PKG_BUILD_DEPENDS="libclc, libva, libwayland-cross-scanner, libwayland-protocols, libxrandr, llvm, llvm-tools, mlir, spirv-tools, xorgproto"
TERMUX_PKG_HOSTBUILD=true

# FIXME: Set `shared-llvm` to disabled if possible
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--cmake-prefix-path $TERMUX_PREFIX
--prefix $TERMUX_PREFIX/opt/mfac-mesa
-Dgbm=enabled
-Dopengl=true
-Degl=enabled
-Degl-native-platform=x11
-Dgles1=disabled
-Dgles2=enabled
-Dglx=dri
-Dllvm=enabled
-Dshared-llvm=enabled
-Dplatforms=x11,wayland
-Dgallium-rusticl=false
-Dglvnd=enabled
-Dglvnd-vendor-name=mfac
-Dxmlconfig=disabled
-Dmesa-clc=system
-Dgallium-va=enabled
-Dtermux-va-bridge=enabled
-Dtermux-va-wayland-shim=enabled
-Dvideo-codecs=all
"

termux_step_host_build() {
	# get the elusive mesa_clc program to run during the second stage build

	local srcdir
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		srcdir="$TERMUX_PKG_SRCDIR"
	else
		srcdir="$TERMUX_PKG_HOSTBUILD_DIR/source"
		cp -r "$TERMUX_PKG_SRCDIR" "$srcdir"
		local p
		for p in "$TERMUX_SCRIPTDIR"/packages/mesa/*.patch; do
			echo "Applying $(basename "${p}")"
			sed "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" "${p}" \
				| patch --silent -p1 -d "$srcdir"
		done
	fi

	export HOSTBUILD_ROOTFS="${TERMUX_PKG_HOSTBUILD_DIR}/ubuntu_packages"

	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		local p="$TERMUX_PKG_BUILDER_DIR/1001-src-compiler-clc-meson.build.diff.beforehostbuild"
		echo "Applying $(basename "${p}")"
		sed \
			-e "s|@LLVM_OPENCL_INCLUDE_DIR@|/usr/lib/llvm-$TERMUX_HOST_LLVM_MAJOR_VERSION/lib/clang/$TERMUX_HOST_LLVM_MAJOR_VERSION/include|g" \
			-e "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" \
			"${p}" | patch --silent -p1 -d "$TERMUX_PKG_SRCDIR"

		local HOST_TRIPLET="$(gcc -dumpmachine)"
		mkdir -p "${HOSTBUILD_ROOTFS}/usr/share/pkgconfig"
		cp "${TERMUX_PREFIX}/share/pkgconfig/libclc.pc" "${HOSTBUILD_ROOTFS}/usr/share/pkgconfig/"
		PKG_CONFIG_LIBDIR="${HOSTBUILD_ROOTFS}/usr/lib/x86_64-linux-gnu/pkgconfig"
		PKG_CONFIG_LIBDIR+=":${HOSTBUILD_ROOTFS}/usr/share/pkgconfig/"
		PKG_CONFIG_LIBDIR+=":$(grep 'DefaultSearchPaths:' "/usr/share/pkgconfig/personality.d/${HOST_TRIPLET}.personality" | cut -d ' ' -f 2)"
		export PKG_CONFIG_LIBDIR
		export PKG_CONFIG_PATH="$PKG_CONFIG_LIBDIR"
		export PATH="${HOSTBUILD_ROOTFS}/usr/bin:${PATH}"
	fi

	# XXX: termux_setup_meson is not expected to be called in host build
	AR=;CC=;CFLAGS=;CPPFLAGS=;CXX=;CXXFLAGS=;LD=;LDFLAGS=;PKG_CONFIG=;STRIP=
	termux_setup_meson
	unset AR CC CFLAGS CPPFLAGS CXX CXXFLAGS LD LDFLAGS PKG_CONFIG STRIP
	termux_setup_rust

	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		termux_download_ubuntu_packages \
			"libllvmspirvlib-$TERMUX_HOST_LLVM_MAJOR_VERSION-dev" \
			"libllvm$TERMUX_HOST_LLVM_MAJOR_VERSION" \
			"libllvmspirvlib$TERMUX_HOST_LLVM_MAJOR_VERSION.1" \
			"libclang-$TERMUX_HOST_LLVM_MAJOR_VERSION-dev" \
			"libclang-cpp$TERMUX_HOST_LLVM_MAJOR_VERSION-dev" \
			libz3-4 \
			spirv-tools-dev \
			spirv-tools-headers

		local LLVM_CONFIG_ORIG="/usr/bin/llvm-config-$TERMUX_HOST_LLVM_MAJOR_VERSION"
		local LLVM_CONFIG_WRAPPER="${HOSTBUILD_ROOTFS}${LLVM_CONFIG_ORIG}"
		mkdir -p "$(dirname "$LLVM_CONFIG_WRAPPER")"
		cat <<- EOF > "$LLVM_CONFIG_WRAPPER"
			#!/bin/bash
			if [[ "\$1" == "--libdir" ]]; then
				echo "$HOSTBUILD_ROOTFS/usr/lib/llvm-$TERMUX_HOST_LLVM_MAJOR_VERSION/lib"
			elif [[ "\$1" == "--includedir" ]]; then
				echo "$HOSTBUILD_ROOTFS/usr/lib/llvm-$TERMUX_HOST_LLVM_MAJOR_VERSION/include"
			else
				$LLVM_CONFIG_ORIG "\$@"
			fi
		EOF
		chmod +x "$LLVM_CONFIG_WRAPPER"
		export CPPFLAGS="-I$($LLVM_CONFIG_WRAPPER --includedir)"
		CPPFLAGS+=" -I$HOSTBUILD_ROOTFS/usr/lib/llvm-$TERMUX_HOST_LLVM_MAJOR_VERSION/lib/clang/$TERMUX_HOST_LLVM_MAJOR_VERSION/include"
		CPPFLAGS+=" -I$HOSTBUILD_ROOTFS/usr/include"
		export LDFLAGS="-L$HOSTBUILD_ROOTFS/usr/lib/x86_64-linux-gnu"
	fi

	cargo install --force --locked bindgen-cli

	# -Dmesa-clc=enabled and -Dinstall-mesa-clc=true install the mesa_clc program.
	# if the rest of the mesa build is too minimal,
	# link-time symbol errors will occur, so it has to have at least LLVM enabled.
	$TERMUX_MESON setup \
		"$srcdir" build \
		--prefix "$HOSTBUILD_ROOTFS/usr" \
		-Dinstall-mesa-clc=true \
		-Dmesa-clc=enabled \
		-Dplatforms= \
		-Dllvm=enabled \
		-Dgallium-rusticl=false \
		-Dgallium-drivers= \
		-Dvulkan-drivers= \
		-Dglx=disabled
	$TERMUX_MESON compile -C build
	$TERMUX_MESON install -C build

	# the mesa_clc program is now in ${HOSTBUILD_ROOTFS}/usr/bin
	unset AR CC CFLAGS CPPFLAGS CXX CXXFLAGS LD LDFLAGS PKG_CONFIG STRIP PKG_CONFIG_LIBDIR PKG_CONFIG_PATH
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		rm "$LLVM_CONFIG_WRAPPER"
	fi
}

termux_step_post_get_source() {
	# Do not use meson wrap projects, except the bundled venus-protocol and wayland-protocols
	mv subprojects/venus-protocol.wrap .
	mv subprojects/wayland-protocols.wrap .
	rm -rf subprojects
	mkdir subprojects
	mv venus-protocol.wrap subprojects/
	mv venus-protocol-v1.1.3 subprojects/venus-protocol-1.1.3
	mv wayland-protocols.wrap subprojects/
	mv wayland-protocols-1.50 subprojects/wayland-protocols-1.50
}

termux_step_pre_configure() {
	# always perform host build so that beforehostbuild diff patch is always applied
	rm -f "$TERMUX_HOSTBUILD_MARKER"

	if [ "$TERMUX_PKG_API_LEVEL" -lt 29 ]; then
		# ELF TLS is supported starting with API level 29.
		patch --silent -p1 < "$TERMUX_PKG_BUILDER_DIR/0011-lld-undefined-version.diff"
	fi

	termux_setup_cmake
	termux_setup_rust

	: "${CARGO_HOME:=${HOME}/.cargo}"
	export CARGO_HOME

	cargo install --force --locked bindgen-cli
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "false" ]]; then
		export BINDGEN_EXTRA_CLANG_ARGS="--sysroot ${TERMUX_STANDALONE_TOOLCHAIN}/sysroot"
	else
		export BINDGEN_EXTRA_CLANG_ARGS=""
	fi
	case "${TERMUX_ARCH}" in
	arm) BINDGEN_EXTRA_CLANG_ARGS+=" --target=arm-linux-androideabi${TERMUX_PKG_API_LEVEL}" ;;
	*) BINDGEN_EXTRA_CLANG_ARGS+=" --target=${TERMUX_ARCH}-linux-android${TERMUX_PKG_API_LEVEL}" ;;
	esac

	CPPFLAGS+=" -D__USE_GNU"
	LDFLAGS+=" -landroid-shmem"

	# load build tools, including the mesa_clc program built for GNU/Linux
	_WRAPPER_BIN=$TERMUX_PKG_BUILDDIR/_wrapper/bin
	mkdir -p $_WRAPPER_BIN
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		sed 's|@CMAKE@|'"$(command -v cmake)"'|g' \
			$TERMUX_PKG_BUILDER_DIR/cmake-wrapper.in \
			> $_WRAPPER_BIN/cmake
		chmod 0700 $_WRAPPER_BIN/cmake
		termux_setup_wayland_cross_pkg_config_wrapper
	fi
	export LLVM_CONFIG="${TERMUX_PREFIX}/bin/llvm-config"
	export HOSTBUILD_ROOTFS="${TERMUX_PKG_HOSTBUILD_DIR}/ubuntu_packages"
	export PATH="${_WRAPPER_BIN}:${CARGO_HOME}/bin:${HOSTBUILD_ROOTFS}/usr/bin:${PATH}"
	export LD_LIBRARY_PATH="${HOSTBUILD_ROOTFS}/usr/lib/x86_64-linux-gnu"

	local _vk_drivers=""
	local _opengl_drivers="llvmpipe,softpipe,virgl,zink"
	if [ $TERMUX_ARCH = "arm" ] || [ $TERMUX_ARCH = "aarch64" ]; then
		_vk_drivers+="freedreno"
		_opengl_drivers+=",freedreno"
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -Dfreedreno-kmds=msm,kgsl"
	fi
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -Dvulkan-drivers=$_vk_drivers"
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -Dgallium-drivers=$_opengl_drivers"
}

termux_step_post_configure() {
	rm -f "$_WRAPPER_BIN/cmake"
}

termux_step_make_install() {
	# The fallback protocols are build inputs; libwayland-protocols owns their installed files.
	$TERMUX_MESON install --no-rebuild --skip-subprojects=wayland-protocols
}

termux_step_post_make_install() {
	# Create versioned vendor library symlinks in the private prefix.
	ln -sf libEGL_mfac.so "${TERMUX_PREFIX}/opt/mfac-mesa/lib/libEGL_mfac.so.0"
	ln -sf libGLX_mfac.so "${TERMUX_PREFIX}/opt/mfac-mesa/lib/libGLX_mfac.so.0"

	# The profile script is split into the optional global-enablement subpackage.
	install -d "$TERMUX_PREFIX/etc/profile.d"
	cat > "$TERMUX_PREFIX/etc/profile.d/mfac-mesa.sh" <<-'EOF'
		export __GLX_VENDOR_LIBRARY_NAME=mfac
		export __EGL_VENDOR_LIBRARY_FILENAMES="$PREFIX/opt/mfac-mesa/share/glvnd/egl_vendor.d/50_mfac.json"
		export LD_LIBRARY_PATH="$PREFIX/opt/mfac-mesa/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
	EOF
	case "$TERMUX_ARCH" in
		aarch64)
			cat >> "$TERMUX_PREFIX/etc/profile.d/mfac-mesa.sh" <<-'EOF'
				export MESA_LOADER_DRIVER_OVERRIDE=kgsl
				export VK_DRIVER_FILES="$PREFIX/opt/mfac-mesa/share/vulkan/icd.d/freedreno_icd.aarch64.json"
			EOF
			;;
		arm)
			cat >> "$TERMUX_PREFIX/etc/profile.d/mfac-mesa.sh" <<-'EOF'
				export MESA_LOADER_DRIVER_OVERRIDE=kgsl
				export VK_DRIVER_FILES="$PREFIX/opt/mfac-mesa/share/vulkan/icd.d/freedreno_icd.armv7.json"
			EOF
			;;
	esac
	chmod 644 "$TERMUX_PREFIX/etc/profile.d/mfac-mesa.sh"

	unset BINDGEN_EXTRA_CLANG_ARGS LLVM_CONFIG
}

termux_step_create_debscripts() {
	echo "#!$TERMUX_PREFIX/bin/sh" > postinst
	cat <<- 'EOF' >> postinst
		printf '%b\n' '
		\033[1;32mNOTE:\033[0m
		For aarch64 architecture devices, to enable "mfac-mesa" in the current shell, run:
		export MESA_LOADER_DRIVER_OVERRIDE=kgsl
		export __GLX_VENDOR_LIBRARY_NAME=mfac
		export __EGL_VENDOR_LIBRARY_FILENAMES="$PREFIX/opt/mfac-mesa/share/glvnd/egl_vendor.d/50_mfac.json"
		export VK_DRIVER_FILES="$PREFIX/opt/mfac-mesa/share/vulkan/icd.d/freedreno_icd.aarch64.json"
		export LD_LIBRARY_PATH="$PREFIX/opt/mfac-mesa/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

		For armv7 architecture devices, replace "aarch64" with "armv7" in the commands above.

		"mfac-mesa" enables present wait fence by default for X11 and XWayland to avoid screen tearing in some applications and games. This may affect peak performance. If you do not need this feature, set \033[1;32mMESA_DRI3_DISABLE_PRESENT_WAIT_FENCE=1\033[0m. Conversely, set MESA_DRI3_DISABLE_PRESENT_WAIT_FENCE=0 to force-enable it.

		Install \033[1;32mmfac-mesa-global\033[0m to enable the driver globally.'
	EOF
}
