#!/usr/bin/env bash
# Deixa o watchdog Intel OC (ACPI INTC109C) ligado em todo boot.
# Uso: sudo bash watchdog/instalar.sh          instala
#      sudo bash watchdog/instalar.sh tirar    desfaz
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Rode com sudo."; exit 1; }
aqui=$(dirname "$(readlink -f "$0")")
conf=/etc/systemd/system.conf.d/99-watchdog-dell.conf
if [ "${1:-}" = tirar ]; then
  systemctl disable --now watchdog-dell.service || true
  rm -f /etc/systemd/system/watchdog-dell.service /usr/local/sbin/watchdog-dell "$conf"
  systemctl daemon-reexec
  echo "Watchdog removido."
  exit 0
fi
[ -e /sys/bus/platform/devices/INTC109C:00 ] || { echo "O dispositivo INTC109C não existe nesta máquina."; exit 1; }

install -m 755 "$aqui/watchdog-dell" /usr/local/sbin/watchdog-dell
install -m 644 "$aqui/watchdog-dell.service" /etc/systemd/system/watchdog-dell.service
# O systemd larga o iTCO_wdt, que não conta neste notebook.
mkdir -p "$(dirname "$conf")"
printf '[Manager]\nRuntimeWatchdogSec=off\n' > "$conf"
if command -v restorecon >/dev/null; then
  restorecon /usr/local/sbin/watchdog-dell /etc/systemd/system/watchdog-dell.service "$conf"
fi
systemctl daemon-reexec
systemctl enable watchdog-dell.service
systemctl restart watchdog-dell.service
sleep 7
systemctl is-enabled watchdog-dell
systemctl is-active watchdog-dell
journalctl -u watchdog-dell -n 4 --no-pager -o cat
