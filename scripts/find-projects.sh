#!/bin/sh
# Workspace'teki projeleri listeler; hiçbir dosyayı değiştirmez.
# Çıktı: yol<TAB>nasıl tanındı<TAB>README'nin başlığı ve ilk cümlesi
#
# Kullanım: sh find-projects.sh <workspace klasörü>
LC_ALL=C; export LC_ALL
cd "${1:-.}" 2>/dev/null || { echo "HATA: klasör yok: $1" >&2; exit 1; }
if [ "$OS" = Windows_NT ]; then base=$(pwd -W); else base=$(pwd -P); fi

kind_of() {
  [ -e "$1/.git" ] && { echo git; return; }
  for f in pom.xml build.gradle build.gradle.kts package.json go.mod Cargo.toml pyproject.toml requirements.txt \
           composer.json Gemfile CMakeLists.txt Makefile; do
    [ -f "$1/$f" ] && { echo "$f"; return; }
  done
  for f in "$1"/*.sln "$1"/*.slnx "$1"/*.csproj; do [ -f "$f" ] && { basename "$f"; return; }; done
}
title_of() {
  for f in "$1"/README.md "$1"/readme.md "$1"/README "$1"/README.txt; do
    [ -f "$f" ] && {
      awk '{ sub(/\r$/, ""); gsub(/\t/, " "); sub(/^#+[ ]*/, "") }
           /[^ ]/ && !/^(\[?!\[|<|---|```)/ { out = out (n ? ": " : "") substr($0, 1, 200); if (++n == 2) exit }
           END { print out }' "$f"
      return
    }
  done
}
show() { printf '%s\t%s\t%s\n' "$base${1#.}" "$2" "$(title_of "$1")"; }

# Workspace'in kendisi tek bir repoysa proje odur.
if [ -e ./.git ]; then show . git; exit 0; fi
for d in ./*/; do
  d=${d%/}
  [ -d "$d" ] || continue
  case "$d" in ./node_modules|./target|./build|./dist) continue;; esac
  [ -f "$d/locked-projects.txt" ] && continue   # brain'in kendisi
  kind=$(kind_of "$d")
  if [ -n "$kind" ]; then show "$d" "$kind"; continue; fi
  for s in "$d"/*/; do
    s=${s%/}
    [ -d "$s" ] || continue
    [ -f "$s/locked-projects.txt" ] && continue
    kind=$(kind_of "$s")
    [ -n "$kind" ] && show "$s" "$kind"
  done
done
exit 0
