# GAS - Grupamento Anti-Supers

Action RPG roguelike 3D isométrico (Godot 4.8, GDScript) para PC e Android.

- Regras para quem programa (humano ou IA): [AGENTS.md](AGENTS.md)
- Design: [docs/gdd.md](docs/gdd.md)
- Registro de ajustes do combate: [docs/ajustes.md](docs/ajustes.md)
- Medições de desempenho: [docs/medicoes.md](docs/medicoes.md)

## Jogar o protótipo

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
| Mecânica do número: o 1 troca a formação, o 5 cura; o 3 e o 4 têm a deles ao aprender o caminho | E | Y | botão da cruz |
| Assumir outro agente | 1 a 5, ou Tab para o próximo | apertar o analógico direito | tocar no número dele |
| Ordens: focar, avançar, recuar, defender | Z, X, C, V | direcional: esquerda, cima, baixo, direita | ainda não tem |
| Sortear outro recruta (só no protótipo) | T | não tem | não tem |

As ordens só valem com o 1 de pé. Repetir a ordem a desfaz. A compra na loja vale para o agente controlado.

O rifle de assalto (4) atira sem parar enquanto o botão está apertado.

O jogo começa no clube de jazz: a base MISSÃO leva ao combate e a base VESTIÁRIO troca o número. Vencer 5 ondas ou perder a equipe inteira leva
de volta ao clube.

Ao lado do vestiário ficam os 3 caminhos do número atual: ficar em cima de uma base gasta 1 ponto. Cada agente começa com 1 ponto e ganha
outro a cada missão vencida.

Entre as ondas abre a loja: ficar em cima de uma base compra o item, e a base ONDA chama a próxima.

Com o mouse, a mira segue o cursor. No toque, no controle ou só com teclado, a mira é automática.

A run fica salva entre missões. Para recomeçar da equipe F, feche o jogo e apague `run.json` em
`%APPDATA%\Godot\app_userdata\GAS - Grupamento Anti-Supers`.
