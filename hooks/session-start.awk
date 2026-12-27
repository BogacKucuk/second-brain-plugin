{ input = input $0 "\n" }
END {
  load_registry(ENVIRON["REGISTRY"])
  entry = find_entry(json_str(input, "cwd"))
  if (entry) { print norm(reg_ws[entry]); print norm(reg_brain[entry]) }
}
