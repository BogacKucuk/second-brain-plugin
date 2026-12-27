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
# Okunan dosyayı ve içeriğini hook'a Claude Code'un gönderdiği sırayla verir.
read_file() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Read","tool_input":{"file_path":"%s"},"tool_response":{"file":{"filePath":"x","content":"\\"file_path\\":\\"/baska\\""}}}' "$1" "$(js "$T")" "$(js "$2")" | sh "$ROOT/hooks/after-read.sh" 2>&1; }
reads() { s=$1; shift; for f in "$@"; do read_file "$s" "$f"; done; }
# Komutun kaç ayrı proje dosyası okuduğunun sayıldığını yazar.
counted() { rm -f "$T/data/read-c1"; cmd "$1" c1 "$2"; [ -f "$T/data/read-c1" ] && sort -u "$T/data/read-c1" | wc -l | tr -d ' ' || echo 0; }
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

# İnceleme kontrolü
has "okuma hook'u agent'ı bekletmez" "$(grep after-read "$ROOT/hooks/hooks.json")" '"async": true'
reads i1 "$A/kredi/a.py" "$A/kredi/b.py" "$A/kredi/c.py"; out=$(stop i1 false)
has "inceleme oturumu durdurur" "$out" '"decision":"block"'; has "inceleme metni gelir" "$out" "incelendi, değiştirilmedi"
has "incelemede brain yolu doğru" "$out" "$A/second-brain"; hasnt "incelemede yer tutucu yok" "$out" "{{"
empty "aynı inceleme için ikinci kez durdurmaz" "$(stop i1 false)"
reads i1 "$A/kredi/c.py" "$A/kredi/a.py" "$A/kredi/b.py"; empty "aynı dosyaları yeniden okumak durdurmaz" "$(stop i1 false)"
reads i1 "$A/kredi/d.py" "$A/kredi/e.py"; empty "iki yeni dosya durdurmaz" "$(stop i1 false)"
reads i1 "$A/kredi/f.py"; has "üçüncü yeni dosyada yeniden durdurur" "$(stop i1 false)" '"decision":"block"'
reads i2 "$A/kredi/a.py"; empty "tek dosyalık soru durdurmaz" "$(stop i2 false)"
reads i2 "$A/kredi/a.py" "$A/kredi/a.py" "$A/kredi/a.py"; empty "aynı dosyayı çok okumak durdurmaz" "$(stop i2 false)"
reads i2 "$A/kredi/b.py" "$A/kredi/c.py"; has "turlara yayılan inceleme durdurur" "$(stop i2 false)" '"decision":"block"'
printf '%s\n' "$A/core" >> "$A/second-brain/locked-projects.txt"
reads i3 "$A/core/a.py" "$A/core/b.py" "$A/core/c.py"; has "kilitli proje incelemesi durdurur" "$(stop i3 false)" "incelendi, değiştirilmedi"
reads i4 "$A/second-brain/index.md" "$A/second-brain/log.md" "$A/second-brain/projects/system-map.md" "$A/second-brain/CLAUDE.md"; empty "yalnızca brain okumak durdurmaz" "$(stop i4 false)"
reads i5 "$T/disari/a.py" "$T/disari/b.py" "$T/disari/c.py"; empty "kayıtsız klasörü okumak durdurmaz" "$(stop i5 false)"
[ -f "$T/data/read-i5" ] && no "kayıtsız klasörde iz bırakmaz" || ok
reads i6 "$A/kredi/a.py" "$A/kredi/b.py" "$B/second-brain/../servis/a.py" "$B/servis/b.py"; empty "iki işin dosyaları toplanmaz" "$(stop i6 false)"
reads i7 "$A/kredi/a.py" "$A/kredi/b.py" "$A/kredi/c.py"; edit "$A/kredi/a.py" i7 > /dev/null
out=$(stop i7 false); has "dosya değişen turda eski metin gelir" "$out" "proje dosyası değişti"; hasnt "iki kontrol birleşmez" "$out" "incelendi, değiştirilmedi"
empty "değişiklik kontrolünden sonra inceleme sorulmaz" "$(stop i7 false)"
reads i8 "$A/kredi/a.py" "$A/kredi/b.py" "$A/kredi/c.py"; empty "kontrol turunda inceleme durdurmaz" "$(stop i8 true)"
empty "kontrol turunda okunanlar sonraki tura taşınmaz" "$(stop i8 false)"
reads i9 "$A/kredi/a.py" "$A/kredi/b.py" "$A/kredi/c.py"; empty "başka oturumun okuması etkilemez" "$(stop i10 false)"

# Terminalden okuma: beklenen sayı, sonra komut
while IFS='|' read -r want c; do
  c=$(printf '%s' "$c" | sed 's/¦/|/g'); got=$(counted "$c")
  [ "$got" = "$want" ] && ok || no "komutta $want dosya sayılır: $c" "sayılan: $got"
done <<'EOF'
1|cat kredi/a.py
3|cat kredi/a.py kredi/b.py; head -40 kredi/c.py
3|cd kredi && for f in README.md a.py b.py; do echo \"== $f\"; cat -n \"$f\"; done
4|for f in kredi/{a.py,b.py} core/{a.py,b.py}; do cat \"$f\"; done
3|for d in kredi core; do for f in $d/*.py; do cat $f; done; done
3|find kredi -name '*.py' ¦ xargs cat
3|find kredi -name '*.py' -exec cat {} +
2|sed -n '1,20p' kredi/a.py && tail -5 kredi/b.py 2>/dev/null
2|Get-Content kredi/a.py,kredi/b.py
1|cat second-brain/index.md second-brain/log.md kredi/a.py
0|cat second-brain/*.md; cd second-brain && cat index.md log.md projects/system-map.md
0|B=$PWD/second-brain; cat $B/index.md $B/log.md $B/CLAUDE.md
0|ls kredi/*.py ¦ head -20
0|grep -rn foo kredi/a.py kredi/b.py kredi/c.py ¦ head -5
0|for f in a.py b.py c.py; do echo $f; done
0|python -m unittest kredi/test_a.py 2>&1 ¦ tail -5
0|cat > kredi/a.py <<'X'\ncat b.py c.py d.py\nX
0|sed -i 's/a/b/' kredi/a.py kredi/b.py kredi/c.py
EOF
has "boşluklu mutlak yol" "$(counted "cd \\\"$A/kredi\\\" && cat a.py \\\"$A/core/b.py\\\"")" 2
has "kayıtsız klasörde komut sayılmaz" "$(counted "cat a.py b.py c.py" "$T/disari")" 0
has "başka klasöre geçen komut sayılmaz" "$(counted "cd \\\"$T/disari\\\" && cat a.py b.py c.py")" 0
rm -f "$T/data"/read-*; cmd "for f in kredi/a.py kredi/b.py core/c.py; do cat \$f; done" i11
has "terminalden inceleme durdurur" "$(stop i11 false)" "incelendi, değiştirilmedi"

echo "$pass geçti, $fail kaldı"
[ "$fail" = 0 ]
