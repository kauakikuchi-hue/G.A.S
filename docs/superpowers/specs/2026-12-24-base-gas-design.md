# A base da G.A.S

Data: 24 e 25/12/2026. Estado: **construída e ligada ao jogo, esperando o dono ver**.

Marcas usadas aqui: **[dono]** = o dono decidiu. **[proposta]** = escolha do Claude, o dono pode trocar.

O começo é para quem vai usar os materiais do bunker em outras salas. A base em si começa em "O que é a base".

## Como aplicar os materiais do bunker

Tudo mora em `levels/surface/bunker/`. Nenhuma peça precisa de UV: a textura fica presa ao mundo, em metros. Uma caixa esticada continua com a textura do tamanho certo, e duas peças encostadas emendam sozinhas.

Troque a cor num lugar só: a tabela no começo de `art_source/base/materiais.py`. Os `.tres` são escritos por ele. Mudar o `.tres` à mão funciona até alguém rodar o gerador de novo.

### Qual material usar

O asterisco marca os que furam na frente do agente.

| Preciso de | Use |
| --- | --- |
| Parede do fundo | `parede_salao`\*, `parede_dormitorio`\*, `parede_treino`\*, `parede_saida`\*, `parede_bar`\*: concreto com barra pintada até 1,02 m, fio claro e topo quase preto. `parede_azulejo`\*: a barra é de azulejo até 1,86 m |
| Peça presa na parede ou no batente | `aco_parede`\*, `aco_claro_parede`\*, `ferro_parede`\*, `cano`\*, `lambri`\*, `painel`\*, `azulejo`\*, `luz_quente`\*, `luz_fria`\* |
| Aço e ferro soltos na sala | `aco`, `aco_claro`, `ferro`, `chapa` (verde de farda), `persiana` |
| Madeira | `madeira` (móvel escuro), `madeira_clara` (caixote, banco), `tabua` (palco) |
| Tecido e couro | `couro`, `couro_preto`, `veludo`, `la`, `lencol`, `feltro` |
| Louça, vidro e água | `louca`, `espelho`, `agua`, `garrafa_ambar`, `garrafa_vinho`, `garrafa_roxa`, `garrafa_verde`, `garrafa_clara` |
| Resto | `concreto`, `pedra`, `rocha`, `borracha`, `latao`, `papel`, `tinta_branca`, `preto` |
| Aceso | `luz_abajur`, `luz_vermelha`, `luz_roxa`, `tela`; `luz_fundo` é a prateleira iluminada de cima |
| Troféu | `bronze` (metal fundido) e `silhueta` |

### Qual shader

| Shader | Para quê |
| --- | --- |
| `solido_firme` | A escolha normal, para qualquer peça |
| `solido` | A mesma imagem, com o recorte. Só para peça que pode ficar entre a câmera e o agente: descartar pixel custa mais no desenho e na sombra |
| `parede` | Parede inteira, com barra, fio e topo na mesma malha |
| `piso` | Chão de uma sala: placas, passarela de chapa e tinta gasta |
| `luz` | Tubo, lâmpada e tela acesos; não recebe luz |
| `estatua` | Troféu, com o reflexo pintado na própria conta |

Cada número tem o comentário dele no próprio shader. Os que mais se usam em `solido` e `solido_firme`:

| Ajuste | O que faz |
| --- | --- |
| `tint` e `mean` | A cor final é a de `tint`. `mean` é a luz média da textura, já medida em `materiais.py` |
| `tile` | Quantos metros a textura cobre |
| `grain`, `depth` | Quanto do claro e escuro e do relevo aparece |
| `worn`, `dirt`, `foot` | Tinta gasta na quina, mancha, e escuro perto do chão |
| `rough`, `metal`, `shine` | Brilho |
| `follows` | A textura anda com a peça. Só para o que se mexe |
| `mirror` | 1 só para metal, vidro, louça e água. Madeira, tecido e tinta ficam em 0 |
| `cut` | 1 para furar na frente do agente |

### Chão

O `piso` lê uma imagem por sala, com um canal para cada coisa: vermelho é letra grande e gasta, verde é linha fina, azul é a sombra de contato dos móveis (branco é sem sombra). `walk_a` e `walk_b` são passarelas de chapa, em metros a partir do canto da sala. Quem desenha a imagem é a classe `Marks`, em `art_source/base/planta.py`.

### Regras que custaram a aprender

- **Recorte.** Quem monta o mapa chama `WallCut.update(pés dos agentes)` a cada quadro. Todo material com `cut` tem de estar em `WallCut.MATERIALS`; quem fica fora da lista tapa o agente. Folha de porta e forro de batente contam: ficam dentro da parede e aparecem pelo furo. `tests/unit/test_base_sight.gd` cobra as duas coisas.
- **Reflexo do céu.** Com câmera paralela, o motor calcula o reflexo como se ela fosse um ponto. A mesma madeira clareava ao ir para a direita da tela. Por isso o fosco desliga o reflexo (`mirror` 0).
- **Lâmpadas.** Cada malha recebe no máximo 8 no renderizador Mobile. Chão grande vai em pedaços, com `at` e `whole` no `piso`.
- **Gente de preto.** Cada lâmpada são duas: a colorida ilumina só o cenário (camada 2) e a gêmea quase branca ilumina quem joga e os figurantes (camadas 1 e 8). Sem a gêmea o preto vira marrom debaixo do abajur. A gêmea custa de 0,05 a 0,13 ms no bar.
- **Sombra do sol.** Com câmera paralela o Godot ignora a distância máxima da sombra e espalha o mapa inteiro até o `far` da câmera, que vem em 4000 m. A sombra ficava borrada e quase sumia. No clube, `far` 60 e uma cascata só deixam a sombra firme e mais barata.
- **Quem não precisa de sombra.** Cerca de 40 tipos de peça, como chão, tecido de parede, quadro e folha de porta, não entram no mapa de sombra: a sombra delas cai onde a câmera não vê. A lista está em `FLAT` (`planta.py`) e `QUIET` (`materiais.py`). Tirar todas muda 0,02% dos pixels.

### Peça nova

1. Desenhe com `art_source/base/oficina.py`, no Blender, dando a cada parte o nome do material daqui.
2. `python art_source/base/materiais.py pecas` liga os materiais na importação.
3. Importe com `--headless --path . --import`.

## O que é a base

**[dono]** Um bunker em que o jogador anda de sala em sala. O bar é só uma delas, onde os agentes passam o tempo.

```
                  ┌──────────┐
                  │  SAÍDA   │
                  └───┐ ┌────┘       ┌─────────┐
    ┌─────────────────┘ └───┐        │         │
    │     HALL DA FAMA      ├────────┤ TREINO  │
    └──┐ ┌────────────┐ ┌───┘        │         │
       │ │            │ │            └─────────┘
┌──────┘ └───┐  ┌─────┘ └───────────┐
│ DORMITÓRIO │  │        BAR        │
└────┐ ┌─────┘  │                   │
  ┌──┘ └───┐    └───────────────────┘
  │BANHEIRO│
  └────────┘
```

Seis salas, cada uma com um marco e uma cor de luz. O jogador nasce no bar.

| Sala | Metros | Marco | Luz | O que se faz ali |
| --- | --- | --- | --- | --- |
| Bar | 18 x 14 | Balcão aceso e palco | Poças quentes e vermelhas | Comprar itens e habilidades com o barman, dardos, brinde no memorial |
| Hall da Fama | 18,6 x 10 | O herói dourado no canto | Branca | Ver os 13 troféus. É também o cruzamento da base |
| Dormitório | 11,4 x 9 | Cinco camas numeradas | Quente, baixa | Trocar de número, item, roupa e equipamento nos cinco armários |
| Banheiro | 7,2 x 6,5 | Azulejo e cabines | Fria | Dar descarga e bater na cabine ocupada |
| Treino | 9,5 x 13 | Quatro alvos na parede do fundo | Branca nos alvos, morna na academia | Treinar atributos no saco de pancada e atirar no estande |
| Saída | 11 x 8 | O elevador | Fria | Escolher e começar a missão |

Letras pintadas no chão dizem para onde ir. Não há círculo no chão: tudo usa o botão de interação (`InteractSpot`).

**[proposta]** Duas salas extras com função, treino e saída, em vez de salas só para olhar.

## O bar

**[dono]** O clube de jazz fica; a decoração estava mal ambientada. A paleta preto, cinza, roxo e vermelho vale aqui, porque não há combate.

O que estava errado: salão quase vazio com cinco mesas soltas, luz igual em todo canto, garrafas minúsculas sem fundo, móveis com textura chuviscada, armário dentro do bar e preto vazio em volta.

| Escolha | De onde veio |
| --- | --- |
| Xadrez só na faixa do balcão, piso escuro no resto | Shadowrun: Hong Kong |
| Parede de garrafas acesa por trás, com letreiro vermelho em cima | Shadowrun: Hong Kong |
| Sofás na beira da frente, de costas para a câmera | Shadowrun: Hong Kong |
| Palco de tábua levantado, com luz quente e ribalta | Empire of Sin |
| Balaustrada separando balcão e mesas, quadros em grupo, barril ao lado do palco | Empire of Sin |
| Mesas redondas em arco viradas para o palco, um abajur em cada | Ronnie's |
| Sofás de couro vermelho e lambri escuro com painel estampado | Ronnie's |
| Dardos com placar e recorde, fliperamas | Abyss Bar, do Deep Rock Galactic |
| Quadro com uma plaquinha por agente perdido, e a mesa posta para quem não voltou | Bar e memorial do XCOM 2, e a mesa do ausente |
| Concreto, vigas, canos e porta de aço por trás do clube, com o nome antigo da sala apagado na parede | **[proposta]** A sala era o refeitório do bunker |

A luz é por poças: abajur em cada mesa, fundo do balcão aceso, foco no palco, resto escuro. Objetos da casa contam a história sem texto: fotos da equipe, capacete velho em cima da estante, caixa de munição virando mesa.

## Hall da Fama

**[dono]** Troféus que se desbloqueiam com o que o jogador faz. Bloqueado é uma silhueta com o progresso na placa (12/50). Ganho é a peça em metal, com o nome.

A ideia de estátua que aparece quando se merece é do Memorial Hall, do Deep Rock Galactic. Nome curto com graça vem das conquistas do Helldivers 2. As peças são os próprios monstros e agentes do jogo, congelados em pose e pintados de metal.

| Troféu | O que conta | Quanto |
| --- | --- | --- |
| VOLTOU VIVO | Missões vencidas | 1 |
| TODOS DE PÉ | Missões sem ninguém cair | 1 |
| ALPHA | Grau da equipe | 6 |
| DEMITIDO, ALTA MÉDICA, DIA DAS MÃES | O vilão do bunker, o do laboratório e a do metrô | 1 cada |
| COVEIRO e HORA EXTRA | Mutantes finalizados | 50 e 300 |
| PESO PESADO | Tanques finalizados | 15 |
| CADÊ ELE? | Espreitadores finalizados | 15 |
| INDIGESTÃO | Devoradores finalizados | 10 |
| FUNDO DO POÇO | Andares vencidos | 30 |
| FIGURANTE | Vezes em que o herói levou o crédito | 10 |

- Nome, conta, meta, peça e metal ficam em `data/trophies/`. Troféu novo é um arquivo a mais e um pedestal em `salas.py`.
- `TrophyWatch` escuta a missão por fora; nada no combate mudou por causa dele.
- O progresso fica em `user://trophies.json`. **[proposta]** Nova carreira não apaga troféu nem recorde.
- A placa com número só aparece para quem está no Hall ou no vão da porta dele.
- O aviso de troféu novo entra pela direita, embaixo do dinheiro, e some em menos de 3 segundos.

## Graças que funcionam

- **Banheiro.** A descarga leva a água fria embora: o cano treme até o chuveiro e quem está no banho pula. Bater na cabine ocupada tem resposta no ritmo de "Shave and a Haircut". Nenhuma das bases que li fala de banheiro; a graça de vaso que funciona é do Duke Nukem 3D.
- **Dardos.** A mira passeia sozinha e o botão solta. Três dardos fecham a partida.
- **Estande.** 30 segundos a partir do primeiro alvo derrubado. **[proposta]** Não gasta a bala da missão.
- **Memorial.** Uma plaquinha por agente perdido nesta carreira, até 16. O brinde faz o bar inteiro levantar o copo.
- **Portas.** Correm quando alguém chega. Não têm colisão, então nunca prendem ninguém.

## Online

| Igual em todas as máquinas | Só na tela de cada um |
| --- | --- |
| Colisão, onde cada um anda, quem usou qual objeto, alvos e placar do estande, pontos dos dardos | Salas acesas ou apagadas, portas, paredes furadas, placas do Hall, figurantes, as graças do banheiro, troféus e recordes |

Cada jogador vê os troféus dele. A versão do online subiu para `gas-8`, porque o mapa mudou.

## Medidas

Tempo de um quadro em ms, com a base inteira, em 1920x1080 e sem trava de vídeo, numa RX 7600. O figurante calmo foi medido no ritmo de 60 quadros por segundo.

| Vista | Antes | Agora |
| --- | --- | --- |
| Bar | 2,99 | 1,98 |
| Hall da Fama | 3,05 | 1,52 |
| Dormitório | 2,67 | 1,41 |
| Banheiro | 2,11 | 1,13 |
| Treino | 2,04 | 1,30 |
| Saída | 1,78 | 0,85 |
| Entre o Hall e o bar | 2,66 | 2,04 |
| Clube antigo, para comparar | 1,81 | |

De onde veio o corte, do maior para o menor:

- Figurante calmo anda 30 vezes por segundo, e só quem está na tela anda. Eram 0,9 a 1,2 ms.
- A sombra do sol: uma cascata em vez de quatro, e fora dela as peças cuja sombra ninguém vê.
- Peça que nunca fura saiu do shader com descarte.
- O recorte só manda dados para a placa de vídeo quando alguém anda.

Outras medidas:

- **Agente na tela.** Raios de 4.213 pontos do chão até a câmera: em nenhum deles o corpo some atrás de uma peça. Antes sumia em 50, todos nas passagens entre salas.
- **Contraste.** Parte do contorno do agente que se destaca do chão ao lado, média por sala: de 0,59 a 0,76. A pior é o dormitório.
- **Passeio.** Da abertura até entrar na missão, passando pelas seis salas: 140 metros a pé. Pior quadro 7,1 ms.
- **Online.** Dois jogos nesta máquina com botões sorteados: 35 amostras de 35 iguais, e os mesmos 8 usos de objeto no mesmo quadro.

## Como refazer

```
python art_source/base/materiais.py          materiais
python art_source/base/salas.py [sala]       salas, colisão e tinta do chão
blender -b --factory-startup --python art_source/base/moveis_base.py -- [peça]
blender -b --factory-startup --python art_source/base/moveis_bar.py -- [peça]
python art_source/base/sons.py               sons
```

Depois: `python art_source/base/materiais.py pecas` e a importação do Godot. Quem mudar uma sala no editor não deve gerar a mesma sala de novo.

## Decisões tomadas no lugar do dono

- Troféus e recordes sobrevivem a Nova carreira.
- O estande não gasta a bala da missão.
- O jogador nasce no bar, num lugar novo, entre o balcão e as mesas.
- A luz geral do clube ficou mais baixa, para as poças de luz aparecerem.
- Quem joga na mesma tela fica a até 12 m do anfitrião. No online cada um anda livre.
- O treino e a missão saíram do bar.

## O que ficou de fora

- Clube antigo sem uso, guardado: `levels/lobby/club_floor.gdshader`, `levels/lobby/props/curtain.glb`, `locker.glb`, `panel.glb`, `sconce.glb` e `table.glb`, e `levels/surface/papel.jpg`.
- Conferir com gente: controle e toque de verdade, ouvir os 13 sons, jogar online por duas redes, e dizer se dá para achar cada sala sem ninguém explicar.

## Referências

| Página | O que veio dela |
| --- | --- |
| [Space Rig](https://deeprockgalactic.wiki.gg/wiki/Space_Rig), Deep Rock Galactic | A base como lugar em que se anda: bar, quartos, equipamento e saída, cada um no seu canto |
| [Memorial Hall](https://deeprockgalactic.wiki.gg/wiki/Memorial_Hall) | Estátua que aparece e melhora com o que se fez |
| [Abyss Bar](https://deeprockgalactic.wiki.gg/wiki/Abyss_Bar) | Jogo com placar dentro do bar |
| [Drop Pod](https://deeprockgalactic.wiki.gg/wiki/Drop_Pod) | A saída como um lugar próprio, em que se entra |
| [Super Destroyer](https://helldivers.wiki.gg/wiki/Super_Destroyer), Helldivers 2 | Mesa de guerra no caminho da saída |
| [Conquistas](https://helldivers.wiki.gg/wiki/Achievements), Helldivers 2 | Nome de troféu com graça |
| [Casa de Hades](https://www.gamepressure.com/hades/house-of/z0ec5c) | Treino encostado na saída, quarto do jogador, sala com os números da campanha |
| [Avenger](https://xcom2.wiki.fextralife.com/Avenger), XCOM 2 | Bar com memorial e alojamento na mesma base |
| [Shadowrun: Hong Kong](https://store.steampowered.com/app/346940) e [Empire of Sin](https://store.steampowered.com/app/604540) | Bar visto de cima: piso, palco, balcão e beira da frente |
| [Ronnie's](https://www.livingetc.com/features/inside-the-upstairs-at-ronnies-luxurious-revamp), Londres | Mesas em arco com abajur, couro vermelho, painel escuro |
| [Mesa do ausente](https://en.wikipedia.org/wiki/Missing_man_table) | A mesa posta ao lado do memorial |
| [Shave and a Haircut](https://en.wikipedia.org/wiki/Shave_and_a_Haircut) e [Duke Nukem 3D](https://en.wikipedia.org/wiki/Duke_Nukem_3D) | As duas graças do banheiro |
| [Shader espacial](https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/spatial_shader.html) e [código da sombra](https://raw.githubusercontent.com/godotengine/godot/master/servers/rendering/renderer_scene_cull.cpp) do Godot | O reflexo e a sombra com câmera paralela |
