#!/usr/bin/env bash
# Mostra os watchdogs da máquina. Só lê, não muda nada e não precisa de sudo.
echo "Modelo: $(cat /sys/class/dmi/id/product_name 2>/dev/null), BIOS $(cat /sys/class/dmi/id/bios_version 2>/dev/null)"
echo "Kernel: $(uname -r)"
echo "systemd usa: $(systemctl show -P WatchdogDevice), prazo $(systemctl show -P RuntimeWatchdogUSec)"

echo; echo "== Watchdogs registrados no kernel"
for w in /sys/class/watchdog/watchdog*; do
  [ -e "$w" ] || { echo "nenhum"; break; }
  echo "$(basename "$w"): $(cat "$w/identity"), $(cat "$w/state"), prazo de $(cat "$w/timeout") s"
done

echo; echo "== Watchdog Intel OC na ACPI (status 15 = presente e ativo)"
achou=
for d in /sys/bus/acpi/devices/{INTC109C,INTC1099,INT3F0D}:*; do
  [ -e "$d" ] || continue
  achou=1; n=$(basename "$d")
  driver=nenhum; l=/sys/bus/platform/devices/$n/driver
  [ -e "$l" ] && driver=$(basename "$(readlink "$l")")
  echo "$n: status $(cat "$d/status" 2>/dev/null), driver $driver"
done
[ -n "$achou" ] || echo "nenhum"
echo "O módulo deste kernel reconhece: $(modinfo -F alias intel_oc_wdt 2>/dev/null | tr '\n' ' ')"

echo; echo "== O contador anda? (leitura a cada 2 s, por 20 s)"
for w in /sys/class/watchdog/watchdog*; do
  [ -r "$w/timeleft" ] || { echo "$(basename "$w"): o driver não informa a contagem"; continue; }
  [ "$(cat "$w/state")" = active ] || { echo "$(basename "$w"): inativo, a leitura não diria nada"; continue; }
  printf '%s:' "$(basename "$w")"
  for _ in $(seq 10); do printf ' %s' "$(cat "$w/timeleft")"; sleep 2; done; echo
done
