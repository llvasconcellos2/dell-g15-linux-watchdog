# Dell G15 5530 on Linux: a watchdog that reboots the machine when it freezes

[Versão em português](README.pt-br.md). The detailed notes in `docs/` and the script messages are in Portuguese.

The Dell G15 5530 (Intel Core i7-13650HX) froze completely under load and only came back with the power button. The watchdog Linux enables by default, `iTCO_wdt`, looked fine but never rebooted the machine.

**The fix:** the laptop has a second hardware watchdog, the Intel OC Watchdog, exposed as ACPI ID `INTC109C`. Its driver, `intel_oc_wdt`, ships with the kernel, but the Fedora 45 build did not know that ID yet. You can bind it by hand, with no compiling and with Secure Boot on.

This repository does not fix the cause of the freezes. It makes the machine come back on its own after one.

## Is this your problem?

Run the diagnostic. It is read-only and needs no `sudo`:

    bash watchdog/diagnostico.sh

These signs point to the same problem:

- **`iTCO_wdt` is `active`, but its counter does not move.** `timeleft` keeps returning the same number (always 30 here).
- **There is an `INTC109C` device with status 15 and no driver.**
- **The module only lists `INTC1099` and `INT3F0D`.** `INTC109C` was [added to the kernel source in December 2026](https://github.com/torvalds/linux/commit/3f27cde1da79). A kernel that includes it binds the driver by itself.

To try it by hand, until the next boot:

    echo intel_oc_wdt | sudo tee /sys/bus/platform/devices/INTC109C:00/driver_override
    sudo modprobe intel_oc_wdt
    grep . /sys/class/watchdog/watchdog*/identity

## Install

    sudo bash watchdog/instalar.sh          # install
    sudo bash watchdog/instalar.sh tirar    # remove

It installs the `watchdog-dell` service. On every boot, the service binds the driver, sets a 60-second timeout and pings the watchdog every 5 seconds. It also takes the old watchdog away from systemd (`RuntimeWatchdogSec=off`). If the machine freezes, the pings stop and the hardware resets it within a minute.

> **Suspend:** it is disabled on this laptop, and we did not test it with the watchdog. The driver in kernel 7.3.11 does not stop the countdown during suspend, which [reset a Dell XPS 13](https://github.com/torvalds/linux/commit/dd8680d5dc1d). If you suspend your laptop, wait for a kernel with that fix.

## Test it

This crashes the kernel on purpose. **It is an unclean shutdown:** save your work first.

    sudo sh -c "sync; sysctl kernel.panic=0; echo c > /proc/sysrq-trigger"

`kernel.panic=0` keeps the kernel from rebooting itself, so only the watchdog can bring the machine back. The setting is gone after the next boot. If it is not back in 3 minutes, hold the power button.

## What was proven

| Scenario | Result |
| --- | --- |
| Forced panic, `iTCO_wdt` (30 s) | No reboot in over 5 minutes; needed the power button |
| Forced panic, `intel_oc_wdt` pinged by systemd (30 s) | Back on the network by itself in 37 seconds |
| `watchdog-dell` service (60 s) | Installed and active; we did not repeat the panic with it |
| Spontaneous freeze with `intel_oc_wdt` | Has not happened yet |

## A trap: `timeleft`

`iTCO_wdt` reads `timeleft` from the hardware, so a stuck value means something. `intel_oc_wdt` has no such read: the kernel estimates the value from the time of the last ping. It always goes down, even if the hardware is not counting. Only the crash test proves this watchdog works.

## Environment

Dell G15 5530, BIOS 1.38.0, Intel Core i7-13650HX with E-cores disabled in the BIOS, HM770 chipset, Fedora 45, kernel 7.3.11-300.fc45, systemd 262, Secure Boot on, December 2026. Not tested on any other machine.

## Contents

| Path | What it is |
| --- | --- |
| [docs/watchdog.md](docs/watchdog.md) | The watchdog investigation, step by step (Portuguese) |
| [docs/travamentos.md](docs/travamentos.md) | History of the freezes and what was tested; the cause is still unknown (Portuguese) |
| [docs/maquina-de-testes.md](docs/maquina-de-testes.md) | Setting the laptop up to run tests over SSH, and fan control (Portuguese) |
| `watchdog/` | Diagnostic, service and installer |
| `extras/` | Fan control and kernel panic settings |

## License

[MIT](LICENSE)
