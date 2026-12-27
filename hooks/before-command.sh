#!/bin/sh
# Terminal komutundan hemen önce: komut workspace'te dosya değiştiriyor gibiyse işaret bırakır, dosya okuyorsa okunanları
# kaydeder. Hiçbir komutu engellemez.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0
[ -d "$STATE_DIR" ] || mkdir -p "$STATE_DIR" 2>/dev/null
awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/reads.awk" -f "$HOOKS_DIR/before-command.awk"
exit 0
