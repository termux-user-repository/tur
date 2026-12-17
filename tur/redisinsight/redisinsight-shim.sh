#!@TERMUX_PREFIX@/bin/sh

# The shared electron binary reports isPackaged=false and its own resourcesPath
PATH="@TERMUX_PREFIX@/opt/redisinsight/bin:$PATH" \
ELECTRON_FORCE_IS_PACKAGED=1 \
RI_RESOURCES_PATH="@TERMUX_PREFIX@/opt/redisinsight/resources" \
GDK_BACKEND="${GDK_BACKEND:-x11}" \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/redisinsight/resources/app.asar" "$@"
