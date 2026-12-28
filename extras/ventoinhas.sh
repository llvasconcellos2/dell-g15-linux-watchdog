#!/usr/bin/bash
# Ventoinhas do Dell G15 no máximo ou no automático. Uso: sudo bash ventoinhas.sh max|auto
# Só mexe no reforço das ventoinhas: a potência do processador continua a mesma.
set -eu
case "${1:-}" in max) v=255 ;; auto) v=0 ;; *) echo "Uso: ventoinhas max|auto" >&2; exit 2 ;; esac
for h in /sys/class/hwmon/hwmon*; do
  read -r nome < "$h/name"
  [ "$nome" = alienware_wmi ] || continue
  echo "$v" > "$h/fan1_boost"
  echo "$v" > "$h/fan2_boost"
  exit 0
done
echo "Não achei o controle das ventoinhas." >&2
exit 1
