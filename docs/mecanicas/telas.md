# Seleção de personagem e inventário: desenho para aprovação

25/12/2026: o dono gostou bastante do desenho e pediu o ImageGen do Codex só nas peças complementares. Vieram dele a parede, a fita, a tinta do carimbo e a borracha da bancada (`art_source/telas/`).

Construído no jogo no mesmo dia (`ui/select/` e `ui/inventory/`). O texto abaixo é o desenho original. Mockups em 1920x1080: [seleção](selecao.png) e [inventário](inventario.png). O fundo do inventário é uma foto de partida que já existia; agentes, armas, borracha, letras e figuras saíram dos modelos, shaders e arquivos do projeto.

## 1. O que foi visto no Castle Crashers

Visto em vídeo, parado no trecho. O Remastered tem uma versão da tela, o jogo de 2008 outra.

| O que | Onde foi visto |
|---|---|
| Quatro vagas verticais lado a lado, uma por jogador, com o busto enorme cortado pela moldura e um fundo da cor de cada cavaleiro | [Remastered, 4 jogadores, 0:52 a 1:30](https://www.youtube.com/watch?v=2NBOxQ93YBg&t=52s) |
| Vaga vazia: cinza, com "Press A to Join" | mesmo vídeo, 0:52 |
| Setas em cima e embaixo; o retrato corre na vertical ao trocar | mesmo vídeo, 1:10, e [este, 0:20](https://www.youtube.com/watch?v=VjvdvaTfECg&t=20s) |
| Joia no meio da moldura: X vermelho = escolhendo; certo verde = pronto | mesmo vídeo, 0:58 a 1:26 |
| **Personagem já confirmado por outro aparece escurecido, e as setas continuam** | mesmo vídeo, 1:23: o Vermelho do jogador 2 na vaga 3 |
| Dois jogadores podem parar no mesmo cavaleiro enquanto ninguém confirmou | mesmo vídeo, 1:04 |
| Placa embaixo: nome do jogador com o número da vaga, nível num medalhão, sinal da conexão | mesmo vídeo, 1:23 |
| Com todos prontos, vai para a tela de carregamento, sem perguntar nada | mesmo vídeo, 1:26 a 1:40 |
| Caveira no canto do retrato, branca ou dourada; no online, "Open To Public" e "Invite"; joia laranja com reticências | [0:20](https://www.youtube.com/watch?v=VjvdvaTfECg&t=20s) |
| Versão de 2008: moldura de pedra, nome e nível **em cima**, faixa "Character Select" | [0:20](https://www.youtube.com/watch?v=p7ej4EXb1-8&t=20s) |
| Humor vem do elenco: rei, cavaleiro rosa com marcas de beijo, urso com pata de sangue | vídeos acima |
| Tela de Stats: retrato, nível, XP e dinheiro à esquerda, com oito itens em grade (os que faltam são só silhueta); quatro atributos em barras à direita | [1:02](https://www.youtube.com/watch?v=ovcgPvZCKzg&t=62s) |

Lido, não visto: no co-op cada jogador precisa de um personagem diferente ([Escapist](https://www.escapistmagazine.com/how-to-unlock-all-characters-in-castle-crashers/)); a caveira dourada é o prêmio do Insane Mode (resumo de busca sobre a [Wikipédia](https://en.wikipedia.org/wiki/Castle_Crashers)).

**Não confirmado:** como um personagem ainda bloqueado aparece (em nenhum trecho visto surgiu um); se a joia laranja quer dizer "ocupado em menu" ou "esperando"; o que faz o botão Y ao lado do nome. **Arma e orbe animal não apareceram na tela de seleção** em nenhum trecho. As 23 capturas da loja Steam foram abertas: nenhuma mostra a seleção.

Outra referência para o inventário: [Hades, 1:40](https://www.youtube.com/watch?v=DPZ_88Y0b-0&t=100s), coluna de bênçãos na borda com o nível em cada uma e losango vazio onde falta. A lista completa de bênçãos do Hades, Dead Cells e o inventário do Risk of Rain 2 não foram vistos abertos; não serviram de base.

## 2. Seleção: "QUEM VAI?"

A parede de altura da delegacia, com cinco recrutas em fila. Cinco números, cinco vagas.

| Vaga | O que mostra |
|---|---|
| Pronto | Carimbo **APTO** e as setas somem |
| Escolhendo | Setas na cor do jogador; o fundo pega a cor dele |
| Número de outro | Recruta apagado e carimbo **OCUPADO**; as setas seguem, confirmar não faz nada (som de recusa) |
| Esperando gente | Contorno de fita na parede, no lugar de quem falta, e **START** |
| IA | Recruta em cinza, etiqueta IA |

Embaixo: número, função, grau, vida com o que o gás já levou, doença, pontos guardados, equipamento vestido e os três caminhos com nível. As plaquetas no alto são quantos já morreram com aquele número.

**Quando a vaga pede START e quando é IA:** START se existe controle ligado sem dono; IA se não existe.

**Como funciona**

| | Teclado e mouse | Controle | Toque |
|---|---|---|---|
| Entrar | já é o J1 | START | já é o J1 |
| Trocar de número | cima/baixo, W/S, roda, clique na seta, 1 a 5 | direcional ou analógico | arrastar o retrato ou tocar na seta |
| Confirmar | Enter ou clique no retrato | A | tocar no retrato |
| Desfazer | Esc | B | tocar no carimbo |
| Sair | Esc sem estar pronto | J1: B. Convidado: START devolve a vaga | Voltar |

- Todos prontos: a tela sai sozinha, como no Castle Crashers. Sem "tem certeza?".
- Os números que sobram ficam com a IA, como já é hoje.
- **Mesma tela:** até 5. O J1 já pode estar pronto enquanto os outros escolhem; só a vaga de cada um responde ao controle dele.
- **Online:** a mesma tela, uma vaga por pessoa. O jogo hoje não mistura convidado de controle com sala online, então as vagas vazias mostram o código da sala no lugar de START. As escolhas viajam como comando, do jeito que a loja já faz, para todas as máquinas ficarem iguais.
- Os cinco números já vêm liberados no jogo. O GDD fala em desbloquear, mas isso não existe; por isso não há vaga trancada no desenho.

**Onde entra**

| Caminho | Troca |
|---|---|
| **A. Depois de "Jogar" e no armário (recomendado)** | Capa, Jogar, QUEM VAI?, base. O armário do dormitório abre a mesma tela no lugar da aba Agentes. Quem aperta START com o jogo andando vê só a própria vaga, num canto, sem parar os outros |
| B. No elevador, antes de cada missão | Todo mundo confirma junto e dá clima de partida, mas repete a tela a cada missão e o convidado anda pela base sem ter escolhido |

Recomendo A: é onde o Castle Crashers põe, e resolve o convidado que hoje recebe o primeiro número livre.

## 3. Inventário

A bancada de inspeção: o que o agente tem está em cima da mesa; o que não tem é só o contorno em fita.

| Parte | Dados, todos já no jogo |
|---|---|
| Alto | Os cinco da equipe com a arma; caído fica vermelho com os segundos; andar e dinheiro |
| Esquerda | O agente, vida atual e máxima, e quanto o gás levou |
| Meio | Arma, pente e reserva; equipamento; finalização; os cinco itens que duram depois da compra |
| Direita | Três caminhos e quatro atributos, em três níveis; usos do gás, poder ("?" até o primeiro uso), doença e corpo |
| Embaixo | O que está escolhido: nível, efeito e valor |

Exemplo da imagem: 4E com Linha de frente 1 (+20), Vida 1 (+12) e Colete (+25) = 157. Um uso do gás com Tolerância 1 leva 13,2%: fica 136, perdeu 21.

É só para ver: compra continua no balcão e troca continua no armário. Kit médico, munição, cápsula e antídoto agem na hora da compra, não são carregados, então não aparecem.

| | Teclado e mouse | Controle | Toque |
|---|---|---|---|
| Abrir e fechar | I (livre hoje; entra na lista de teclas), Esc fecha | Back/Select (livre hoje), B fecha | tocar no próprio cartão da HUD |
| Mudar de agente | Q e E, 1 a 5, clique | LB e RB | tocar no número |
| Andar pelos itens | setas, WASD, passar o mouse | direcional | tocar |

- **Mesma tela:** o jogo para e quem abriu comanda; começa no agente dele.
- **Online:** o jogo segue, como já acontece com o menu; os botões não chegam ao agente. Cada um vê o seu e pode olhar os outros.
- Olhar outro agente não troca quem você comanda.

| Caminho | Troca |
|---|---|
| **A. Bancada na tela toda (recomendado)** | Cabe tudo sem rolagem, vale para celular, e a equipe inteira fica a um botão |
| B. Faixa de um lado, com a luta à vista | Mais barato (cresce a ficha do menu), mas aperta as habilidades e pede rolagem; no online atrapalha menos |

## 4. Ideias novas (não existem hoje)

1. Plaquetas por número: o jogo só guarda o total de mortos. Precisa contar por número e gravar; run antiga começa em zero.
2. Convidado escolher o número, e o número valer na base e na missão.
3. Parede de altura, carimbos APTO e OCUPADO, contorno de fita.
4. Vaga que alterna START e IA conforme o controle ligado.
5. Tecla I e botão Back para o inventário; olhar a ficha de um aliado sem assumir o agente.
6. Etiquetas J1 a J5: hoje os jogadores só têm cor.

## 5. Arquivos que mudariam

**Seleção.** Novos: `ui/select/select_screen.gd`, `select_slot.gd`, `select_code.gd` e as figuras dos agentes. Mudam: `ui/game_title.gd` (sai para a seleção), `agents/pilot.gd` e `agents/party.gd` (número escolhido), `levels/lobby/lobby_party.gd` (`_free_number`), `agents/squad_party.gd` (`_seat` respeita a escolha), `systems/progress/locker_shelf.gd`, `ui/shop/hub_screens.gd` e `levels/base/home_base.gd` (armário), `systems/net/online.gd` e `pilot_frame.gd`, `systems/session.gd` e `systems/run_save.gd` (mortos por número).

**Inventário.** Novos: `ui/inventory/inventory_screen.gd`, `kit_table.gd` e fotos das três armas. Mudam: `ui/menu/agent_sheet.gd` (vira a fonte dos dados), `ui/menu/game_menu.gd` (Agente abre a bancada), `ui/hud/own_card.gd` (toque), `systems/key_binds.gd`, `project.godot`.

Testes novos: número repetido é recusado, convidado que sai libera o número, escolha sobrevive à troca de mapa, online igual em todas as máquinas, cada dado da ficha bate com o agente, nada se sobrepõe em 16:9, 20:9 e 4:3.

## 6. Notado no caminho

O emblema no braço dos cinco modelos é sempre **A**, mesmo na equipe E ou F. Já é assim no jogo; de perto, nessas telas, aparece mais.

Falta desenhar, se aprovado: versão de toque (20:9) e a vaga de canto de quem entra com o jogo andando.
