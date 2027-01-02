TERMUX_PKG_HOMEPAGE=https://github.com/FlorianREGAZ/Python-Tls-Client
TERMUX_PKG_DESCRIPTION="Advanced HTTP Library"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="2.0.0"
TERMUX_PKG_SRCURL="https://github.com/FlorianREGAZ/Python-Tls-Client/archive/refs/tags/$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=8253c760472f108284437a87d2c694ca4b09835bc97aeb8c0ce00db1dfe6a1c6
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libc++, python, lib-tls-client"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="wheel"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	local _goarch
	case "$TERMUX_ARCH" in
	aarch64) _goarch=arm64 ;;
	arm)     _goarch=arm ;;
	x86_64)  _goarch=amd64 ;;
	i686)    _goarch=386 ;;
	*)       termux_error_exit "ERROR: Unknown architecture: $TERMUX_ARCH"
	esac

	rm -rf tls_client/dependencies/*
	touch tls_client/dependencies/__init__.py
	touch tls_client/dependencies/tls-client-android-$_goarch.so
}

termux_step_pre_configure() {
	LDFLAGS+=" -Wl,--no-as-needed -lpython${TERMUX_PYTHON_VERSION}"
}

termux_step_post_make_install() {
	local _goarch
	case "$TERMUX_ARCH" in
	aarch64) _goarch=arm64 ;;
	arm)     _goarch=arm ;;
	x86_64)  _goarch=amd64 ;;
	i686)    _goarch=386 ;;
	*)       termux_error_exit "ERROR: Unknown architecture: $TERMUX_ARCH"
	esac

	rm $TERMUX_PREFIX/lib/python${TERMUX_PYTHON_VERSION}/site-packages/tls_client/dependencies/tls-client-android-$_goarch.so
	ln -s $TERMUX_PREFIX/lib/lib-tls-client.so \
		$TERMUX_PREFIX/lib/python${TERMUX_PYTHON_VERSION}/site-packages/tls_client/dependencies/tls-client-android-$_goarch.so
}
