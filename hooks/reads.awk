# İncelenen proje dosyalarının kaydı: <STATE_DIR>/read-<oturum>, satır başına "brain<TAB>dosya".
# "#" satırı, oraya kadar olanların kontrolden geçtiğini gösterir. Dosyaya yalnızca ekleme yapılır; aynı anda çalışan
# hook'lar birbirinin satırını ezmez.

# Kontrolü başlatan yeni dosya sayısı. Denemelerde inceleme isteklerinde en az 5, küçük soruların çoğunda en çok 2 dosya
# okundu. Gerekçe: docs/, 14. bölüm.
function review_threshold() { return 3 }

function session_key(input,    s) {
  s = json_str(input, "session_id")
  gsub(/[^A-Za-z0-9_-]/, "", s)
  return s
}

function reads_file(session) { return ENVIRON["STATE_DIR"] "/read-" session }

# Dosyayı kaydeder. Workspace dışındaki ve brain'deki dosyalar inceleme sayılmaz.
function note_read(path, session,    entry) {
  if (session == "") return
  entry = find_entry(path)
  if (!entry || is_under(path, reg_brain[entry])) return
  print norm(reg_brain[entry]) "\t" path_key(path) >> reads_file(session)
}

# Kaç dosya okunduğu komuttan bilinemiyorsa (kredi/*.py) eşik kadar sayılır.
function note_many(path, session,    i) {
  for (i = 1; i <= review_threshold(); i++) note_read(path "/*" i, session)
}

# --- Terminalden okuma ---
# Agent dosyaları sık sık "for f in a b; do cat $f; done" gibi komutlarla okur. Burada kabuk taklit edilmez; yalnızca
# yaygın kalıplar tanınır. Kaçan veya fazladan sayılan bir dosya, en çok bir kontrolü geciktirir veya öne alır.

function is_reader(word) {
  sub(/^.*\//, "", word)
  return tolower(word) ~ /^(cat|bat|head|tail|less|more|nl|sed|get-content|gc|type)$/
}

function reads_something(c) {
  return tolower(c) ~ /(^|[^a-z0-9_.\/-])(cat|bat|head|tail|less|more|nl|sed|get-content|gc|type)([ \t\n;|)]|$)/
}

# Dosyaya yazılan metin (<<EOF ... EOF) komut değildir.
function without_heredocs(c,    n, i, lines, out, tag) {
  n = split(c, lines, "\n")
  out = ""; tag = ""
  for (i = 1; i <= n; i++) {
    if (tag != "") {
      sub(/^[ \t]+/, "", lines[i])
      if (lines[i] == tag) tag = ""
      continue
    }
    out = out lines[i] "\n"
    if (lines[i] !~ /<<</ && match(lines[i], /<<-?[ \t]*["'\\]?[A-Za-z_]+/)) {
      tag = substr(lines[i], RSTART, RLENGTH)
      gsub(/[^A-Za-z_]/, "", tag)
    }
  }
  return out
}

# Tırnak içindeki boşluk ve ayraçları gizler, tırnakları kaldırır.
function hide_quoted(c, quote,    n, i, parts, out) {
  n = split(c, parts, quote)
  out = parts[1]
  for (i = 2; i <= n; i++) {
    if (i % 2 == 0) { gsub(/[ \t]/, "\001", parts[i]); gsub(/[;|&()\n]/, "\002", parts[i]) }
    out = out parts[i]
  }
  return out
}

# "kredi/{a.py,b.py}" ve "a.py,b.py" yazımlarını tek tek dosyalara ayırır.
function note_word(word, dir, session, brain_named,    open_at, close_at, head, tail, items, n, i, path, base) {
  gsub(/\001/, " ", word)
  open_at = index(word, "{"); close_at = index(word, "}")
  head = ""; tail = ""
  if (open_at && close_at > open_at && substr(word, open_at - 1, 1) != "$") {
    head = substr(word, 1, open_at - 1); tail = substr(word, close_at + 1)
    word = substr(word, open_at + 1, close_at - open_at - 1)
  }
  n = split(word, items, ",")
  for (i = 1; i <= n; i++) {
    path = head items[i] tail
    base = path
    if (is_windows()) gsub(/\\/, "/", base)
    sub(/^.*\//, "", base)
    # Yalnızca dosyaya benzeyenler: uzantısı olan, "*" içeren veya bilinen uzantısız adlar.
    if (base !~ /^[^*]*\.[A-Za-z][A-Za-z0-9]*$/ && base !~ /^[^ ]*\*[^ ]*$/ && base !~ /^(Dockerfile|Makefile|Jenkinsfile)$/) continue
    if (path ~ /\$/) {
      # Değişkenin değeri bilinmiyor. Komutta brain'in adı geçiyorsa brain okunuyor olabilir, sayma.
      if (brain_named) continue
      sub(/^.*\$[A-Za-z_{}()]*\/?/, "", path)
    }
    if (!is_absolute(path)) { if (dir == "") continue; path = dir "/" path }
    if (path ~ /\*/) note_many(path, session)
    else note_read(path, session)
  }
}

function note_command_reads(command, cwd, session,    c, segs, n, i, j, k, words, first, dir, entry, name, brain_named, pending, has_file, listing, reader) {
  c = without_heredocs(command)
  if (!reads_something(c)) return
  c = hide_quoted(hide_quoted(substr(c, 1, 4000), "\""), "'")
  gsub(/[0-9&]?>>?[ \t]*(&[0-9]|[^ \t\n;|&)]+)/, " ", c)   # yönlendirme hedefi okunan dosya değildir

  entry = find_entry(cwd)
  name = entry ? norm(reg_brain[entry]) : ""
  sub(/^.*\//, "", name)
  brain_named = name != "" && index(c, name) > 0

  dir = cwd; pending = 0; listing = ""
  n = split(c, segs, /[;|&()\n]+/)
  for (i = 1; i <= n; i++) {
    k = split(segs[i], words, /[ \t]+/)
    for (j = 1; j <= k && (words[j] == "" || words[j] ~ /^(do|then|else|time|while|\{|!)$/); j++) ;
    if (j > k) continue
    first = words[j]

    if (first ~ /^(cd|pushd|Set-Location)$/) {
      for (j++; j < k && words[j] ~ /^-/; j++) ;
      gsub(/\001/, " ", words[j])
      if (words[j] ~ /\$/) dir = ""
      else dir = is_absolute(words[j]) ? words[j] : dir "/" words[j]
    } else if (first == "for") {
      # Döngüdeki dosyalar ancak içeride okunursa sayılır.
      for (j++; j <= k; j++) loop_word[++pending] = words[j]
      loop_dir = dir
    } else if (first == "find" || first ~ /^(ls|git|rg|grep|Get-ChildItem|gci|dir)$/) {
      listing = first == "find" && words[j + 1] !~ /^-/ && words[j + 1] != "" ? words[j + 1] : "."
      for (reader = 0; j <= k; j++) if (words[j] == "-exec" && is_reader(words[j + 1])) reader = 1
      if (first == "find" && reader && !brain_named) note_many(dir "/" listing, session)
    } else if (first == "xargs") {
      for (reader = 0; j <= k; j++) if (is_reader(words[j])) reader = 1
      if (reader && dir != "" && !brain_named) note_many(dir "/" (listing == "" ? "." : listing), session)
    } else if (is_reader(first)) {
      if (first ~ /sed$/) {
        for (j++; j <= k && words[j] ~ /^-/; j++) if (words[j] ~ /^-[A-Za-z]*i/) break
        if (words[j] ~ /^-/) continue   # sed -i okumaz, yazar
      }
      for (j++; j <= k; j++) {
        if (words[j] == "" || words[j] ~ /^-/) continue
        if (words[j] ~ /^\$\{?[A-Za-z_]+\}?$/ && pending) {
          for (; pending > 0; pending--) note_word(loop_word[pending], loop_dir, session, brain_named)
        } else note_word(words[j], dir, session, brain_named)
      }
    }
  }
}
