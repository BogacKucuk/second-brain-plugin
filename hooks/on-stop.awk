# İlk satır oturum kimliği, ikinci satır bu turu kontrolün kendisinin başlatıp başlatmadığı (1 veya 0).
{ input = input $0 "\n" }
END {
  session = json_str(input, "session_id")
  gsub(/[^A-Za-z0-9_-]/, "", session)
  print session
  print json_true(input, "stop_hook_active") ? 1 : 0
}
