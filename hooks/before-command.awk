# Agent dosyaları terminalden de yazar (cat > dosya, sed -i). Komutun ne yaptığını kesin bilmek mümkün değil;
# burada yalnızca yazmaya benzeyen kalıplar aranır. Yanlış alarmın bedeli kısa bir ek kontroldür.
function writes_files(c) {
  gsub(/[0-9&]?>>?[ \t]*(&[0-9]|\/dev\/null|\$null|NUL)/, " ", c)
  if (c ~ /(^|[ \t\n0-9)"'])>>?[ \t]*[^ \t\n&=>|]/) return 1
  if (c ~ /(^|[;&|( \t\n])(sed|perl)[ \t][^|;\n]*-[A-Za-z]*i/) return 1
  if (c ~ /(^|[;&|( \t\n])(tee|mv|cp|patch)[ \t]/) return 1
  if (c ~ /git[ \t]+apply/) return 1
  if (c ~ /write_text|writeFile|open\([^)]*,[ \t]*["'][wa]/) return 1
  if (tolower(c) ~ /(set|add)-content|out-file|(new|move|copy)-item/) return 1
  return 0
}

{ input = input $0 "\n" }

END {
  command = json_str(input, "command")
  writes = writes_files(command)
  if (!writes && !reads_something(command)) exit

  load_registry(ENVIRON["REGISTRY"])
  cwd = json_str(input, "cwd")
  session = session_key(input)
  note_command_reads(command, cwd, session)

  if (!writes) exit
  entry = find_entry(cwd)
  if (!entry) exit

  # Brain'e yazan komut proje değişikliği sayılmaz.
  brain = norm(reg_brain[entry])
  name = brain
  sub(/^.*\//, "", name)
  if (is_under(cwd, brain) || index(command, name)) exit

  if (session != "") print brain > (ENVIRON["STATE_DIR"] "/changed-" session)
}
