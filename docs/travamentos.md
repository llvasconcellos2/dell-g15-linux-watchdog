# Os congelamentos

**A causa não foi encontrada.** Este é o registro do que aconteceu e do que foi testado, em dezembro de 2026.

## Sintomas

- A imagem para, às vezes com a tela interna embaralhada. O teclado não responde, nem a luz do Caps Lock.
- Quase sempre só volta pelo botão. O log para sem erro nenhum.
- Acontece com a CPU sob carga pesada (testes no navegador, com vários processos) e, mais raramente, sem carga.
- Aconteceu no Windows 11 e no Linux.
- Quando o notebook era novo, jogos o travavam. Parou ao desligar o "OverClocking feature" na BIOS, que continua desligado.

## O que foi testado

| Teste ou mudança | Resultado |
| --- | --- |
| Memória | Um dos dois pentes tinha defeito e foi retirado. Os congelamentos continuaram com o outro, que passou em 3 passadas do Memtest86+ |
| Diagnóstico completo da Dell (ePSA) | Passou em tudo. O processador só chegou a 76 °C, bem menos que na carga real |
| Discos | Sem defeito |
| Vídeo híbrido desligado na BIOS | Congelou |
| Núcleos E desligados | 78 minutos de carga sem congelar; religados, congelou em 48 segundos. Mas depois congelou também com eles desligados |
| **Turbo desligado** | Não congelou mais |
| Sistema reinstalado, com o turbo ligado de novo | 3h57 de carga pesada sem congelar, em dois trechos (2h47 e 1h10) |

Entre os congelamentos e o último teste mudaram várias coisas ao mesmo tempo: Fedora instalado do zero, sem o driver da NVIDIA (em uso o `nouveau`), BIOS de 1.37.0 para 1.38.0 e ventoinhas no máximo. Não dá para dizer qual delas ajudou, nem que o problema acabou.

## Leitura atual

A hipótese principal é instabilidade em frequência ou potência alta. Ela combina com o efeito do overclocking, do turbo e dos núcleos E, e com o log que para sem erro. Calor sozinho não explica: houve rodadas inteiras a 100 °C sem congelar. **Não está provada.**

## Desligar o turbo

Vale até o próximo boot:

    echo 1 | sudo tee /sys/devices/system/cpu/intel_pstate/no_turbo

Para deixar fixo, grave o valor num serviço que rode depois do `tuned`: o perfil `balanced` dele traz `boost=1` e pode religar o turbo.

## Guardar o erro do próximo congelamento

- **Pstore:** no Fedora, a gravação vem desligada. Para ligar, com reinício depois:

      sudo grubby --update-kernel=ALL --args="efi_pstore.pstore_disable=0"

  O registro aparece em `/var/lib/systemd/pstore` no boot seguinte.
- **Pânico nos erros que o kernel percebe:** copie `extras/90-travamento.conf` para `/etc/sysctl.d/`.
- **Depois de um congelamento:** `sudo ls -R /var/lib/systemd/pstore` e `journalctl -b -1 -n 50`.
