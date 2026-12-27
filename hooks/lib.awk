# Hook'ların ve kurulum betiğinin ortak işlevleri. Yalnızca POSIX awk kullanılır:
# macOS, Debian (mawk), Alpine (busybox) ve Git for Windows (gawk) aynı dosyayı çalıştırır.

# JSON metnindeki ilk "key":"değer" alanını döner. Dosya içeriğindeki tırnaklar JSON'da
# kaçışlı (\") olduğu için bu kalıp yalnızca gerçek alanlarla eşleşir.
function json_str(s, key,    rest, out, c) {
  if (!match(s, "\"" key "\"[ \t]*:[ \t]*\"")) return ""
  rest = substr(s, RSTART + RLENGTH)
  out = ""
  while (match(rest, /["\\]/)) {
    out = out substr(rest, 1, RSTART - 1)
    if (substr(rest, RSTART, 1) == "\"") return out
    c = substr(rest, RSTART + 1, 1)
    if (c == "n") c = "\n"
    else if (c == "t") c = "\t"
    else if (c == "r") c = "\r"
    out = out c
    rest = substr(rest, RSTART + 2)
  }
  return out
}

function json_true(s, key) {
  return match(s, "\"" key "\"[ \t]*:[ \t]*true") > 0
}

function json_escape(s,    i, c, out) {
  out = ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == "\\" || c == "\"") out = out "\\" c
    else if (c == "\n") out = out "\\n"
    else if (c == "\t") out = out "\\t"
    else if (c != "\r") out = out c
  }
  return out
}

function is_windows() { return ENVIRON["OS"] == "Windows_NT" }

function is_absolute(p) { return p ~ /^[\/\\]/ || p ~ /^[A-Za-z]:/ }

# Yolu tek biçime getirir: eğik çizgi, "." ve ".." çözülmüş, sonda çizgi yok.
function norm(p,    lead, n, i, parts, out, depth, stack) {
  if (is_windows()) {
    gsub(/\\/, "/", p)
    if (p ~ /^\/[A-Za-z](\/|$)/) p = substr(p, 2, 1) ":" substr(p, 3)
  }
  lead = ""
  if (p ~ /^\/\/[^\/]/ && is_windows()) lead = "//"
  else if (p ~ /^\//) lead = "/"
  n = split(p, parts, "/")
  depth = 0
  for (i = 1; i <= n; i++) {
    if (parts[i] == "" || parts[i] == ".") continue
    if (parts[i] == "..") { if (depth > 0) depth--; continue }
    stack[++depth] = parts[i]
  }
  out = ""
  for (i = 1; i <= depth; i++) out = out (i > 1 ? "/" : "") stack[i]
  return lead out
}

# Karşılaştırma anahtarı. Windows'ta büyük-küçük harf farkı yok sayılır.
function path_key(p) { p = norm(p); return is_windows() ? tolower(p) : p }

function is_under(p, root) {
  p = path_key(p); root = path_key(root)
  if (root == "") return 0
  return p == root || index(p, root "/") == 1
}

# workspaces.tsv: satır başına "workspace<TAB>brain". Kayıt sayısını döner.
function load_registry(file,    line, a) {
  reg_n = 0
  while ((getline line < file) > 0) {
    sub(/\r$/, "", line)
    if (line == "" || line ~ /^#/) continue
    if (split(line, a, "\t") < 2 || a[1] == "" || a[2] == "") continue
    reg_n++
    reg_ws[reg_n] = a[1]
    reg_brain[reg_n] = a[2]
  }
  close(file)
  return reg_n
}

# Yolun ait olduğu kaydın sırası; en uzun eşleşme kazanır, yoksa 0.
function find_entry(p,    i, best, len) {
  best = 0; len = 0
  for (i = 1; i <= reg_n; i++) {
    if (is_under(p, reg_ws[i]) && length(norm(reg_ws[i])) > len) { best = i; len = length(norm(reg_ws[i])) }
    if (is_under(p, reg_brain[i]) && length(norm(reg_brain[i])) > len) { best = i; len = length(norm(reg_brain[i])) }
  }
  return best
}

# Dosya kilitli bir projedeyse o projenin yolunu döner.
function locked_root(p, entry,    file, line, root, found) {
  file = reg_brain[entry] "/locked-projects.txt"
  found = ""
  while ((getline line < file) > 0) {
    sub(/\r$/, "", line)
    gsub(/^[ \t]+|[ \t]+$/, "", line)
    if (line == "" || line ~ /^#/) continue
    root = is_absolute(line) ? line : reg_ws[entry] "/" line
    if (is_under(p, root)) { found = norm(root); break }
  }
  close(file)
  return found
}
