#!@TERMUX_PREFIX@/bin/sh

# The GPU is blocklisted here, which leaves TurboWarp without WebGL.
GDK_BACKEND="${GDK_BACKEND:-x11}" \
exec "@TERMUX_PREFIX@/bin/electron43" --ignore-gpu-blocklist "@TERMUX_PREFIX@/opt/turbowarp/resources/app.asar" "$@"
