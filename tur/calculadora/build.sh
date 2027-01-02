TERMUX_PKG_HOMEPAGE=https://github.com/arthurvictorrodrigues38-create/calculadora-iniciante
TERMUX_PKG_DESCRIPTION="Calculadora CLI simples escrita em C++"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@arthurvictorrodrigues38-create"
TERMUX_PKG_VERSION=1.0.2
TERMUX_PKG_SRCURL=https://github.com/arthurvictorrodrigues38-create/calculadora-iniciante/archive/refs/tags/v1.0.2.tar.gz
TERMUX_PKG_SHA256=c7fc2f13a2ad921a24472146409c1d85f4f0eb434498115f41272c934ce546bf
TERMUX_PKG_DEPENDS="libc++"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
    $CXX $CXXFLAGS $CPPFLAGS $LDFLAGS src/main.cpp -o calculadora
}

termux_step_make_install() {
    install -Dm755 calculadora "$TERMUX_PREFIX/bin/calculadora"
}
