#!@TERMUX_PREFIX@/bin/sh

# electron43 isn't named "electron" at runtime, so force app.isPackaged.
ELECTRON_FORCE_IS_PACKAGED=1 \
GDK_BACKEND="${GDK_BACKEND:-x11}" \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/responsively/resources/app.asar" "$@"
