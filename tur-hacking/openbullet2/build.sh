TERMUX_PKG_HOMEPAGE=https://openbullet.dev/
TERMUX_PKG_DESCRIPTION="Cross-platform automation suite"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="2.0.1.3184"
TERMUX_PKG_SRCURL="https://github.com/openbullet/OpenBullet2/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=be8af9501ba97f1b838fa5b4093829b5f873d6d5fc614193fee8a191e2f3d90d
TERMUX_PKG_DEPENDS="aspnetcore-runtime-10.0, dotnet-host, dotnet-runtime-10.0, libsqlite"
TERMUX_PKG_BUILD_DEPENDS="aspnetcore-targeting-pack-10.0, dotnet-targeting-pack-10.0"
TERMUX_PKG_ANTI_BUILD_DEPENDS="libsqlite"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_DOTNET_VERSION=10.0
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"

termux_step_pre_configure() {
	termux_setup_dotnet
	termux_setup_nodejs
}

termux_step_make() {
	# https://github.com/openbullet/OpenBullet2/blob/master/Dockerfile
	mkdir -p build/wwwroot

	dotnet run \
		--project Tools/CurlImpersonate.NativeAssets \
		-- \
		--rid "${DOTNET_TARGET_NAME}"

	dotnet publish OpenBullet2.Web \
		--runtime "${DOTNET_TARGET_NAME}" \
		--configuration Release \
		-o build
	dotnet build-server shutdown

	find build -name "*.xml" -type f -delete

	(
		cd openbullet2-web-client
		npm install
		npm run build
		mv dist/* ../build/wwwroot
	)

	cp -fv OpenBullet2.Web/dbip-country-lite.mmdb build/

	ls -l build
}

termux_step_make_install() {
	rm -fr "${TERMUX_PREFIX}/lib/openbullet2"
	cp -r build "${TERMUX_PREFIX}/lib/openbullet2"

	ln -fsv ../../libsqlite3.so "${TERMUX_PREFIX}/lib/openbullet2/libraries/libe_sqlite3.so"

	cat <<- EOL > "${TERMUX_PREFIX}/bin/openbullet2"
	#!${TERMUX_PREFIX}/bin/sh
	cd "${TERMUX_PREFIX}/lib/openbullet2"
	exec dotnet ${TERMUX_PREFIX}/lib/openbullet2/OpenBullet2.Web.dll "\$@"
	EOL
	chmod +x "${TERMUX_PREFIX}/bin/openbullet2"
}
