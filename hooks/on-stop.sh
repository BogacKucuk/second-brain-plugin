#!/bin/sh
# Agent cevabını bitirirken: son kontrolden beri proje dosyası değiştiyse veya proje incelendiyse bir kez kayıt
# kontrolü yaptırır.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0
# İz bırakan hiçbir oturum yoksa girdiyi okumaya gerek yok.
set -- "$STATE_DIR"/changed-*
[ -e "$1" ] || set -- "$STATE_DIR"/read-*
[ -e "$1" ] || exit 0

answer=$(awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/reads.awk" -f "$HOOKS_DIR/on-stop.awk")
[ -n "$answer" ] || exit 0
{ read -r session; read -r kind; read -r BRAIN; } <<EOF
$answer
EOF
export BRAIN
[ ! -f "$STATE_DIR/changed-$session" ] || rm -f "$STATE_DIR/changed-$session"
case "$kind" in
  changed) check=stop-check.md;;
  read) check=review-check.md;;
  *) exit 0;;
esac
awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/block.awk" "$HOOKS_DIR/$check"
exit 0
