#!/bin/sh
# Hook'ların ve kurulum betiklerinin testleri. Yalnızca geçici bir klasöre yazar.
# Kullanım: sh tests/run.sh
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
native() { if [ "$OS" = Windows_NT ]; then (cd "$1" && pwd -W); else (cd "$1" && pwd -P); fi; }
T=$(native "$T")
SECOND_BRAIN_CONFIG_DIR="$T/config"; CLAUDE_PLUGIN_DATA="$T/data"; CLAUDE_PLUGIN_ROOT=$ROOT
export SECOND_BRAIN_CONFIG_DIR CLAUDE_PLUGIN_DATA CLAUDE_PLUGIN_ROOT
pass=0; fail=0
ok() { pass=$((pass + 1)); }
no() { fail=$((fail + 1)); echo "KALDI: $1"; [ -n "$2" ] && printf '%s\n' "$2" | sed 's/^/    /' | head -20; }
has() { case "$2" in *"$3"*) ok;; *) no "$1" "$2";; esac; }
hasnt() { case "$2" in *"$3"*) no "$1" "$2";; *) ok;; esac; }
empty() { [ -z "$2" ] && ok || no "$1" "$2"; }
# Claude Code Windows'ta yolları ters çizgiyle ve JSON'da kaçışlı gönderir.
js() { if [ "$OS" = Windows_NT ]; then printf '%s' "$1" | sed 's|/|\\\\|g'; else printf '%s' "$1"; fi; }
start() { printf '{"session_id":"s1","cwd":"%s","hook_event_name":"SessionStart","source":"startup"}' "$(js "$1")" | sh "$ROOT/hooks/session-start.sh" 2>&1; }
edit() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Write","tool_input":{"file_path":"%s","content":"x \\"file_path\\":\\"/baska\\" y"}}' "${2:-s1}" "$(js "$T")" "$(js "$1")" | sh "$ROOT/hooks/before-edit.sh" 2>&1; }
cmd() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "$2" "$(js "${3:-$A}")" "$1" | sh "$ROOT/hooks/before-command.sh" 2>&1; }
marks() { cmd "$1" m1 "$2"; [ -f "$T/data/changed-m1" ] && echo evet || echo hayır; rm -f "$T/data/changed-m1"; }
stop() { printf '{"session_id":"%s","cwd":"%s","stop_hook_active":%s,"last_assistant_message":"bitti"}' "$1" "$(js "$T")" "$2" | sh "$ROOT/hooks/on-stop.sh" 2>&1; }
init() { sh "$ROOT/scripts/brain-init.sh" "$@" 2>&1; }

A="$T/iş alanı/firma a"; B="$T/iş alanı/firma-b"
for d in "$A/kredi" "$A/kredi-eski" "$A/core" "$A/grup/bildirim" "$A/bos" "$B/kredi" "$T/disari"; do mkdir -p "$d"; done
for d in "$A/kredi" "$A/core" "$A/grup/bildirim" "$B/kredi"; do git init -q "$d" 2>/dev/null; done
printf '# Kredi servisi\nmetin\n' > "$A/kredi/README.md"; echo '{}' > "$A/kredi-eski/package.json"

# Kayıt yokken her şey sessiz
empty "kayıt yokken oturum başı sessiz" "$(start "$A")"
empty "kayıt yokken düzenleme sessiz" "$(edit "$A/kredi/a.txt")"
empty "kayıt yokken bitiş sessiz" "$(stop s1 false)"

# Kurulum
out=$(init "$A" "$A/second-brain" "English"); has "kurulum index'i oluşturur" "$out" "oluşturuldu: index.md"
has "kurulum kaydı ekler" "$out" "Kayıt: eklendi"
has "not dili yazılır" "$(cat "$A/second-brain/CLAUDE.md")" "Not dili: English"
hasnt "yer tutucu kalmaz" "$(cat "$A/second-brain/log.md" "$A/second-brain/projects/system-map.md" "$A/second-brain/CLAUDE.md")" "{{"
empty "proje reposu temiz kalır" "$(git -C "$A/core" status --porcelain)"

# İkinci kurulum
echo "benim notum" >> "$A/second-brain/index.md"; rm "$A/second-brain/log.md"
before=$(cat "$A/second-brain/index.md"); out=$(init "$A" "$A/second-brain")
[ "$before" = "$(cat "$A/second-brain/index.md")" ] && ok || no "ikinci kurulum notu ezmez"
has "ikinci kurulum eksik dosyayı tamamlar" "$out" "oluşturuldu: log.md"
has "ikinci kurulum kaydı çoğaltmaz" "$out" "zaten vardı"
[ "$(wc -l < "$T/config/workspaces.tsv" | tr -d ' ')" = 1 ] && ok || no "kayıt tek satır" "$(cat "$T/config/workspaces.tsv")"
has "başka brain'e sessizce geçmez" "$(init "$A" "$T/baska")" "zaten başka bir brain"
has "repo içine kurmaz" "$(init "$B/kredi" "$B/kredi/second-brain")" "git reposunun içinde"
echo x > "$T/disari/dosya"; has "dolu klasöre kurmaz" "$(init "$B" "$T/disari")" "brain değil"
has "olmayan workspace" "$(init "$T/yok" "$T/yok-brain")" "Workspace klasörü yok"
init "$B" "$B/second-brain" > /dev/null; init "$B/kredi" "$B/kredi-brain" > /dev/null
[ "$(wc -l < "$T/config/workspaces.tsv" | tr -d ' ')" = 3 ] && ok || no "üç kayıt" "$(cat "$T/config/workspaces.tsv")"

# Proje listesi
out=$(sh "$ROOT/scripts/find-projects.sh" "$A")
has "projeyi başlığıyla bulur" "$out" "$A/kredi	git	Kredi servisi: metin"
has "ikinci düzeydeki projeyi bulur" "$out" "$A/grup/bildirim	git"
has "derleme dosyasından tanır" "$out" "$A/kredi-eski	package.json"
hasnt "brain'i proje saymaz" "$out" "second-brain"
hasnt "boş klasörü proje saymaz" "$out" "/bos"

# Oturum başı
out=$(start "$A"); has "workspace'te index gelir" "$out" "benim notum"; has "brain yolu gelir" "$out" "$A/second-brain"; has "kilit yok" "$out" "Yok."
has "alt projede aynı brain" "$(start "$A/kredi/src")" "$A/second-brain"
has "en uzun eşleşme kazanır" "$(start "$B/kredi")" "$B/kredi-brain"
has "komşu workspace kendi brain'i" "$(start "$B")" "$B/second-brain"
has "yan klasördeki brain'in içinde de çalışır" "$(start "$B/kredi-brain")" "$B/kredi-brain"
empty "kayıtsız klasör sessiz" "$(start "$T/disari")"
empty "adı benzeyen klasör eşleşmez" "$(mkdir -p "$A-yedek"; start "$A-yedek")"
awk 'BEGIN { for (i = 0; i < 200; i++) print "- [Uzun satir](decisions/x.md): dolgu dolgu dolgu dolgu" }' >> "$B/second-brain/index.md"
out=$(start "$B"); has "büyük index yerine yol" "$out" "kendin oku"; [ "$(printf '%s' "$out" | wc -c)" -lt 9500 ] && ok || no "çıktı sınırı aşılmaz"
mv "$B/kredi-brain" "$B/tasindi"; has "taşınmış brain bildirilir" "$(start "$B/kredi")" "bulunamadı"; mv "$B/tasindi" "$B/kredi-brain"

# Kilit
printf '%s\r\ngrup/bildirim\n' "$A/core" >> "$A/second-brain/locked-projects.txt"
has "kilitli projede reddeder" "$(edit "$A/core/src/a.txt")" '"permissionDecision":"deny"'
has "göreli yolla kilit" "$(edit "$A/grup/bildirim/a.txt")" '"permissionDecision":"deny"'
has ".. ile dolaşan yol da reddedilir" "$(edit "$A/kredi/../core/a.txt")" '"permissionDecision":"deny"'
empty "kilitsiz projede izin" "$(edit "$A/kredi/a.txt" s2)"
empty "adı kilitliyle başlayan proje serbest" "$(edit "$A/core2/a.txt" s2)"
empty "diğer brain'in aynı adlı projesi serbest" "$(edit "$B/core/a.txt" s2)"
has "kilitliler oturum başında yazar" "$(start "$A")" "- $A/core"
if [ "$OS" = Windows_NT ]; then
  has "Windows'ta harf büyüklüğü fark etmez" "$(edit "$(printf '%s' "$A/core/a.txt" | sed 's|/core/|/CORE/|')")" '"permissionDecision":"deny"'
fi
grep -v core "$A/second-brain/locked-projects.txt" > "$T/l"; cat "$T/l" > "$A/second-brain/locked-projects.txt"
empty "satır silinince kilit hemen kalkar" "$(edit "$A/core/src/a.txt" s2)"
mv "$A/second-brain/locked-projects.txt" "$T/l"; has "kilit dosyası yoksa uyarır" "$(start "$A")" "UYARI"; mv "$T/l" "$A/second-brain/locked-projects.txt"

# Bitiş kontrolü
out=$(stop s2 false); has "değişiklikten sonra durdurur" "$out" '"decision":"block"'; has "brain yolu mesajda" "$out" "/second-brain"; hasnt "mesajda yer tutucu yok" "$out" "{{"
empty "aynı değişiklik için ikinci kez durdurmaz" "$(stop s2 false)"
edit "$A/kredi/a.txt" s3 > /dev/null; empty "kontrol turunda durdurmaz" "$(stop s3 true)"
empty "başka oturumun işareti etkilemez" "$(stop s4 false)"
edit "$A/second-brain/index.md" s5 > /dev/null; empty "yalnızca brain değiştiyse durdurmaz" "$(stop s5 false)"
edit "$T/disari/a.txt" s6 > /dev/null; empty "workspace dışı değişiklik durdurmaz" "$(stop s6 false)"
edit "$A/grup/bildirim/a.txt" s7 > /dev/null; empty "reddedilen düzenleme işaret bırakmaz" "$(stop s7 false)"

edit "$A/kredi/a.txt" s8 > /dev/null; stop s8 true > /dev/null; empty "kontrol turundaki değişiklik sonraki tura taşınmaz" "$(stop s8 false)"

# Terminalden yazma
for c in "cat > a.py <<'EOF'\\nx = 1\\nEOF" "sed -i 's/a/b/' x.py" "echo a >> x.txt" "cd kredi && python -B -c \\\"open('a','w')\\\"" "Set-Content a.txt x" "git diff | patch -p1"; do
  has "yazan komut işaret bırakır: $c" "$(marks "$c")" evet
done
for c in "ls -la 2>/dev/null" "python -m unittest 2>&1 | tail -5" "grep -rn 'a->b' . > /dev/null" "git status --short" "sed -n 1,5p x.py" "cat a.py"; do
  has "okuyan komut işaret bırakmaz: $c" "$(marks "$c")" hayır
done
has "brain'e yazan komut işaret bırakmaz" "$(marks "echo x >> second-brain/log.md")" hayır
has "brain klasöründeyken işaret bırakmaz" "$(marks "echo x >> log.md" "$A/second-brain")" hayır
has "kayıtsız klasörde işaret bırakmaz" "$(marks "echo x > a" "$T/disari")" hayır

echo "$pass geçti, $fail kaldı"
[ "$fail" = 0 ]
