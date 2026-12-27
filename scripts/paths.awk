# Kurulum betiklerinin yol soruları. hooks/lib.awk ile birlikte çalışır.
BEGIN {
  cmd = ENVIRON["CMD"]; a = ENVIRON["A"]; b = ENVIRON["B"]
  if (cmd == "under") print is_under(a, b) ? 1 : 0
  if (cmd == "same") print path_key(a) == path_key(b) ? 1 : 0
  if (cmd == "brain-of") {
    load_registry(ENVIRON["REGISTRY"])
    for (i = 1; i <= reg_n; i++) if (path_key(reg_ws[i]) == path_key(a)) { print norm(reg_brain[i]); break }
  }
}
