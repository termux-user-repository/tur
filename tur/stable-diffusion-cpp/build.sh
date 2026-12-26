TERMUX_PKG_HOMEPAGE=https://github.com/leejet/stable-diffusion.cpp
TERMUX_PKG_DESCRIPTION="Diffusion model inference in C/C++ (SD, Flux, Wan, Qwen Image, Z-Image...)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@pablobp10"
TERMUX_PKG_VERSION="1282"
TERMUX_PKG_SRCURL=git+https://github.com/leejet/stable-diffusion.cpp
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
# Los releases son rodantes: master-1282-96eeca1 -> versión 1282.
TERMUX_PKG_UPDATE_VERSION_REGEXP="\d+"
TERMUX_PKG_DEPENDS="libc++, libandroid-spawn"
TERMUX_PKG_BUILD_DEPENDS="vulkan-headers, vulkan-loader-generic, spirv-headers"
TERMUX_PKG_SUGGESTS="mesa-vulkan-icd-freedreno, mesa-vulkan-icd-virtio"
# ggml maneja size_t de 32 bits mal en Android de 32 bits.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DSD_BUILD_EXAMPLES=ON
-DSD_SERVER_BUILD_FRONTEND=OFF
-DSD_VULKAN=ON
-DSD_OPENSSL=OFF
-DSD_WEBP=OFF
-DSD_WEBM=OFF
-DGGML_NATIVE=OFF
-DGGML_LTO=ON
-DGGML_OPENMP=OFF
-DGGML_BACKEND_DL=OFF
"

termux_step_get_source() {
	local TMP_CHECKOUT="$TERMUX_PKG_CACHEDIR/tmp-checkout"
	local TMP_CHECKOUT_VERSION="$TERMUX_PKG_CACHEDIR/tmp-checkout-version"
	local _tag

	if [ ! -f "$TMP_CHECKOUT_VERSION" ] || [ "$(cat "$TMP_CHECKOUT_VERSION")" != "$TERMUX_PKG_VERSION" ]; then
		_tag=$(git ls-remote --tags --refs "${TERMUX_PKG_SRCURL#git+}" "master-${TERMUX_PKG_VERSION}-*" \
			| awk -F/ '{print $NF}' | head -n1)
		if [ -z "$_tag" ]; then
			echo "ERROR: no se encontró el tag master-${TERMUX_PKG_VERSION}-* de stable-diffusion.cpp" >&2
			exit 1
		fi
		rm -rf "$TMP_CHECKOUT"
		git clone --depth 1 --branch "$_tag" "${TERMUX_PKG_SRCURL#git+}" "$TMP_CHECKOUT"
		# ggml es un submódulo; WebP/WebM/CUTLASS no se necesitan con las opciones elegidas.
		git -C "$TMP_CHECKOUT" submodule update --init --recursive --depth 1 ggml
		echo "$TERMUX_PKG_VERSION" > "$TMP_CHECKOUT_VERSION"
	fi
	rm -rf "$TERMUX_PKG_SRCDIR"
	cp -Rf "$TMP_CHECKOUT" "$TERMUX_PKG_SRCDIR"
}

termux_step_post_make_install() {
	# ggml/gguf los instala llama-cpp; evitamos ficheros duplicados en el prefijo.
	rm -f "$TERMUX_PREFIX"/include/ggml*.h "$TERMUX_PREFIX"/include/gguf*.h
	rm -rf "$TERMUX_PREFIX"/lib/cmake/ggml
}

termux_step_pre_configure() {
	# glslc del NDK para compilar los shaders de Vulkan en cross-compilación.
	export PATH="$NDK/shader-tools/linux-x86_64:$PATH"
	# posix_spawn en Android vive en libandroid-spawn.
	LDFLAGS+=" -landroid-spawn"
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DGGML_VULKAN_SHADERS_GEN_TOOLCHAIN=$TERMUX_PKG_BUILDER_DIR/host-toolchain.cmake"
}
