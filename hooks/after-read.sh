#!/bin/sh
# Dosya okunduktan sonra, arka planda: workspace'teki proje dosyasını "incelendi" diye kaydeder. Agent'ı bekletmez.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0
[ -d "$STATE_DIR" ] || mkdir -p "$STATE_DIR" 2>/dev/null
awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/reads.awk" -f "$HOOKS_DIR/after-read.awk"
exit 0
