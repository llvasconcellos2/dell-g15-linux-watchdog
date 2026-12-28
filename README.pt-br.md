# Dell G15 5530 no Linux: watchdog que reinicia a máquina quando ela congela

[English version](README.md)

O Dell G15 5530 (Intel Core i7-13650HX) congelava por completo sob carga e só voltava pelo botão de energia. O watchdog que o Linux ativa por padrão, o `iTCO_wdt`, parecia funcionar, mas nunca reiniciava a máquina.

**A solução:** o notebook tem um segundo watchdog de hardware, o Intel OC Watchdog, com o identificador ACPI `INTC109C`. O driver dele, `intel_oc_wdt`, já vem no kernel, mas o do Fedora 45 ainda não reconhecia esse identificador. Dá para ligá-lo à mão, sem compilar nada e com o Secure Boot ligado.

Este repositório não resolve a causa dos congelamentos. Ele faz a máquina voltar sozinha depois de um. O que descobrimos sobre a causa está em [docs/travamentos.md](docs/travamentos.md).

## É o seu caso?

Rode o diagnóstico, que só lê e não precisa de `sudo`:

    bash watchdog/diagnostico.sh

Estes sinais indicam o mesmo problema:

- **O `iTCO_wdt` está `active`, mas o contador não anda.** A leitura repete o mesmo número (aqui, sempre 30).
- **Existe um `INTC109C` com status 15 e sem driver.**
- **O módulo reconhece só `INTC1099` e `INT3F0D`.** O `INTC109C` [entrou no código do kernel em dezembro de 2026](https://github.com/torvalds/linux/commit/3f27cde1da79). Com um kernel que já o traga, o driver assume o dispositivo sozinho.

## Instalação

    sudo bash watchdog/instalar.sh

O script instala o serviço `watchdog-dell`, que em todo boot:

1. manda o `intel_oc_wdt` assumir o `INTC109C`, pelo `driver_override`;
2. põe o prazo em 60 segundos;
3. renova o watchdog a cada 5 segundos, com prioridade de tempo real e sem ir para o swap.

Ele também tira do systemd o watchdog antigo (`RuntimeWatchdogSec=off`). Se a máquina congelar, a renovação para, e o hardware a reinicia em até 1 minuto.

Para desfazer:

    sudo bash watchdog/instalar.sh tirar

> **Suspensão:** neste notebook ela está desativada, e não a testamos com o watchdog. O driver do kernel 7.3.11 não para a contagem durante a suspensão, e num Dell XPS 13 isso [reiniciou a máquina](https://github.com/torvalds/linux/commit/dd8680d5dc1d). Se você suspende o notebook, espere um kernel com essa correção.

## Como testar

O teste derruba o kernel de propósito. **É um desligamento brusco:** salve tudo antes.

    sudo sh -c "sync; sysctl kernel.panic=0; echo c > /proc/sysrq-trigger"

O `kernel.panic=0` impede o kernel de se reiniciar sozinho, de modo que só o watchdog pode trazer a máquina de volta. A mudança some no boot seguinte. Se ela não voltar em 3 minutos, segure o botão.

## O que foi provado

| Situação | Resultado |
| --- | --- |
| Pânico provocado, com o `iTCO_wdt` (30 s) | Não reiniciou em mais de 5 minutos. Foi preciso usar o botão |
| Pânico provocado, com o `intel_oc_wdt` renovado pelo systemd (30 s) | Voltou à rede sozinho, em 37 segundos |
| Serviço `watchdog-dell` (60 s) | Instalado e ativo. Não repetimos o pânico com ele |
| Congelamento espontâneo, com o `intel_oc_wdt` | Ainda não aconteceu |

Um pânico provocado não é igual a um congelamento por defeito de hardware. O watchdog deve agir nos dois, porque só depende de a renovação parar, mas o segundo caso não foi visto.

## Ambiente

Dell G15 5530, BIOS 1.38.0, Intel Core i7-13650HX com os núcleos E desligados na BIOS, chipset HM770, Fedora 45, kernel 7.3.11-300.fc45, systemd 262, Secure Boot ligado, dezembro de 2026. Não testamos em outra máquina.

## Conteúdo

| Caminho | O que é |
| --- | --- |
| [docs/watchdog.md](docs/watchdog.md) | A investigação do watchdog, passo a passo, com os erros que cometemos |
| [docs/travamentos.md](docs/travamentos.md) | O histórico dos congelamentos e o que foi testado |
| [docs/maquina-de-testes.md](docs/maquina-de-testes.md) | Como preparamos o notebook para rodar testes por SSH, e as ventoinhas |
| `watchdog/` | Diagnóstico, serviço e instalador |
| `extras/` | Controle das ventoinhas e configuração de pânico do kernel |

## Licença

[MIT](LICENSE)
