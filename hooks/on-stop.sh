#!/bin/sh
# Agent cevabını bitirirken: son kontrolden beri proje dosyası değiştiyse bir kez kayıt kontrolü yaptırır.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0
# İşaret bırakan hiçbir oturum yoksa girdiyi okumaya gerek yok.
set -- "$STATE_DIR"/changed-*
[ -e "$1" ] || exit 0

answer=$(awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/on-stop.awk")
session=${answer%%
*}
[ -n "$session" ] || exit 0
marker="$STATE_DIR/changed-$session"
[ -f "$marker" ] || exit 0
BRAIN=$(cat "$marker"); export BRAIN
rm -f "$marker"
# Bu turu kontrolün kendisi başlattıysa yeniden durdurma; yoksa döngü olur.
case "$answer" in *"
1") exit 0;; esac
awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/block.awk" "$HOOKS_DIR/stop-check.md"
exit 0
