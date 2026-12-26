# Rotina da folga na base

**[dono]** é o que o dono pediu. **[proposta]** é escolha minha, que ele pode trocar.

## O que acontece

| Acontecimento | O que se vê | De onde veio |
|---|---|---|
| Passar mal **[dono]** | Vira o copo, fica tonto, desce do banco, cambaleia até um canto à vista, vomita três vezes e limpa a boca. A poça fica no chão. Volta ao lugar ou vai embora. | [Vômito](https://seaofthieves.wiki.gg/wiki/Vomit) e [caneca](https://seaofthieves.wiki.gg/wiki/Tankard) do Sea of Thieves; [Abyss Bar](https://deeprockgalactic.wiki.gg/wiki/Abyss_Bar) do Deep Rock Galactic |
| Ir embora **[dono]** | Levanta, atravessa o bar e o Hall e entra no elevador. O banco fica vazio por 15 a 45 segundos. Depois chega outro, com outro número. | [O saloon do Red Dead Redemption 2](https://rockstarintel.com/a-day-in-the-life-of-a-red-dead-redemption-2-npc) |
| Discussão e porrada **[dono]** | Dois vizinhos discutem, vão para um espaço livre, se empurram e brigam. A banda para, a sala olha. Acaba com um no chão ou com um colega separando. | [Briga de bar](https://en.wikipedia.org/wiki/Bar_fight): começa com discussão, a plateia olha, alguém se mete |
| Faxina **[proposta]** | Um colega busca o esfregão, limpa a poça e devolve. | [Theme Hospital](https://allthetropes.org/wiki/Theme_Hospital) |
| Cair no sono **[proposta]** | Cochila no banco e acorda no susto. | [O saloon do Red Dead Redemption 2](https://mein-mmo.de/en/3-npcs-red-dead-redemption-2-einen-tag,286499) |
| Dançar **[proposta]** | Um ou dois dançam na frente do palco. | [Abyss Bar](https://deeprockgalactic.wiki.gg/wiki/Abyss_Bar) |
| Brinde de dois **[proposta]** | Dois vizinhos batem os copos. | Escolha minha |
| Lavar as mãos **[proposta]** | Vai ao banheiro, usa a pia e volta. | Escolha minha |

Copo derrubado ficou de fora: poucos e bons.

## As chances

Cada acontecimento é um arquivo em `data/base_events/`. O sorteio com peso e descanso segue a ideia do [The Sims](https://en.wikipedia.org/wiki/Utility_system).

- `draw_every_seconds`: de quanto em quanto tempo ele é sorteado.
- `chance_percent`: a chance de cada sorteio.
- `rest_seconds`: descanso depois que um acaba, antes de outro igual.
- `leaves_after_percent`: a chance de quem passou mal ou brigou ir embora em vez de voltar.
- `is_on`: liga e desliga.

O que vale para todos fica em `data/base_routine.tres`: 8 segundos de sossego na chegada, no máximo 3 sorteados ao mesmo tempo, no máximo 4 pessoas fora, tempo do banco vazio, passo.

Medido em 54 horas simuladas com a rotina de verdade, em três sorteios diferentes. A última coluna é a chance de ver pelo menos um começar numa visita de 3 minutos.

| | Sorteia a cada | Chance | Descanso | Na prática, um a cada | Em 3 min |
|---|---|---|---|---|---|
| Passar mal | 45 s | 22% | 120 s | 6,5 min | 46% |
| Briga | 60 s | 25% | 180 s | 7,9 min | 38% |
| Ir embora | 30 s | 35% | 40 s | 2,6 min | 87% |
| Cair no sono | 40 s | 25% | 60 s | 4,2 min | 63% |
| Brinde de dois | 20 s | 30% | 30 s | 2,0 min | 83% |
| Dançar | 45 s | 30% | 60 s | 4,1 min | 67% |
| Lavar as mãos | 40 s | 30% | 45 s | 4,8 min | 61% |

A faxina vem depois de cada vômito. Dos 18 que não são barman nem banda, em geral 16 estão no lugar, e nunca menos de 10. O maior sossego foi de cerca de 2 minutos.

## Regras

- **Só enfeite.** Ninguém ganha corpo sólido, o banco fica onde está, e dinheiro, run e troféu não mudam. Quem anda desvia dos móveis e de quem joga.
- **Nada em cima do jogador:** briga, vômito e dança não começam a menos de 1,8 m dele, nem na passagem do bar para o Hall.
- **Briga que se lê:** os dois ficam a 0,86 m, mais que a largura do capacete, com o corpo aberto para a câmera, como ator para a plateia ([cheating out](https://www.tdf.org/on-stage/theatre-dictionary/search-by-letter/cheating-out/)). O golpe dá um passo de 0,2 m à frente e volta.
- **Barman e banda** não saem. A banda para na briga e volta sozinha.
- **Prioridade:** título, menu e balcão param tudo. No brinde da casa, quem anda para e comemora; quem briga ou vomita continua.
- **Online:** a semente sai do sorteio da partida, e tudo é contado em quadros. As duas máquinas veem a mesma cena na mesma hora.
- **Passo:** o clipe anda conforme a distância, então o pé não desliza. Braços junto do corpo.

## Efeitos

Nenhuma figura pronta.

- **Jato:** gotas em malha, como os respingos do [Jedi Fallen Order](https://simonschreibt.de/gat/jedi-fallen-order-splishy-splashy/).
- **Poça:** a borda sai de camadas de ruído multiplicadas, como no [Diablo 3](https://simonschreibt.de/gat/diablo-3-resource-bubbles/). Cor de oliva com bege: não é gás, cura nem perigo.
- **Poeira, charuto e vapor:** a fumaça do jogo, `systems/fx/puff_particle.gdshader`.
- **Balões:** desenho feito por conta no shader, sem palavra.

## Som

Baixo e no lugar da cena. A discussão é um trombone abafado, no lugar de voz: escolha minha, sem página que confirme uma referência.
