# GAS - Grupamento Anti-Supers

Action RPG roguelike 3D isométrico (Godot 4.8, GDScript) para PC e Android.

- Regras para quem programa (humano ou IA): [AGENTS.md](AGENTS.md)
- Design: [docs/gdd.md](docs/gdd.md)
- Registro de ajustes do combate: [docs/ajustes.md](docs/ajustes.md)
- Medições de desempenho: [docs/medicoes.md](docs/medicoes.md)
- O que falta em relação ao GDD: [docs/levantamento.md](docs/levantamento.md)

## Jogar

```powershell
tools\godot\Godot_v4.8-stable_win64.exe --path .
```

| Ação | Teclado e mouse | Controle | Toque |
| --- | --- | --- | --- |
| Andar | WASD ou setas | analógico esquerdo | arrastar na metade esquerda |
| Golpe | botão esquerdo ou J | X | botão do leque |
| Esquiva | Espaço ou Shift | A | botão das setas |
| Tiro (segurar mira, soltar atira) | botão direito ou K | RB | botão da mira |
| Recarregar | R | B | tocar no contador de balas |
| Gás | F | LB | botão da nuvem roxa |
| Mecânica do número: o 1 troca a formação, o 5 cura (com Química, também joga o frasco de gás); o 3 e o 4 têm a deles ao aprender o caminho. Com o 3, segurar abre o rádio e chama o herói; de novo, larga ou volta | E | Y | botão da cruz |
| Na base: usar o objeto aceso (balcão, armário, saco de pancada, elevador, dardos, troféu) | E, ou clicar no aviso | Y | tocar no aviso |
| Nas telas de compra: andar nos cartões, levar, trocar de parte, sair | setas ou WASD, Enter, Q e E, Esc; ou clicar duas vezes no cartão | direcional ou analógico, A, LB e RB, B | tocar duas vezes no cartão |
| Assumir outro agente | 1 a 5, ou Tab para o próximo | apertar o analógico direito | tocar no número dele |
| Ordens: focar, avançar, recuar, defender | Z, X, C, V | direcional: esquerda, cima, baixo, direita | ainda não tem |
| Ordem de inalar: o aliado apontado respira o gás e paga a vida | G | Marcar segurado + LB | ainda não tem |
| Inventário: arma, equipamento, gás e habilidades | I | BACK | tocar no próprio cartão |
| Marcar o chão ou um mutante; segurar avisa perigo | Q ou botão do meio | apertar o analógico esquerdo | botão da marca |
| Menu | Esc | START | botão do menu |

As teclas se trocam em Menu > Opções > Teclas. As ordens só valem com o 1 de pé. Repetir a ordem a desfaz.

O rifle de assalto (4) atira sem parar enquanto o botão está apertado. Com o mouse, a mira segue o cursor. No toque, no controle ou só com
teclado, a mira é automática.

Depois de **Jogar**, a tela **QUEM VAI?** escolhe o agente. Cada controle entra com START, também com o jogo andando.

O jogo começa no bar da base da G.A.S, um bunker em que se anda de sala em sala. O elevador, na sala de saída, leva à missão: descer os
andares, vencer o chefe e voltar. Antes de sair, escolhe-se um de três serviços, cada um com o seu risco. O aviso dele diz o lugar (BUNKER, METRÔ), o prêmio e quantas vitórias faltam para a equipe subir de grau, de F
até o Esquadrão Alpha.

Chegar perto de um objeto o acende e mostra o botão. No bar, o barman vende equipamento, finalizações e as habilidades dos 3 caminhos do número atual; no
dormitório, os armários abrem a tela de agentes e o equipamento; no treino, o saco de pancada melhora os atributos e o estande deixa atirar à vontade.
Tudo em grade, com o cartão escolhido em detalhe ao lado. No fim de cada andar, o mesmo barman abre o balcão antes da descida.
O estoque é sorteado a cada andar e a cada missão; **Ver outras coisas** troca as mercadorias por dinheiro.

A placa sobre a porta mostra o prêmio da sala antes de entrar. Vencido o capanga dos andares 1 e 2, o corpo reage: escolhe-se 1 de 3 mudanças para o
poder do gás. Cada morto deixa um formulário na base: ajudar o recruta, receber a pensão ou ir para o Memorial.

O Hall da Fama guarda 13 troféus, que se desbloqueiam jogando.

A run fica salva entre missões. Para recomeçar da equipe F, abra o menu na base e segure **Nova carreira**. Os troféus continuam.

No editor, a tecla T sorteia outro recruta.
