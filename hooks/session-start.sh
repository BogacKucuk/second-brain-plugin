#!/bin/sh
# Oturum başında: bu klasörün brain'ini bulur; kuralları, index'i ve kilitli projeleri agent'a verir.
. "${CLAUDE_PLUGIN_ROOT}/hooks/env.sh"
[ -f "$REGISTRY" ] || exit 0

found=$(awk -f "$HOOKS_DIR/lib.awk" -f "$HOOKS_DIR/session-start.awk")
[ -n "$found" ] || exit 0
workspace=$(printf '%s\n' "$found" | sed -n 1p)
brain=$(printf '%s\n' "$found" | sed -n 2p)

# Eski oturumların işaretlerini ve okuma kayıtlarını temizle.
[ -d "$STATE_DIR" ] && find "$STATE_DIR" \( -name 'changed-*' -o -name 'read-*' \) -mtime +7 -exec rm -f {} + 2>/dev/null

if [ ! -f "$brain/index.md" ]; then
  echo "Second brain: bu workspace ($workspace) için kayıtlı brain bulunamadı: $brain"
  echo "Kullanıcıya bildir. Klasör taşındıysa second-brain:setup skill'i yeni yeri kaydeder."
  exit 0
fi

cat <<EOF
# Second brain

Bu workspace'in projeler arası bilgisi burada: $brain
Workspace: $workspace

EOF
cat "$HOOKS_DIR/rules.md"

echo
echo "## Kilitli projeler"
echo
if [ -r "$brain/locked-projects.txt" ]; then
  locked=$(tr -d '\r' < "$brain/locked-projects.txt" | grep -v '^[[:space:]]*#' | grep -v '^[[:space:]]*$')
  if [ -n "$locked" ]; then
    echo "Bunlar yalnızca okunur. Dosyalarını hiçbir araçla, terminalden de, değiştirme:"
    printf '%s\n' "$locked" | sed 's/^/- /'
  else
    echo "Yok."
  fi
else
  echo "UYARI: $brain/locked-projects.txt okunamadı, kilit denetimi çalışmıyor. Kullanıcıya bildir."
fi

echo
echo "## index.md"
echo
# Hook çıktısının sınırı var; büyük index kesilmesin diye yerine yolu verilir.
if [ "$(wc -c < "$brain/index.md")" -le 8000 ]; then
  cat "$brain/index.md"
else
  echo "Index buraya sığmayacak kadar büyük. İşe başlamadan önce kendin oku: $brain/index.md"
fi
exit 0
