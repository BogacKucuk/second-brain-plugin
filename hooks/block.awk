# stop-check.md metnini, brain'in yolunu yerleştirerek "durma, önce bunu yap" yanıtına çevirir.
{
  at = index($0, "{{BRAIN}}")
  if (at) $0 = substr($0, 1, at - 1) ENVIRON["BRAIN"] substr($0, at + 9)
  sub(/\r$/, "")
  text = text $0 "\n"
}
END { printf "{\"decision\":\"block\",\"reason\":\"%s\"}\n", json_escape(text) }
