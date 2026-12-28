# A investigação do watchdog

Tudo aconteceu em 28/12/2026.

## 1. O watchdog padrão parecia certo

O systemd estava com `RuntimeWatchdogSec=30s`, e o log do boot não mostrava erro:

    iTCO_wdt iTCO_wdt: Found a Intel PCH TCO device (Version=6, TCOBASE=0x0400)
    iTCO_wdt iTCO_wdt: initialized. heartbeat=30 sec (nowayout=0)
    systemd[1]: Using hardware watchdog /dev/watchdog0: 'iTCO_wdt', version 6.
    systemd[1]: Watchdog running with a hardware timeout of 30s.

O `/sys/class/watchdog/watchdog0/state` dizia `active`.

## 2. Ele não reiniciou a máquina

Com a CPU sob carga, provocamos um pânico com `kernel.panic=0`, para o kernel não se reiniciar sozinho. A máquina parou: sem rede, sem teclado, com a luz do Caps Lock acesa. Mais de 5 minutos depois, continuava parada, e voltou só pelo botão.

O registro do pânico estava salvo no `efi_pstore`. Isso mostrou que o pânico aconteceu e que o pstore funciona quando o kernel percebe o erro.

## 3. O contador estava parado

Com o watchdog ativo, lemos o `timeleft` a cada 2 segundos, por 22 segundos:

    30 30 30 30 30 30 30 30 30 30 30

O systemd renova o watchdog mais ou menos a cada 15 segundos, e o número deveria cair entre uma renovação e outra. No `iTCO_wdt`, o `timeleft` é lido do registrador do hardware: o contador não andava.

**Não sabemos por quê.** A suspeita é o firmware, mas não a confirmamos. Com o Secure Boot ligado, o kernel fica em modo `integrity`, que bloqueia a leitura dos registradores por `/dev/port`.

## 4. O segundo watchdog

Os processadores Intel dessa geração têm outro watchdog, o OC Watchdog, com o driver `intel_oc_wdt` no kernel. A orientação que encontramos era procurar na ACPI os identificadores `INTC1099` ou `INT3F0D`, e nenhum dos dois existia. Mas havia este:

    INTC109C:00  status=15  path=\_SB_.PC00.LPCB.CWDT

`CWDT` é o mesmo objeto da ACPI, com outro identificador. O [commit 3f27cde1da79](https://github.com/torvalds/linux/commit/3f27cde1da79) do kernel, de 14/12/2026, explica: conforme o processador, o firmware escolhe `INTC1099` ou `INTC109C`, e os dois usam o mesmo registrador. O autor testou num Lenovo com processador Raptor Lake e Fedora 45.

O kernel instalado, 7.3.11, não tinha esse commit. O `modprobe intel_oc_wdt` sozinho carregaria o módulo sem ligar nada.

## 5. A ligação à mão

O barramento `platform` do Linux aceita um `driver_override`: com ele, o kernel ignora a lista de identificadores e entrega o dispositivo ao driver escolhido. O módulo continua sendo o do Fedora, assinado, e por isso o Secure Boot não atrapalha.

    echo intel_oc_wdt > /sys/bus/platform/devices/INTC109C:00/driver_override
    modprobe intel_oc_wdt

O driver assumiu o dispositivo, e apareceu o `/dev/watchdog1`.

## 6. A prova

Com o systemd renovando o watchdog novo e prazo de 30 segundos:

| Hora | O que aconteceu |
| --- | --- |
| 12:11:42 | Watchdog ligado |
| 12:12:05 | Pânico provocado, com `kernel.panic=0` e registro no pstore |
| 12:12:07 | A máquina some da rede |
| 12:12:30 | O kernel já está iniciando de novo |
| 12:12:42 | De volta à rede, sem ninguém tocar nela |

Numa tentativa anterior, às 12:05, a máquina também voltou sozinha. Mas o comando não ficou no log e não houve registro no pstore, e por isso repetimos.

## 7. O serviço definitivo

O systemd renova o watchdog na metade do prazo. Preferimos mais folga, porque um reinício à toa no meio de um trabalho longo custa caro: o `watchdog-dell` usa prazo de 60 segundos e renova a cada 5. O preço é demorar até 30 segundos a mais para voltar de um congelamento.

## O que aprendemos

- **`state=active` não prova que o watchdog funciona.** Só o teste com pânico e `kernel.panic=0` prova.
- **O `timeleft` tem duas origens.** Se o driver sabe ler o hardware, como o `iTCO_wdt`, o número vem dele. Se não sabe, como o `intel_oc_wdt`, o kernel [estima pelo tempo desde a última renovação](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/tree/drivers/watchdog/watchdog_dev.c?h=v7.3.11#n428). Nesse caso o número sempre desce, e não prova nada.
- **Vale olhar todos os identificadores da ACPI,** e não só os que o driver conhece: `for d in /sys/bus/acpi/devices/*; do echo "$(cat $d/hid 2>/dev/null) $(cat $d/path 2>/dev/null)"; done | grep -i wdt`.
- **Pstore vazio também informa,** desde que ele já tenha sido testado: o kernel provavelmente não chegou ao pânico.
