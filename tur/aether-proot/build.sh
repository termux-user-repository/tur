TERMUX_PKG_HOMEPAGE=https://github.com/a737812/aether-linux
TERMUX_PKG_HOMEPAGE=https://github.com/a737812/aether-linux
TERMUX_PKG_DESCRIPTION="Aether Linux proot rootfs + Aurora Desktop (VNC) launcher"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@a737812"
TERMUX_PKG_VERSION=2.2.0
TERMUX_PKG_SRCURL=https://github.com/a737812/aether-linux/releases/download/v${TERMUX_PKG_VERSION}/aether-proot-arm64.tar.xz
TERMUX_PKG_SHA256=8d2d4d781a4e12786d33d4dd12cacfe859b44182b55ab02ca32531db6526c08b
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_DEPENDS="proot, tar, xz-utils"
TERMUX_PKG_PLATFORM_INDEPENDENT=false

termux_step_get_source() {
  mkdir -p "$TERMUX_PKG_SRCDIR"
  curl -fL --retry 3 -o "$TERMUX_PKG_CACHEDIR/aether-proot-arm64.tar.xz" "$TERMUX_PKG_SRCURL"
  tar -xJf "$TERMUX_PKG_CACHEDIR/aether-proot-arm64.tar.xz" -C "$TERMUX_PKG_SRCDIR"
}

termux_step_make_install() {
  mkdir -p "$TERMUX_PREFIX/opt/aether-proot/rootfs" "$TERMUX_PREFIX/bin"
  cp -a "$TERMUX_PKG_SRCDIR/." "$TERMUX_PREFIX/opt/aether-proot/rootfs/"
  cat > "$TERMUX_PREFIX/bin/aether" <<EOF
#!/data/data/com.termux/files/usr/bin/sh
exec proot --link2symlink -0 -r "$TERMUX_PREFIX/opt/aether-proot/rootfs" \\
  -b /dev -b /proc -b /sys -b "\$HOME" -b /sdcard -b /storage -w /home/aether \\
  /usr/bin/env -i HOME=/home/aether USER=aether PATH=/usr/local/bin:/usr/bin:/bin:/sbin:/usr/sbin \\
    AURORA_VNC=1 AURORA_VNC_PORT="\${AURORA_VNC_PORT:-5900}" AURORA_W="\${AURORA_W:-800}" AURORA_H="\${AURORA_H:-600}" \\
  /usr/bin/aether-proot "\$@"
EOF
  chmod 0755 "$TERMUX_PREFIX/bin/aether"
  echo "Run: aether   (then connect VNC to 127.0.0.1:5900)"
}
