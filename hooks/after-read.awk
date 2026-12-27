{ input = input $0 "\n" }

END {
  file = json_str(input, "file_path")
  if (file == "") exit
  if (!is_absolute(file)) file = json_str(input, "cwd") "/" file
  load_registry(ENVIRON["REGISTRY"])
  note_read(file, session_key(input))
}
