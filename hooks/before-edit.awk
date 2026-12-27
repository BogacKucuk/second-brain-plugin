{ input = input $0 "\n" }

END {
  file = json_str(input, "file_path")
  if (file == "") file = json_str(input, "notebook_path")
  if (file == "") exit
  if (!is_absolute(file)) file = json_str(input, "cwd") "/" file

  load_registry(ENVIRON["REGISTRY"])
  entry = find_entry(file)
  if (!entry) exit
  if (is_under(file, reg_brain[entry])) exit

  locked = locked_root(file, entry)
  if (locked != "") {
    reason = "Bu proje kilitli, yalnızca okunabilir: " locked "\n" \
      "Dosyayı terminal komutuyla da değiştirme. Sorunun nerede olduğunu ve önerdiğin değişikliği kullanıcıya anlat. " \
      "Değişiklik burada yapılacaksa kilidin kaldırılmasını kullanıcıya sor; onayı olmadan locked-projects.txt dosyasını değiştirme."
    printf "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"%s\"}}\n", json_escape(reason)
    exit
  }

  session = json_str(input, "session_id")
  gsub(/[^A-Za-z0-9_-]/, "", session)
  if (session != "") print norm(reg_brain[entry]) > (ENVIRON["STATE_DIR"] "/changed-" session)
}
