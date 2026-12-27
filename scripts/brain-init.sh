#!/bin/sh
# Brain klasörünü oluşturur ve workspace'e bağlar. Var olan hiçbir dosyanın üzerine yazmaz;
# ikinci kez çalıştırılırsa yalnızca eksikleri tamamlar.
#
# Kullanım: sh brain-init.sh <workspace klasörü> <brain klasörü> [not dili]
LC_ALL=C; export LC_ALL
ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
CONFIG_DIR="${SECOND_BRAIN_CONFIG_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/second-brain}"
REGISTRY="$CONFIG_DIR/workspaces.tsv"; export REGISTRY

die() { echo "HATA: $*" >&2; exit 1; }
# Git Bash'te "C:/..." biçimini, diğer sistemlerde gerçek yolu verir.
real_dir() { (cd "$1" 2>/dev/null || exit 1; if [ "$OS" = Windows_NT ]; then pwd -W; else pwd -P; fi); }
ask_path() { CMD=$1 A=$2 B=$3 awk -f "$ROOT/hooks/lib.awk" -f "$ROOT/scripts/paths.awk"; }

[ $# -ge 2 ] || die "Kullanım: brain-init.sh <workspace klasörü> <brain klasörü> [not dili]"
workspace=$(real_dir "$1") || die "Workspace klasörü yok: $1"
parent=$(real_dir "$(dirname "$2")") || die "Brain'in üst klasörü yok: $(dirname "$2")"
brain="${parent%/}/$(basename "$2")"
lang=${3:-Türkçe}
today=$(date +%Y-%m-%d)

[ "$(ask_path same "$workspace" "$brain")" = 0 ] || die "Brain, workspace'in kendisi olamaz."

known=$([ -f "$REGISTRY" ] && ask_path brain-of "$workspace")
if [ -n "$known" ] && [ "$(ask_path same "$known" "$brain")" = 0 ]; then
  die "Bu workspace zaten başka bir brain'e bağlı: $known. Değiştirmek için $REGISTRY dosyasındaki satırı düzelt."
fi

# Brain bir proje reposunun içine kurulmaz: dosyaları o reponun değişikliği gibi görünür ve paylaşılabilir.
if [ ! -e "$brain/.git" ]; then
  repo=$(git -C "$parent" rev-parse --show-toplevel 2>/dev/null)
  if [ -n "$repo" ] && [ "$(ask_path under "$repo" "$workspace")" = 1 ]; then
    die "Brain bir git reposunun içinde kalıyor: $repo. Yanına kur, örneğin: $workspace-brain"
  fi
fi

[ -e "$brain" ] && [ ! -d "$brain" ] && die "Bu ad bir dosyaya ait: $brain"
if [ -d "$brain" ] && [ ! -f "$brain/index.md" ] && [ -n "$(ls -A "$brain")" ]; then
  die "Klasör dolu ama brain değil (index.md yok): $brain. Başka bir yer seç."
fi

echo "Workspace: $workspace"
echo "Brain:     $brain"
for f in CLAUDE.md index.md log.md locked-projects.txt projects/system-map.md \
         decisions/.gitkeep knowledge/.gitkeep raw/.gitkeep; do
  if [ -e "$brain/$f" ]; then
    echo "  var, dokunulmadı: $f"
  else
    mkdir -p "$(dirname "$brain/$f")" || die "Oluşturulamadı: $brain/$f"
    LANGUAGE_NAME=$lang TODAY=$today awk '
      function fill(s, mark, value,    at) {
        at = index(s, mark)
        return at ? substr(s, 1, at - 1) value substr(s, at + length(mark)) : s
      }
      { sub(/\r$/, ""); print fill(fill($0, "{{DIL}}", ENVIRON["LANGUAGE_NAME"]), "{{TARIH}}", ENVIRON["TODAY"]) }
    ' "$ROOT/templates/$f" > "$brain/$f" || die "Yazılamadı: $brain/$f"
    echo "  oluşturuldu: $f"
  fi
done

if [ -e "$brain/.git" ]; then echo "  var, dokunulmadı: git reposu"
elif git init -q "$brain" 2>/dev/null; then echo "  oluşturuldu: git reposu (commit yok, uzak adres yok)"
else echo "  UYARI: git init yapılamadı; brain git olmadan da çalışır"
fi

if [ -n "$known" ]; then
  echo "Kayıt: zaten vardı ($REGISTRY)"
else
  mkdir -p "$CONFIG_DIR" || die "Oluşturulamadı: $CONFIG_DIR"
  # Elle düzenlenmiş dosyanın son satırı yarım kaldıysa yeni kayıt ona yapışmasın.
  [ -s "$REGISTRY" ] && [ -n "$(tail -c 1 "$REGISTRY")" ] && echo >> "$REGISTRY"
  printf '%s\t%s\n' "$workspace" "$brain" >> "$REGISTRY" || die "Yazılamadı: $REGISTRY"
  echo "Kayıt: eklendi ($REGISTRY)"
fi
