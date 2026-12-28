# O notebook como máquina de testes

O notebook passou a rodar testes automatizados por SSH, a pedido de outro computador. Isto é o que foi preciso configurar.

## Preparação

| Configuração | Como |
| --- | --- |
| Nunca suspender | `systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target`, e `HandleLidSwitch=ignore` no `logind.conf` |
| Wi-Fi sem economia de energia | `wifi.powersave=2`, na seção `[connection]` de um arquivo em `/etc/NetworkManager/conf.d/` |
| Serviços do usuário sem login na tela | `loginctl enable-linger <usuário>` |
| Reiniciar sozinho num congelamento | `watchdog/instalar.sh` |

## Ventoinhas no máximo

O driver `alienware_wmi` expõe um reforço para cada ventoinha, de 0 a 255:

    sudo bash extras/ventoinhas.sh max
    sudo bash extras/ventoinhas.sh auto

As ventoinhas foram de um pico de 3.700 rpm para cerca de 5.100 rpm. Sob carga:

| | Automático | Máximo |
| --- | --- | --- |
| Temperatura média | 83 °C | 75 °C |
| Pico | 100 °C | 98 °C |
| Tempo a 98 °C ou mais | 4,6% | 0,2% |
| Frequência média | 3,9 GHz | 4,2 GHz |

A comparação é aproximada, porque as cargas não eram idênticas. Em 4 horas de carga com as ventoinhas no máximo, a média foi de 77 °C, com pico de 100 °C.

Preferimos isso ao modo de desempenho da Dell: o `tuned` acompanha a troca de modo e prende o processador na frequência máxima.

## Separar "a máquina caiu" de "o teste falhou"

Quando a conexão cai no meio de um teste, o computador que o pediu precisa saber o motivo:

1. Antes de começar, ele guarda o `/proc/sys/kernel/random/boot_id` do notebook, que muda a cada boot.
2. Se a conexão cai sem o código de saída do teste, ele tenta reconectar por alguns minutos.
3. Mesmo `boot_id`: só a rede caiu. Outro `boot_id`, ou nenhuma resposta: a máquina caiu, e a rodada não vale.

Com `ServerAliveInterval 15` no `~/.ssh/config`, o SSH percebe a queda em cerca de 1 minuto, em vez de ficar parado.

Os scripts que fazem isso não estão aqui, porque são específicos do projeto testado.
