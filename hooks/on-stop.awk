# Üç satır yazar: oturum kimliği, gereken kontrol (changed, read veya none) ve brain'in yolu.
{ input = input $0 "\n" }

END {
  session = session_key(input)
  if (session == "") exit
  marker = ENVIRON["STATE_DIR"] "/changed-" session
  changed = (getline brain < marker) > 0
  close(marker)

  # Son "#" satırından sonra okunan, daha önce kontrolden geçmemiş dosyaları brain başına say.
  reads = reads_file(session)
  open_n = 0
  while ((getline line < reads) > 0) {
    if (line != "#") { if (!(line in seen)) { seen[line] = 1; fresh[++open_n] = line } }
    else open_n = 0
  }
  close(reads)
  best = ""
  for (i = 1; i <= open_n; i++) {
    split(fresh[i], part, "\t")
    if (++count[part[1]] >= review_threshold() && best == "") best = part[1]
  }

  # Bu turu kontrolün kendisi başlattıysa yeniden durdurma; yoksa döngü olur.
  active = json_true(input, "stop_hook_active")
  if (open_n && (active || changed || best != "")) print "#" >> reads
  print session
  if (active) print "none"
  else if (changed) print "changed\n" brain
  else if (best != "") print "read\n" best
  else print "none"
}
