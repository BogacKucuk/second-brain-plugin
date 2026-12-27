#!/bin/sh
# Dosya düzenlemeden hemen önce: kilitli projeyi korur, proje dosyası değiştiyse işaret bırakır.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0
[ -d "$STATE_DIR" ] || mkdir -p "$STATE_DIR" 2>/dev/null
awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/before-edit.awk"
exit 0
