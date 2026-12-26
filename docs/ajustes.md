# Registro de ajustes do combate

## 21/12/2026: primeira rodada, depois do teste do dono

Retorno: golpe e tiro sem impacto, movimento ruim, inimigos sem graça, difícil de entender, fácil demais.

| Motivo | O que mudou | Arquivo |
| --- | --- | --- |
| Sem impacto | Sequência de 3 golpes; o terceiro é pesado (hitstop 9, empurrão 14) e atordoa inimigos comuns | `data/attack_light*.tres`, `data/attack_heavy.tres` |
| Sem impacto | Hitstop leve 3 para 4 quadros; tremor máximo 0,45 para 1,1 m; estilhaços, alvo amassa, coice no tiro | `data/attack_light.tres`, `data/camera_iso.tres` |
| Sem impacto | Tiro: dano 8 para 12, preparação 12 para 8 quadros | `data/attack_shot.tres` |
| Movimento | Velocidade 5 para 6,2 m/s; aceleração 40 para 80; freio 60 para 100 | `data/agent_cube_stats.tres` |
| Movimento | Esquiva nova: 13 quadros, 12 sem dano, espera de 22 | `data/dodge.tres` |
| Inimigos | Três tipos: comum (círculo), investida (faixa) e bruto (círculo grande, não atordoa) | `data/enemy_*.tres`, `data/attack_enemy_*.tres` |
| Fácil demais | Ondas crescentes, recomeçam na queda, 35 de vida por onda vencida; o aliado parado atrai menos | `data/waves.tres` |
| Entender | Barras de vida, seta de mira, círculo no alvo automático, borda vermelha no dano, número da onda | `ui/`, `agents/aim_marker.gd` |

## 21/12/2026: segunda rodada, pedidos do dono

- **Golpe de alvo único:** todo tipo de inimigo alterna o ataque em área com um bote que mira em um agente só e o segue
  durante a preparação. A mira trava nos últimos 6 ou 7 quadros: andar não basta, a esquiva evita. Parede no meio ou
  distância demais soltam a mira. Só o alvo leva dano. Arquivos: `data/attack_enemy_pounce.tres`, `data/attack_enemy_crush.tres`.
- **Decisão do dono: nem todo ataque precisa de marca no chão** (referência: Hades). Vale sobre as regras da aba
  Qualidade de aviso como forma no chão para todo ataque.
  - Golpe comum (pancada e bote dos inimigos pequenos): sem marca. Preparação de 0,5 s com pose, corpo que avermelha e
    pisca 10 quadros antes. A área real aparece só no impacto.
  - Golpe grande (investida em faixa, área e esmagada do bruto): continua com marca no chão.
- **No máximo 2 golpes comuns ao mesmo tempo em cada agente.** Os outros inimigos rondam. Sem a marca, muitos golpes
  juntos virariam dano sem defesa. Número em `data/agent_cube_stats.tres` (`max_attackers`).

Fontes: [vagas de ataque em combate de grupo](https://www.strayspark.studio/blog/attack-token-system-ue5-group-combat-that-feels-fair),
[como desenhar avisos de ataque](https://bugnet.io/blog/how-to-design-enemy-attack-telegraphs),
[crítica à leitura do Hades II](https://nex-3.com/blog/hades-ii-has-a-legibility-problem/).
A pesquisa não achou os tempos exatos dos golpes do Hades: os números acima são nossos, a testar.

## 21/12/2026: porta da Etapa 6 aprovada

O dono jogou depois da segunda rodada e respondeu "Está divertido". Os quadros por segundo passam da meta no PC
(ver `medicoes.md`). Próximo passo do plano: item 5 dos Primeiros passos, núcleo de regras e dados.

## 21/12/2026: munição e recarga por arma, pedido do dono

Armas por número, como no GDD: pistola (1, 3 e 5), rifle de precisão (2) e rifle de assalto (4). Dados em
`data/weapon_*.tres` (pente e recarga) e `data/attack_pistol.tres`, `attack_sniper.tres`, `attack_rifle.tres` (tiro).

| Arma | Pente | Recarga | De onde vem |
| --- | --- | --- | --- |
| Pistola | 10 | 1,2 s, pente inteiro | Iguais aos da Marine Sidearm do Enter the Gungeon |
| Rifle de assalto | 30 | 2,0 s, pente inteiro | Liberator do Helldivers 2 com pente de 30: 2,5 s. Encurtado por nós |
| Rifle de precisão | 5 | 0,6 s por bala (3,0 s do zero) | Bala em bala como o Diligence CS do Helldivers 2. Os números são nossos |

- Pente vazio recarrega sozinho; dá para recarregar antes. As duas formas existem no rifle do Hades.
- Esquivar e andar não interrompem a recarga; golpe corpo a corpo interrompe. Andar fica mais lento, conforme a arma.
- No rifle de precisão, atirar no meio da recarga aproveita as balas que já entraram.
- A reserva era infinita nesta versão; ganhou limite nos rifles junto com a loja (abaixo).
- Dano, cadência e desvio de cada arma são números nossos, a testar.

Fontes: [Marine Sidearm](https://enterthegungeon.wiki.gg/wiki/Marine_Sidearm),
[AR-23 Liberator](https://helldivers.wiki.gg/AR-23_Liberator),
[rifle do Hades](https://hades.wiki.fextralife.com/Exagryph,+the+Adamant+Rail).

## 21/12/2026: gás, primeira versão

O dono aprovou os tempos de recarga ("Ficaram bons") e estes valores iniciais do gás, que o GDD deixava em aberto:
3 usos por missão, 15% da vida máxima original por uso até o fim da run, um poder sorteado por run conforme o corpo,
2 corpos com 2 poderes cada. Doenças ficam para depois. Números em `data/gas.tres`, `data/body_*.tres`, `data/power_*.tres`.

| Corpo | Poder | Efeito |
| --- | --- | --- |
| Denso | Pulso, 5 s | Ondas em volta que ferem, empurram e atordoam |
| Denso | Casca, 7 s | Só 15% do dano entra |
| Volátil | Descarga, 5 s | Raios no inimigo mais perto, parede bloqueia |
| Volátil | Vulto, 6 s | Mais rápido, esquiva sem espera e fere quem atravessa |

Escolhas nossas, a testar:

- O nome do poder fica "?" até o primeiro uso da run.
- Pulso e Vulto ferem aliados (fogo amigo). Descarga mira só em inimigos.
- O gás não pode ser usado se fosse zerar a vida máxima.
- Na sala de teste não há missões: a run dura até o jogador cair, e aí vem um recruta com corpo e poder novos.

O dono jogou e aprovou o gás ("aprovado", 21/12/2026).

## 21/12/2026: dinheiro e loja, primeira versão

Valores aprovados pelo dono ("Começar a loja"). O GDD pede loja e dinheiro, mas não define itens nem preços.

| Item | Efeito | Preço |
| --- | --- | --- |
| Munição | Enche a reserva das armas | 20 |
| Kit médico | Cura 40 | 30 |
| Recarga rápida | Recarga em 75% do tempo, até o fim da run | 60 |
| Cápsula de gás | Mais um uso, sem passar de 3 | 80 |
| Antídoto | Devolve 15% da vida máxima | 100 |

- Dinheiro: comum 8, investida 12, bruto 30. As moedas vêm sozinhas de perto e, no fim da onda, de qualquer lugar.
- A loja abre ao fim de cada onda com até 3 itens, só entre os que servem para o agente naquele momento.
- Comprar é ficar 0,4 s em cima da base; passar correndo não compra. A próxima onda só vem pela base ONDA.
- Reserva: rifle de assalto 90, rifle de precisão 15, pistola sem limite.
- Ao cair: metade do dinheiro passa para o próximo recruta e as melhorias se perdem.

Números em `data/shop.tres`, `data/item_*.tres`, `data/enemy_*_stats.tres` e `data/weapon_*.tres`.

## 21/12/2026: clube de jazz em cubos e missão com começo e fim

Pedido do dono ("Fazer em cubos"); a ideia completa está em `ideias.md`.

- O jogo abre no clube, na equipe F. No clube ninguém luta.
- A missão tem 5 ondas (`mission_waves` em `data/waves.tres`). Vencer a última ou cair leva de volta ao clube.
- `systems/session.gd` leva número, dinheiro, gás e melhorias de um mapa para outro. Entre missões a vida e as balas
  enchem e os usos do gás voltam; a vida máxima perdida continua até o recruta ser trocado.
- O grau ainda não sobe: é o próximo item do núcleo.

## 21/12/2026: subida de grau de F a D

O dono aprovou o clube ("Ficou sim") e estas regras. Números em `data/grades.tres`.

| Grau | Para subir | Missão começa na onda | Pagamento ao vencer |
| --- | --- | --- | --- |
| F | Vencer uma missão (GDD) | 1 da tabela | 40 |
| E | Vencer sem baixas (GDD) | 3 da tabela | 70 |
| D | Ainda não sobe: o GDD deixa para depois | 5 da tabela | 110 |

- Cair não rebaixa: o recruta novo entra na mesma equipe. Leitura nossa do GDD.
- Só a queda do jogador conta como baixa, até os aliados terem IA. Como cair encerra a missão, E para D pede, na prática,
  vencer uma missão mais forte.
- Na volta, a placa chega com o grau antigo e troca na frente do jogador, com toque de metais e o clube pulando.
- O aliado parado passa a ser da equipe do jogador, com outro número.

O dono aprovou a subida de grau ("Aprovada").

## 21/12/2026: equipe de cinco com aliados de IA

O dono mandou começar com a proposta apresentada. Números em `data/squad.tres` e `data/brain.tres`.

**Do GDD:** sempre cinco números, a IA preenche os que o jogador não usa; só o 5 levanta; janela de 60, 30, 15... até 3 s;
a missão acaba quando todos caem; quem não foi salvo é trocado por um recruta na missão seguinte.

**Provisório, a conferir com o dono:**

- Levantar leva 2 s com o 5 perto, e o agente volta com 40% da vida.
- Se o 5 cai, ninguém o levanta, e quem já está no chão vira baixa na hora.
- Baixa, para subir do E, é quem não foi levantado a tempo.
- Com o jogador caído, a câmera segue o médico; se o jogador for baixa, os aliados continuam sem loja.
- Os aliados acompanham o jogador, seguram o tiro com alguém da equipe na linha, erram até 9 graus e esquivam de 60% dos
  golpes. Não usam o gás e não compram nada; a reserva deles enche entre ondas.
- O Q saiu: o número só muda no vestiário do clube, porque agora outro agente já ocupa cada número.

**Ondas maiores** para compensar os quatro aliados, com moedas menores (5, 8 e 20) para a renda não subir demais.

**Erro corrigido:** apertados entre corpos, inimigos entravam na parede ou caíam do mapa, e a onda nunca acabava. As paredes
da sala agora são sólidas por dentro, e `WallGuard` devolve ao último lugar livre quem for empurrado para dentro.

## 21/12/2026: cura do 5, formações do 1, visão do 2 e doenças do gás

Mecânicas já decididas no GDD. O dono pediu para seguir o GDD à risca; todo número abaixo é provisório. Ficam em
`data/squad.tres`, `data/formation_*.tres`, `data/disease_*.tres` e `data/gas.tres`.

| Mecânica | Do GDD | Provisório |
| --- | --- | --- |
| Cura | Só o 5 cura | 30 de vida em quem está pior até 6 m, a cada 10 s |
| Linha reta | Mais velocidade | 15% |
| Retranca | O médico cura mais rápido | A espera passa 1,8 vez mais rápido |
| Leque | Mais campo de visão | Câmera 20% mais aberta |
| Visão do 2 | Campo de visão maior | Câmera 15% mais aberta |
| Doença | O gás pode deixar doente, conforme o corpo | 35% por uso: denso fica com Rigidez (15% mais lento), volátil com Tremor (7 graus de desvio) |

- A tecla da mecânica do número é E (Y no controle).
- A formação só vale com o 1 de pé e pelo menos dois aliados no lugar. Quem está fora do lugar não ganha.
- O grupo se forma em volta do jogador, seja qual for o número dele. O 1 de IA usa linha para andar, leque para lutar e
  retranca quando a vida média cai abaixo de 60%.
- A doença dura até o antídoto ou o recruta novo. Aliados de IA não usam o gás.
- O 3 ainda não tem mecânica própria: reconhecimento e chamada do herói dependem do mapa e da luta final (etapa 5).

**Dificuldade medida** com `tools/sim_mission.gd` (a IA joga pelo jogador, sem gás nem loja), com estes números:

| Missão | Vitórias |
| --- | --- |
| F | 6 em 6 (antes de um ajuste só nas ondas 6 e 7, que a F não usa) |
| E | 4 em 6, com uma delas perdendo dois agentes |
| D | 0 em 3 |

**Erro corrigido:** o bruto, por ser largo, ia e voltava atrás do muro sem nunca contornar, e a onda não acabava.

## 22/12/2026: gás completo, com 8 poderes e 3 corpos

O GDD pede cerca de 8 poderes e 3 tipos de corpo na primeira run. Nomes, efeitos e números são provisórios.

| Corpo | Poderes | Doença |
| --- | --- | --- |
| Denso | Pulso, Casca, **Arrasto** (puxa tudo em até 6 m, 5 s) | Rigidez: 15% mais lento |
| Volátil | Descarga, Vulto, **Rastro** (o caminho fere quem pisa, 6 s) | Tremor: 7 graus de desvio no tiro |
| **Poroso** | **Névoa** (inimigos quase não notam o agente, 6 s), **Sangria** (suga até 3 inimigos colados e cura, 5 s) | Pele fina: sofre 20% a mais |

- Arrasto e Rastro também ferem aliados. Sangria e Descarga só pegam inimigos.
- Arrasto, Rastro, Névoa e Sangria foram medidos só por testes e, no caso do Rastro e da Sangria, por uma captura de tela.

## 22/12/2026: a run fica salva entre missões

O GDD define que o jogo salva entre missões e permite sair e voltar.

- Salva ao sair para a missão e ao voltar ao clube: número, grau, dinheiro, melhorias, poder, doença e vida máxima.
- O arquivo é `run.json`, na pasta de dados do jogo (`user://`). Apagar o arquivo recomeça da equipe F.
- Provisório: fechar o jogo no meio da missão volta ao clube como estava antes dela, sem punição.
- O vestiário só é salvo na próxima ida para a missão.

## 22/12/2026: rodada tática, primeira parte (cobertura, atirador e tanque)

O dono achou o combate divertido, mas simples: "um action RPG comum, não parece tanto tático". Os papéis estão no GDD,
seção Inimigos. Esta parte tem três peças; controlador de grupo, mutação e Devorador vêm depois.

| Peça | Como ficou |
| --- | --- |
| Cobertura | Cinco caixas de 1,1 m que param tiros dos dois lados |
| Atirador | Linha de mira segue o alvo por 0,8 s, trava 0,23 s e atira: 32 de dano, até 11 m |
| Tanque | O bruto ganhou placa: para tiros num arco de 130 graus à frente. Gira a 95 graus por segundo |
| Grupos | De 5 a 7 inimigos misturados, no lugar de até 10 |
| Fogo amigo entre mutantes | A investida e o golpe em círculo do bruto ferem outros mutantes |

- Parede ou caixa no meio solta a mira do atirador. Golpe pesado também. Depois de atirar, ele muda de lugar.
- O tanque baixa a placa ao golpear. De lado, por trás ou de perto ele sempre apanha.
- A mira automática e os aliados preferem quem não está bloqueando. Os aliados andam em volta do tanque.

**Cada inimigo pesa mais**, porque são menos por onda:

| Inimigo | Vida | Velocidade | Dano dos golpes |
| --- | --- | --- | --- |
| Perseguidor | 40 para 75 | 3,8 para 5,2 | 20 para 26 e 15 para 22 |
| Investida | 30 para 60 | igual | 25 para 32 |
| Tanque | 150 para 280 | 2,4 para 3,0 | 40 para 48 e 30 para 38 |
| Atirador | 60 | 3,6 | 32 |

A chance de esquiva dos aliados caiu de 60% para 45%.

**Dificuldade medida** (IA no lugar do jogador, sem gás nem loja): F 4 em 4, E 3 em 4, D 1 em 4. São poucas partidas por
grau, então serve de direção, não de número exato.

## 22/12/2026: a equipe na mão do jogador

O dono jogou a primeira parte da rodada tática: dificuldade boa, mas ainda pouco tático, atirador injusto ou chato e aliados "muito
aleatórios". Pediu para o jogador solo mexer nas builds da equipe e alternar entre quem controla no combate.

- **Trocar de agente** a qualquer momento. Se o controlado cai, 0,7 s depois o controle passa para o mais perto de pé, com o 5 por último.
- **Ordens** focar, avançar, recuar e defender, só com o 1 de pé. Estavam no GDD como caminho comprado do 1.
- **Aliados previsíveis:** ficam no lugar da formação e atiram dali, mantêm o mesmo alvo até ele cair e só vão atrás com ordem. Em combate,
  a formação gira devagar. Se o jogador escolhe a formação, a IA do 1 não troca mais.
- **Cada número guarda** gás, doença e melhorias entre missões e no vestiário. O dinheiro é da equipe. Entre ondas, só quem a IA controlou a onda
  inteira ganha balas de graça.
- **Tanque preso:** ele empurrava a ponta do muro fino para sempre, e a onda não acabava. Corrigido, com teste.

| Atirador | Antes | Agora |
| --- | --- | --- |
| Dano | 32 | 26 |
| Linha seguindo, depois travada | 0,8 s e 0,23 s | 0,83 s e 0,37 s |
| Espera depois do tiro | 0,6 s | 1,25 s |
| Velocidade | 3,6 | 3,2 |

A linha ficou mais grossa. Ele não atira de fora da tela, só um por vez mira em cada agente, e para de fugir de quem chega a 2,4 m.

**Dificuldade medida** (IA no lugar do jogador, sem ordens, gás nem loja): F 3 em 4, E 4 em 4, D 1 em 4.

**Falta:** os 3 caminhos de cada número e a tela para escolhê-los, e botões de ordem no toque.

## 22/12/2026: os 15 caminhos de habilidade

O dono pediu os caminhos para montar as builds da equipe. Os nomes são do GDD; os efeitos, níveis e números são propostas, em `data/paths/`.

- **Pontos:** 1 ao chegar e 1 por missão vencida, para cada agente que voltou. Quem não foi salvo recomeça. São 3 níveis por caminho.
- **Escolha:** no clube, em três bases perto do vestiário, para o número atual. O efeito aparece embaixo da tela ao chegar perto.
- **Tecla E:** o 3 (suprimento e sobrecarga, espera de 18 s) e o 4 (granada, 12 s) ganham a deles ao aprender. A IA também usa.
- **Fogo amigo:** a granada fere aliados. O tiro que atravessa para antes de um aliado.
- **Tecla T** (protótipo): o sorteio de corpo e poder mantém os caminhos.
- **Fica para a missão completa:** o que depende do bunker (câmeras, armadilhas, mapa, reforços, herói).

**Dificuldade medida** (IA no lugar do jogador, caminhos ao acaso, sem ordens, gás nem loja): F com 1 ponto, 3 em 4; E com 2 pontos, 4 em 4;
D com 3 pontos, 2 em 4. Sem caminhos era 3, 4 e 1. São poucas partidas, então serve de direção.

## 22/12/2026: controlador de grupo e reforço pelas costas

O dono jogou com os caminhos: ainda pouco tático e fácil demais, sem problema em um agente específico. As builds não tinham o que resolver, então
a mudança foi nos inimigos, não nos números dos agentes.

- **Controlador** (baixo e largo, com dois braços): marca um círculo de 2,6 m que segue um agente por 0,85 s e trava 0,4 s antes de fechar. Quem está
  mais perto do centro fica preso por até 3,5 s; os outros no círculo são puxados e ficam lentos por 2 s.
- **Preso:** não anda nem esquiva, mas atira, golpeia e usa a mecânica. Qualquer dano no controlador solta. Depois, 1,5 s sem poder ser preso.
- **Em conjunto:** controlador e atirador se escondem atrás do tanque, e os mutantes preferem quem está preso.
- **IA:** o aliado preso atira em quem o prendeu. Os outros não vão soltar ninguém sozinhos: isso é decisão do jogador (ordem de focar ou troca).
- **Reforço:** quando metade do grupo cai, uma marca vermelha avisa por 1 s e outra leva entra do lado oposto ao da luta.
- **Ondas:** cada papel novo aparece antes com perseguidores (atirador na 2, controlador na 3, investida e tanque na 4).

**Dificuldade medida** (IA no lugar do jogador, caminhos ao acaso, sem ordens, gás nem loja): F com 1 ponto, 7 em 10; E com 2 pontos, 3 em 10;
D com 3 pontos, 1 em 6. Antes desta rodada: 3 em 4, 4 em 4 e 2 em 4.

O dono jogou e aprovou esta rodada ("Ficou bom", 22/12/2026).

## 22/12/2026: mutação pelo gás

Quando o 5 levanta alguém que usou gás desde a última limpeza, o gás sai do corpo e vira uma nuvem roxa. A doença acaba; a vida máxima gasta não volta
e o poder sorteado continua o mesmo.

- **Nuvem:** raio de 2 m, 8 s, não fere ninguém. Cada mutante que pisa tem 50% de chance, uma vez por nuvem. No máximo 2 mutados vivos.
- **Rugido:** 1,2 s, sofrendo 50% a mais de dano. Golpe pesado cancela, inclusive no tanque. Só na primeira mutação da sala o jogo para 0,8 s e a
  câmera chega perto; a janela para cortar começa depois disso.
- **Perseguidor:** 35% mais rápido e três pancadas seguidas, a última atrasada.
- **Investida:** ricocheteia na parede até duas vezes, virando para o agente mais perto.
- **Tanque:** placa também nos lados (270 graus); só as costas ficam abertas.
- **Atirador:** segundo tiro 50 quadros depois do primeiro.
- **Controlador:** prende dois de uma vez.

**Medido** (IA no lugar do jogador, 12 missões por linha, sem ordens nem loja):

| Quem usa gás a cada onda | Nuvens | Mutantes | Vitórias F / E / D |
| --- | --- | --- | --- |
| Ninguém | não contado | 0 | 3 / 1 / 1 de 4 |
| Só o agente do jogador | 11 | 6 | 3 / 2 / 1 de 4 |
| A equipe toda | 28 | 14 | 0 / 1 / 0 de 4 |

São poucas partidas. A última linha também paga a vida máxima do gás em cinco agentes, então a queda não vem só dos mutantes.

O dono jogou e aprovou a mutação ("Ficou boa", 22/12/2026).

## 22/12/2026: Devorador e mini-chefe

**Devorador** (baixo, vermelho-escuro, dentes à mostra): entra na onda 5 no lugar de outro inimigo, uma vez por missão.

- **Fome:** larga a equipe por qualquer mutante com menos de 90% da vida, a até 20 m. Com 70% ele quase nunca comia: a equipe matava a presa antes.
- **Refeição:** 3 s. Golpe pesado, sobrecarga ou matar a presa interrompem; ele espera 1,5 s para tentar de novo.
- **Crescimento:** cura metade da vida, fica 16% maior e guarda o dobro do dinheiro da presa. Traço por papel: perseguidor = velocidade; investida =
  investida; tanque = placa; atirador = cuspe em área; controlador = acerto deixa lento.
- **Mini-chefe:** com três refeições, rugido com foco da câmera, que ninguém corta. 1300 de vida e mais 60 de dinheiro.

**Golpes do mini-chefe** (em quadros de aviso): pancada atrasada 84; sequência 28, 22 e um final sorteado entre 22 e 52. Com metade da vida troca a
pancada por um salto que segue o alvo (72, dano 65, o golpe mortal) e uma onda em volta dele (66). Bote de 30 em quem recarrega, cura ou levanta alguém
na frente dele, no máximo a cada 3 s.

**Postura:** 100. Golpe pesado soma 20; acerto pelas costas, 6; sobrecarga, 40. Cheia, ele ajoelha por 3 s.

**Treino:** `-- chefe` no fim do comando abre a sala já na onda dele, com um save separado.

**Medido** (IA no lugar do jogador, sem ordens, gás nem loja):

- Já mini-chefe na onda 5: 7 vitórias em 12, com luta de 11 a mais de 148 s e mediana perto de 70 s (o GDD pede 60 a 90). As longas são de poucos
  sobreviventes atirando na placa de frente.
- Missões normais: F 5 em 9, E 4 em 9, D 1 em 6. Virou mini-chefe em 4 das 24.

**Defeitos corrigidos:** a loja abria se a equipe e o último mutante caíssem no mesmo golpe; inimigos de cena herdada vazavam nós de som.

O dono jogou e aprovou o Devorador e o mini-chefe ("Ficou bom", 22/12/2026). Rodada tática em cubos encerrada.

## 22/12/2026: corpo do agente 1 e fim das barras de vida

- **Pedido do dono:** nenhuma barra de vida em cima de agente nem de monstro. A vida vai para o HUD, que ainda será feito. Ficam as barras de
  recarga, de gás e a de postura do mini-chefe, que não são de vida.
- **Agente 1:** o modelo animado entrou no lugar do cubo (`agents/agent_model.gd`, `agents/agent_1/`). Os números 2 a 5 continuam em cubo.
  Nenhum número do combate mudou. A pistola na mão é um modelo próprio (`agents/weapons/`).

O dono aprovou o agente 1 no jogo (22/12/2026).

O dono aprovou a pistola e os braços corrigidos (22/12/2026).

O dono aprovou o modelo do agente 2 (22/12/2026).

Animações importadas a 60 quadros por segundo: `animation/fps=60` no `.import` de cada personagem. O padrão do Godot (30) deixava o movimento travado (22/12/2026).

Rifle do agente 2 aumentado em 10% a pedido do dono. O dono aprovou tudo daqui em diante e autorizou gastar os créditos da Tripo (saldo existente) em personagens e monstros, seguindo o GDD até o fim sem parar; relatório no final (22/12/2026).

## Bunker de três andares (22/12/2026)

A missão agora é o bunker (`levels/bunker/`). Um robô (`tools/sim_bunker.gd`) joga a missão inteira e mede tempo, dano por tipo de golpe e onde alguém trava. Correções que vieram dele:

- Colegas não se trancam mais na passagem: um atravessa o outro.
- Agentes e monstros deslizam na parede em qualquer ângulo.
- A IA sai de dentro do perigo marcado no chão (descarga do alagamento).
- O atirador da equipe avança quando há parede entre ele e o alvo, em vez de recuar.
- O elevador devolve 60 de vida a quem está de pé. Quem morreu de vez não é reposto na missão, como no GDD.

### Corpos dos monstros, vilões e heróis (22/12/2026)

- Os cubos dos inimigos deram lugar a 11 corpos animados, e os heróis de bloco a 3. As regras não mudaram: o `EnemyModel` só observa o inimigo e escolhe a pose, e o cubo continua como medida.
- O golpe da animação sempre cai no quadro do dano, seja qual for o tempo do ataque em `data/`.
- Aviso de golpe: o corpo avermelha e pisca branco no fim, como o cubo fazia. Mutado, fica com um véu roxo.
- Ao morrer, o inimigo sai do jogo no tempo de sempre, mas o corpo cai e afunda no chão.
- A pele é escurecida por `model_tint`, para manter o tom sombrio do GDD.
- As kill cams usam os corpos de verdade.
- Nenhum crédito foi gasto em animação: tudo foi feito por código.

### Módulos novos e travas do bunker (22/12/2026)

- Três módulos de equipe do GDD: **corredor de lasers** (o 2 mostra o ritmo e desliga; o alarme só dispara com quem o jogador controla), **cofre com bomba** (o 4 abre enquanto o 3 lê o diagrama; o 1 de pé faz o pavio correr mais devagar) e **atmosfera tóxica** (5, 3 e 2, nesta ordem). A porta pesada já existia como saída do andar 2.
- Entraram nos andares 2 e 3 do bunker, nos três do laboratório e nos dois últimos do metrô.
- A IA agora dá a volta em nuvem de veneno pelo caminho livre, em vez de travar na beirada.
- Sala lacrada, três consertos: os monstros que saíram dela voltam quando ela fecha; quem está no vão da porta é puxado para dentro; e ao abrir ela não revela mais portas que ninguém tinha aberto. Antes, esses casos podiam prender a missão.

### Co-op na mesma tela (22/12/2026)

- START num controle entra na missão e assume um agente da IA; START de novo sai e devolve o agente. Até 4 convidados, 5 jogadores no total. O lugar continua de um mapa para o outro.
- Cada jogador tem um `Pilot`, a cópia das ações com o próprio controle. O controle do convidado deixa de mexer no agente do dono da tela.
- Trocar de agente (o botão de sempre) pula quem já é de outra pessoa. Quem cai assume outro da IA, se houver.
- A câmera abre até 1,5 vez para caber todos. O convidado não passa de 12 m do dono da tela; se ficar para trás, volta para perto dele.
- Cores dos convidados: rosa, limão, laranja e verde-água, fora do código de cores do jogo.
- Resposta à pergunta em aberto do GDD: no co-op, o jogador pode assumir um agente da IA.

### Co-op online (22/12/2026)

- Um jogador abre a sala e os outros entram com um código de dez letras, que é o endereço dele. Até 5 pessoas. Quem chega com a missão correndo espera a equipe voltar ao clube.
- **Como funciona:** todas as máquinas jogam a mesma partida, com os mesmos comandos nos mesmos quadros, e o host fecha o pacote de cada quadro. O GDD previa a IA e o combate só no host. Mudei porque assim tudo que existe no jogo (módulos, contratempos, heróis, gás) funciona no online sem código próprio para cada coisa. O host continua decidindo quem entra, quem sai e o estado certo.
- A cada meio segundo as máquinas comparam o estado. Se alguma divergir, todas recomeçam o andar com os dados do host.
- Cada um vê o próprio agente na câmera e na tela. A equipe continua junta: ninguém passa de 12 m do agente do host.
- O jogo não para no foco da mutação no online, como o GDD pede. O convidado joga na run do host e a run dele não é tocada.
- Se o host cair, a partida acaba. Se um convidado cair, a IA assume o agente dele.
- **Limites:** todos precisam da mesma versão do jogo e, por enquanto, só PC com PC. Pela internet, depende de o roteador do host aceitar abrir a porta (UPnP); sem isso, falta um serviço de retransmissão, que é pago ou tem limite e fica para o dono escolher.
- Prova: `tools/net_probe.gd` roda as pontas nesta máquina. Três pontas, 2.700 quadros com botões sorteados, uma saindo no meio: estado idêntico.

### Som, menu e vida na tela (22/12/2026)

- Sons provisórios trocados: efeitos em camadas (golpe seco, corpo e cauda), um aviso próprio por tipo de ataque, passos e som de fundo por andar.
- Música em estados: a exploração toca sempre, a bateria entra com inimigo acordado e os metais entram com o chefe. Ela abaixa sozinha quando um aviso de ataque toca. Ninguém ouviu ainda: medi volume e duração, mas o gosto é do dono.
- Menu em Esc ou START: opções (música, efeitos, tela cheia, cenas de morte, menos sangue), sala online, desistir da missão (conta como perder) e sair.
- START no controle de quem já está jogando abre o menu; num controle novo, entra no co-op.
- A vida do jogador fica numa barra no canto, e a parte que o gás tirou aparece riscada. Continua sem barra em cima de ninguém.

### Clube de verdade (22/12/2026)

- Os clientes do clube são agentes com corpo e animação: conversam, bebem, fumam, servem e tocam. A banda toca no ritmo da música.
- Móveis, balcão, cortina e instrumentos próprios no lugar dos blocos.
- O nome do jogo aparece ao abrir e some ao andar.

### Recarga, socorro e clarão (22/12/2026)

- Recarga animada na pistola e nos dois rifles; ela dura exatamente o tempo da recarga da arma, com ou sem melhoria.
- Quem é levantado sobe do chão aos poucos, em vez de pular para a pose em pé.
- Clarão curto na boca do cano a cada tiro.

### Papéis novos, marcadores e online firme (22/12/2026)

- **Suporte:** fica atrás, corta metade do dano de até dois mutantes ligados a ele e refaz os que caíram (meia vida, sem dinheiro). Golpe pesado interrompe o ritual.
- **Espreitador:** quase invisível, ronda e pula no agente mais isolado. O 3 perto o revela, o 2 o enxerga de longe, qualquer dano o mostra. Os dois usam corpos que já existiam, com outra cor.
- Eles entram do laboratório 2 em diante, em `data/floor_*.tres`.
- **Marcadores rápidos** (Q, botão do meio do mouse, L3 ou botão de toque): um toque aponta o chão ou marca o mutante; segurar avisa perigo. Um por jogador.
- **Dano por grau:** a equipe sofre 65% no F, 75% no E, até 108% no A (`data/grades.tres`).
- **Gás tóxico:** uma mancha por sala, longe das portas.
- **Transparência:** a do próprio nó não aparece no modo gráfico do jogo. Use `MeshFade`. O disfarce do 5 também não aparecia.
- **Online:** cada mapa começa com um mundo físico novo. O antigo guardava a ordem dos corpos e as máquinas se separavam em cantos de parede.

### Treino, entalo e painel de senha (22/12/2026)

- **Treino no clube:** uma base nova melhora os quatro atributos de todos os números: dano, vida, velocidade e tolerância ao gás. Os quatro nomes se revezam na mesma base; quem pisa fica com o da vez.
- Cada vitória dá 1 ponto de treino, separado do ponto de caminho. Números em `data/paths/path_0_*.tres`.
- **Mutante congelado:** espremido entre parede e colegas, ele perdia o chão e parava de vez; numa sala lacrada, prendia a missão. Corrigido em `MovementMath.fall`. Quem entala passa pelos colegas por meio segundo, nunca pela parede.
- **Painel de senha:** só pessoas trocam os números. Antes, os aliados em formação pisavam nas bases e bagunçavam a senha.
- **Aliados:** contornam o perigo no chão por um lado só, sem ir e voltar, e entram na base para onde foram chamados mesmo com a equipe em volta.
- **Graus C, B e A** mais brandos: inimigo com 115%, 120% e 130% da força, e dano sofrido de 80%, 85% e 95%. E e D também: 70% e 75%.
- **Corpos largos** (Bruto, Tanque, chefes) têm caminho próprio, só por passagens onde cabem. Antes entalavam em frestas de 1 metro.
- **Jogador congelado:** a física às vezes agarrava o corpo no próprio piso, sem parede por perto. `WallGuard.unstick` solta. Valia para agentes e mutantes.
- **Mutante largo num recanto estreito** se espreme até achar folga (`BodySqueeze`), sem atravessar parede.
- **Medição com o robô** (18 missões inteiras, nenhuma parada): vence 3 de 6 no F, 2 de 6 no D e 1 de 6 no B, em 8 a 14 minutos quando chega ao fim. É a IA jogando sozinha, não uma pessoa.

### Jogo exportado para Windows (22/12/2026)

- `export_presets.cfg` gera `build/windows/GAS.exe`, um arquivo só. Nem o jogo gerado nem os modelos do Godot (`tools/godot/modelos/`) vão para o Git.
- Comando: `tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path . --export-release Windows build/windows/GAS.exe`
- Testes, ferramentas e arquivos de arte brutos ficam de fora.
- Conferido fora da pasta do projeto: o clube e o primeiro andar do bunker abrem sem erro.

### Levantamento contra o GDD (22/12/2026)

A lista completa, com as fontes, está em [levantamento.md](levantamento.md).

- **Kill cam:** mostra o corpo de quem matou, inteiro no quadro, inclusive os chefes. A mesma morte não se repete em seguida: o mutante mata de outro jeito. O choque pisca 2,5 vezes por segundo; antes eram 7,5, e o limite seguro é 3.
- **O 5 ataca:** com o caminho Química, a mecânica do número também joga um frasco no inimigo mirado. Ele deixa uma mancha de gás por 4 segundos que fere quem pisa, inclusive colegas, a cada meio segundo. Dano 6 por nível, em `data/squad.tres`. A IA só joga se não há colega em volta do alvo. Usa a mesma espera da cura.
- **Reanimação:** o caído também espera mais (25%, 40% e 50%), além de levantar mais rápido.
- **Esquadrão Alpha:** a promoção mostra quantas missões e quantos agentes enterrados custou. **Nova carreira**, no menu do clube, recomeça da equipe F; é preciso segurar o botão por 1,5 segundo.
- **Menu:** páginas Conforto (tremor de 0 a 100%, vibração, cenas de morte, menos sangue), Teclas (troca teclado e mouse; o controle fica como está) e Créditos, com as licenças do Godot. Gráficos em três níveis: o baixo desenha 75% da resolução sem suavizar, o médio suaviza 2x e o alto 4x.
- **Vibração** no controle ao acertar, apanhar, usar o gás e morrer. Só no controle de quem joga. Ninguém testou num controle de verdade.
- **Tecla T** (sortear recruta) só funciona dentro do editor.
- **Online:** a versão subiu para `gas-2`. Quem tem a versão antiga não entra na sala.
- Os números do frasco e da Reanimação são chute inicial, a acertar jogando.

## 24/12/2026: loja do barman, kill cam e Meteoro

Pedidos do dono. Não havia fase pendente nos documentos.

**Loja**

- O barman monta o balcão no fim do andar. Ficar na base abre a tela de compras: o barman, a lista com preço, o que cada item faz e quanto dinheiro sobra.
- O jogo espera enquanto a tela está aberta. A loja não oferece nem vende o que não muda nada para a equipe.
- A compra usa os botões de 1 a 5, então no online todas as máquinas compram igual. O clube usa a mesma tela para os equipamentos.

**Kill cam**

- Cenas refeitas: susto antes do golpe, meio passo na chegada, pausa no impacto, círculo que abre e fecha, e o número de quem morreu.
- Sangue novo: jatos que viram mancha no chão, poça que cresce e respingos que escorrem na lente.
- Ossos e entranhas saem do corpo. As tripas são uma corda com peso, que cai e se enrola. O choque mostra o esqueleto.
- **Menos sangue** troca tudo isso por estrelas e fumaça. Um teste confere que não sobra nenhuma mancha nem tripa.

**Meteoro**

- Cena nova em órbita, com 5,6 segundos: braços cruzados e olhos fechados sobre a Terra, o chamado apita três vezes, ele abre os olhos e mergulha em chamas. O ataque pula a cena, menos no online.
- Ele cai no mapa inteiro: a câmera abre 2,4 vezes, mostra todas as salas já abertas, e a bola de fogo chega ao chão com 18 metros de raio. O impacto cobre a tela.
- Sobra o mapa queimado, com fogo em cada sala aberta e ele de pé na cratera, por 2,8 segundos antes da kill cam (`RUIN_FRAMES`).
- Se a equipe derruba o vilão antes do impacto, ela vence e ele só pousa. São 132 quadros de queda (`fall_frames`).
- O clarão branco antigo saiu. São dois clarões, com mais de 2 segundos entre eles.

**Gestos dos agentes**

- O 5 estende a mão ao curar, o 3 fala no rádio ao chamar e o 1 aponta ao mandar. É feito por código, por cima da animação, e não prende o agente.

**Online**

- A versão subiu para `gas-3`. Quem tem a versão antiga não entra na sala.

**Conferido**

- 352 testes passam.
- Três missões do robô terminaram sem travar: venceu no F e no C, perdeu no D.
- Online nesta máquina: 3.000 quadros de missão e 1.900 com a cena, a queda do Meteoro e a volta ao clube, sem diferença entre as pontas.

**Exportação para Windows**

- **Defeito achado:** o `GAS.exe` de 22/12 estava sem mutantes nas salas comuns, com o tempo de golpe dos chefes errado e com o rifle de precisão e o de assalto nos números errados. Ao converter os dados para binário, o Godot 4.8 apagava as listas compactas (`PackedStringArray` e `PackedInt32Array`).
- **Correção:** `editor/export/convert_text_resources_to_binary` desligado em `project.godot`, com teste em `tests/unit/test_export.gd`.
- **Conferido no arquivo novo:** os 2.934 valores de dados e cenas são iguais aos do projeto, e a missão do robô (semente 5, grau D) termina igual nos dois.

## 24/12/2026 (tarde): barman no mapa, letras novas e mortes atuadas

Pedidos do dono: o barman parecia uma foto, as letras e o layout estavam amadores, e as animações pareciam um recorte rolando. Ele pediu para deduzir pela direção de arte.

**Loja**

- O barman só existe no clube e no balcão entre andares: balcão pequeno, prateleiras com garrafas atrás e ele de pé no mapa. Comprar leva a câmera até a frente dele, e a lista abre ao lado. Nada de retrato.
- A mercadoria fica em cima do balcão, com o preço. Ele mostra a escolhida, entrega a comprada e, na troca, guarda tudo e tira outras da estante.
- **Estoque sorteado:** 3 itens por andar, entre 9; no clube, 2 equipamentos, que mudam a cada missão.
- **Ver outras coisas** troca o estoque por dinheiro: 10 no andar, mais 10 a cada troca; 20 no clube, mais 20. Volta ao preço inicial no andar seguinte. Números em `data/shop.tres` e `data/shop_club.tres`.
- Quatro itens novos, que valem até o fim da missão: Colete, Filtro novo, Botas leves e Bala perfurante. Os preços são chute inicial, a acertar jogando.

**Letras e telas**

- Fonte própria, **GAS Grotesk**: larga, pesada e apertada, como o número pintado no capacete. É a Inter modificada, com a licença dela em Créditos. Vale para o jogo inteiro (`ui/style/gas_theme.tres`).
- Títulos em tinta descascada; janelas como remendo de borracha costurado, da cor do uniforme.
- Refeitos com isso: menu, opções, loja, vida, gás, equipe, minimapa, título e o laudo da kill cam.

**Mortes**

- Quem morre agora atua a cena inteira, num clipe feito para ela (`art_source/morte/atuacao.py`): susto, golpe, reação e queda, com mãos e cabeça que chegam depois do corpo. Antes, o corpo parado era empurrado e girado.
- **Mordida:** o corpo procura a cabeça, corre sem ver e tropeça nela. **Esmagado:** um braço sai de baixo da fera, bate no chão pedindo para parar e dá tchau. **Furado:** o segundo espinho passa pelo buraco, ele respira aliviado e cai. **Engolido:** as pernas somem em quatro goladas. **Choque:** o corpo vira cinza e o esqueleto fica de pé até perceber. **Fogo amigo:** a vítima cai apontando, e o colega disfarça e sai na ponta do pé.
- As feras usam o golpe do jogo, com preparo, contato no lugar certo e peso ao pousar. O que voa cai mais rápido e assenta.
- A tela fecha em volta da piada. Com **Menos sangue**, as mesmas atuações, sem osso nem tripa.

**Peso no jogo** (`systems/fx/body_sway.gd`)

- Agentes e mutantes se deitam para onde arrancam e para dentro da curva, vão para trás ao frear e levam o tranco na direção do golpe. Quanto mais alto o corpo, menos ele se mexe.
- Mutante morto cai para longe do golpe, não sempre para o mesmo lado. É só aparência: nenhuma regra mudou.

**Online**

- A versão subiu para `gas-4`. Quem tem a versão antiga não entra na sala.

**Balcão e luta**

- O balcão entre andares só abre com a sala calma: com mutante vivo perto da equipe, ele espera. Descer continua livre.
- Antes, se o chefão caísse com um mutante de pé, a loja abria no meio da luta e podia parar o jogo sem o jogador pedir. Foi o que travou o robô numa das missões.

## 24/12/2026 (noite): paleta e arte com o gerador de imagens do Codex

Pedido do dono: usar o gerador do Codex para melhorar o visual conforme o GDD, sem cara de IA, em preto, cinza, roxo e vermelho.

**Onde entra cada cor**

- Preto e cinza: equipamento, janelas e cenário. Roxo: gás e item escolhido. Vermelho: sangue, perigo e o veludo do clube.
- Exceções de propósito: azul-gelo para cura e tecnologia e amarelo claro para o dano do jogador, porque informam na luta; as cores de cada convidado no co-op; e a roupa dos heróis, igual às referências.

**O que o gerador fez, e como não ficar com cara de IA**

- Só duas coisas: material de verdade, sem luz pintada (concreto, laca, veludo, papel de parede, azulejo, aço e carne), e impressão de poucas tintas (capa, três cartazes, fundo das mortes, pincelada e chamas). Nada de brilho, neon ou degradê.
- Todo texto é letra do jogo por cima, nunca desenhado pelo gerador.
- Originais e pedidos em `art_source/superficies`, `capa`, `cartazes`, `palco`, `chamas` e `interface`. Os scripts de lá refazem o que o jogo usa.

**No jogo**

- **Abertura nova:** a capa na tela toda, com o traço tremendo como desenho refeito, e o menu na parte vazia: Jogar, Jogar online, Opções, Créditos e Sair do jogo. O clube aparece quando se escolhe jogar. O agente não anda enquanto isso.
- **Menus:** item escolhido em pincelada roxa, no lugar do latão. Vida em cinza claro, vermelha quando baixa. Dinheiro em cinza claro.
- **Clube:** xadrez de pedra preta e cinza, papel de parede roxo, balcão de laca preta, cortina de veludo, luz vermelha no palco e cartazes de Shark, Meteoro e Quickstep na parede.
- **Andares:** concreto cinza no bunker, claro com faixa roxa no laboratório, azulejo no metrô. A carne sobe do rodapé, com borda escura, em vez de manchas soltas. Mutantes menos alaranjados, mais osso e carne.
- **Mortes:** fundo de cartaz impresso, em cinza ou roxo, e piso de concreto. O fogo do Meteoro ficou vermelho, e as chamas no chão são desenhadas em quatro quadros; antes eram cones.
- **Vazamento tóxico** agora é vermelho escuro. Era verde-amarelado; roxo continua só para o gás dos poderes.

**Conferido**

- 374 testes, em 46 arquivos, passam na verificação completa.
- Cinco missões inteiras jogadas pelo robô (bunker, laboratório e metrô): cinco vitórias, nenhuma travada, nenhum erro.
- Online nesta máquina, com a queda do Meteoro: 2.400 quadros com a mesma conta nas duas pontas.
- Telas, lojas, nove andares e sete mortes fotografados na paleta nova.
- `build/windows/GAS.exe` exportado de novo, com os mesmos dados do projeto.
- Falta gente: jogar, ouvir os sons, e dizer se a paleta cansa ou se algo some no escuro.

## 24/12/2026 (madrugada): luta com finalização e efeitos desenhados

Pedido do dono: a luta estava confusa, um laço de só bater, e o mais seguro era não fazer nada. Desenho aprovado: [2026-12-24-luta-finalizacao-design.md](superpowers/specs/2026-12-24-luta-finalizacao-design.md).

**Cair, levantar e finalizar**

- Mutante com a vida zerada cai, com um anel e os segundos no chão: 6 s nos comuns, 7 s no Brutamontes e no Devorador, 8 s em capangas e vilões. Se ninguém o finaliza, levanta com metade da vida (chefes, 15%).
- Só o jogador finaliza, com o botão de **Golpe** perto do caído. Dura 0,7 s, protegido, e o impacto empurra os comuns em volta. A câmera não muda. O dinheiro só cai aí.
- Mutante também finaliza agente caído: depois de 4 s no chão, um só por vez, em 1,5 s, com a marca piscando em vermelho e aviso sonoro. Golpe de jogador, golpe pesado ou derrubar o mutante interrompe. Finalizado, o agente está perdido na missão.
- O Suporte levanta um caído com 70% da vida, em vez de recriar mortos. O Devorador prefere caídos. Portão, loja e vitória esperam a finalização. O cartão-chave cai na primeira queda e fica no chão.
- A finalização é um arquivo em `data/finishers/`, pronta para outras serem vendidas na loja.

**Ordem na luta**

- No máximo 3 mutantes comuns atacam ao mesmo tempo a equipe inteira (4 em D e C, 5 em B e A). Eram 2 por agente, até 10 juntos. Quem espera ronda a 4,5 m.
- Cada aliado segura um mutante diferente, até um jogador bater nele.
- Dano do aliado da IA: 30%. Vida dos mutantes comuns: 42% da antiga (Perseguidor, 75 para 31). Capangas, vilões e o Devorador chefe: 70%. O desenho dizia 50% e 60%, mas o robô medindo só chegou a 23% do dano com esses números.
- Parado 4 s numa luta, o jogador chama o dobro da atenção, uma vaga de ataque fica para ele e o mutante mais perto vem buscá-lo. Andar não conta como agir.

**Efeitos**

- 17 desenhos em tinta no lugar de bolas, cubos e barras: pincelada do golpe, impactos, lascas, clarão de arma, rastro de tiro, poeira e onda do gás. Somem de fora para dentro, como tinta secando.
- Golpe e tiro de aliado só levantam uma poeira cinza, sem clarão, tremor nem pausa, e soam mais baixo. A mira do aliado não aparece, e o rótulo dele some durante a luta.

**Números do robô**, grau F, sementes 1 a 4, antes e depois:

| | Antes | Depois |
|---|---|---|
| Lutando: parte do jogador no dano da equipe | 18% | 33% |
| Lutando: andares 1, 2 e 3 vencidos | 4, 3 e 1 de 4 | 4, 3 e 4 de 4 |
| Parado: andar 1 vencido | 3 de 4 | 0 de 4 |
| Partidas travadas | 5 de 24 | 0 de 16 |
| Quadro no 1% mais pesado | 7,7 ms | 6,2 ms |

- O robô "parado" ainda age 5 de cada 50 segundos de luta, para não empacar a medição.
- O robô (`tools/sim_bunker.gd`) aprendeu a finalizar e ganhou as opções `GAS_IDLE`, `GAS_NUM` e `GAS_FLOOR`.
- A versão do online subiu para `gas-5`. A prova (`tools/net_probe.gd`) ganhou a opção `briga`, que põe mutantes acordados em volta da equipe, e deixou de apertar "desistir", que acabava com a missão no quadro 900. Duas pontas, 2.400 quadros, graus F e B: 24 e 17 quedas, 8 e 3 finalizações, 1 e 3 agentes perdidos, estado idêntico.
- A prova achou um erro que os testes não viam: um arquivo de dados citava o agente, e a missão não compilava quando esses scripts carregavam em outra ordem. Corrigido, com teste.

**Ainda fora:** o escudo do Brutamontes, o cartão-chave, a couraça do vilão e outras peças em bloco são da parte do acabamento. Loja em grade, melhorias por classe e por missão, e sons vêm depois.

## 24/12/2026 (fim da noite): botão de interação e loja em grade

Pedido do dono: tirar os círculos do clube em que era preciso ficar em cima, com um botão no objeto do cenário de cada tela, e vender itens e habilidades com o barman, os dois em grade. Desenho e referências: [2026-12-24-loja-interacao-design.md](superpowers/specs/2026-12-24-loja-interacao-design.md).

**Usar as coisas do clube**

- Os sete círculos saíram: missão, vestiário, balcão, treino e os três dos caminhos de habilidade.
- Chegar a 1,5 m do objeto o acende e mostra o botão, com a tecla em uso: **E** no teclado, **Y** no controle. Clicar ou tocar no próprio botão vale igual. Números em `data/interact.tres`.
- Porta de aço, na parede do fundo: a missão. Barman: compras. Armários: vestiário. Saco de pancada, no canto: treino.
- No co-op nada mudou: só o dono da tela ou da sala usa.

**Loja em grade**

- Cartões com figura, nome, preço e estado (comprado, bloqueado, sem dinheiro), e o escolhido em detalhe num painel fixo ao lado. A lista acabou, no clube e no fim dos andares.
- O barman do clube tem duas partes: **Itens** e **Habilidades** do número atual, 3 caminhos por 3 níveis. As habilidades só se compram ali.
- O armário tem **Agentes**, para virar outro número, e **Equipamento**, para vestir o que a equipe já comprou. O treino é a mesma grade, 4 atributos por 3 níveis.
- Setas, WASD, direcional e analógico andam para os quatro lados. Enter ou A leva. Q e E, ou LB e RB, trocam de parte. No mouse e no toque, o primeiro toque escolhe e o segundo leva; as teclas 1 a 5, que antes compravam na hora, seguem a mesma regra.
- Preços, níveis, sorteio e o que fica gravado são os de antes.
- Sobre o balcão fica só a peça escolhida, sem etiqueta. Antes ficavam todas, com o preço.
- 20 peças novas feitas por código, para as melhorias e a troca de mercadorias. As 38 figuras dos cartões são fotos dos modelos do jogo, provisórias até a arte do ImageGen; `tools/shoot_cards.gd` refaz todas em cerca de 20 segundos.

**Erros achados no caminho**

- O A do controle não comprava nada: o Godot não o liga a "confirmar". Corrigido na tela de compras. No menu do jogo continua assim.
- O balão do barman encolhia enquanto a fala era escrita, e a tecla dentro dele parecia solta.
- O analógico um pouco torto andava sozinho na grade. Agora só conta depois da metade do curso, só nas telas; o andar do agente não mudou.

**Conferido**

- 48 testes novos para o botão, a grade, as prateleiras, o detalhe e o enquadramento, e os do clube refeitos. Todos passam.
- O clube jogado por roteiro só com teclas e só com o controle, com apertos simulados: 12 passos de 12 em cada um, da compra à porta da missão, com a run gravada, fechada e reaberta.
- Online com dois jogos nesta máquina, cada um com a sua janela: 19 comparações em 950 quadros, todas iguais, com o convidado apertando as mesmas teclas sem efeito.
- Avisos e telas fotografados em 1920x1080, e a loja também em 4:3, 16:10 e 20:9. Em 4:3 o barman saía cortado; a câmera agora abre conforme a altura da tela.
- Falta gente: controle e toque de verdade, ouvir os sons, jogar online pela rede, e dizer se dá para achar cada objeto sem ninguém explicar.

**Ainda fora:** melhorias por missão com roleta, finalizações vendidas, e os círculos que restam na missão: o balcão e a descida no fim do andar e as estações do bunker.

## 24/12/2026 (noite): sons de interface e tiro final

Pedido do dono: os sons de clique doíam de ouvir, e a finalização devia ser um tiro, com o monstro deitado. Desenho e referências: [2026-12-24-acabamento-design.md](superpowers/specs/2026-12-24-acabamento-design.md), partes 4 e 5.

**Sons de interface**

- Os nove sons (mover, confirmar, voltar, tecla, ordem, comprar, senha certa, senha errada e porta) foram refeitos com batidas gravadas. Saíram os apitos.
- Volume sentido, em dB, antes e depois: comprar −13 e −31; senha certa −13 e −31; ordem −14 e −37; porta −21 e −29; tecla −22 e −30. O tiro da pistola fica em −28, e nenhum som de interface passa dele.
- Opções ganharam a linha **Interface**, com volume próprio.
- `python tools/make_audio.py ui` refaz os nove e para com erro se algum passar do limite.

**Tiro final**

- O agente para de pé ao lado do corpo deitado, aponta para baixo e atira, com a arma, o som e o clarão dele. Não gasta bala. Os tempos são os mesmos: 0,7 s, com o impacto no quadro 26.
- O mutante tomba para longe do golpe. O anel, a contagem e o alcance agora ficam no corpo; antes ficavam onde os pés estavam.
- Quem vem dos pés fica do lado em que a câmera mostra os dois: atrás do corpo baixo, na frente do Brutamontes.
- O escudo do Brutamontes e o do capanga grande caem no chão com eles. O Devorador tomba de lado; antes ficava em pé, só murcho.
- A "Coronhada" continua pronta em `data/finishers/coronha.tres`, para ser vendida.

**Erros achados no caminho**

- O clarão de todo tiro do jogo apontava para o chão: o marcador na boca do cano estava virado nos cinco agentes.
- O tiro torto do fuzil de um aliado da IA feria um amigo em 3% das lutas medidas (19 em 631). Agora, 0 em 384.

A versão do online subiu para `gas-7`.

## 24/12/2026 (noite): HUD em cartões

Pedido do dono: a HUD do personagem estava ruim e confusa. Desenho e referências (Helldivers, Hades, Deep Rock Galactic): [2026-12-24-acabamento-design.md](superpowers/specs/2026-12-24-acabamento-design.md), parte 3.

- **Seu cartão**, na base à esquerda: número e grau, vida em número e em barra com a parte que o gás tirou riscada, cápsulas de gás, poder ("?" até o primeiro uso), doença em etiqueta vermelha, silhueta da arma, balas, reserva e a espera da tecla E.
- **Um cartão por aliado:** número, grau, arma e vida. Caído, fica vermelho com os segundos que restam. O 5 tem a cruz azul, que enche enquanto espera e acende quando está pronta. Tocar no cartão troca de agente.
- **Uma etiqueta só** para a ordem, escrita, e a formação, desenhada com os lugares de verdade. O desenho apaga quando a formação se desfaz.
- Andar, mapa e dinheiro ficaram menores, no alto. O mapa encosta no canto.
- "Corpo denso" saiu da tela e foi para **Menu > Agente**, com função, vida, arma, poder e doença.
- O nome do andar aparece grande por 4 segundos e some. O nome pequeno fica no canto.
- Com controles de toque, os cartões sobem para o alto. O botão de menu foi para a direita, ao lado do mapa.
- No co-op, a faixa do cartão tem a cor de quem comanda aquele agente.
- `ui/hud/hud_layout.gd` guarda o lugar de cada peça. Um teste confere que nada se sobrepõe em 1280×720, 1920×1080, 2400×1080 e 4:3, com e sem toque.
- Cada cartão só se redesenha quando algo que ele mostra muda; antes tudo era refeito a cada quadro.

## 24/12/2026 (noite): corpos com textura de verdade

Pedido do dono: os personagens continuavam estranhos, talvez por falta de textura. Referências: as três folhas de `references/`, o [guia de personagens do Dota 2](https://help.steampowered.com/en/faqs/view/0688-7692-4D5A-1935) e, para a placa, o [Bulwark do Darktide](https://darktide.gameslantern.com/enemies/bulwark). Desenho: [2026-12-24-acabamento-design.md](superpowers/specs/2026-12-24-acabamento-design.md), parte 2.

- Os cinco agentes, os 11 mutantes e os três heróis ganharam relevo, brilho por peça e sombra nas dobras. Antes tinham só uma cor com o mesmo brilho em tudo.
- **Agentes:** continuam só de preto. Tecido, couro, plástico, metal e vidro se separam por tom e brilho. Armas, rádio, maleta e a rede do 2 escureceram junto.
- **Mutantes:** do rosa para osso e roxo de hematoma, com mãos e pés escuros. O Espreitador é cinza azulado; o roxo puro fica para o gás.
- **Capangas e vilões:** roupa quase preta e pele com relevo, como na folha do dono.
- **Heróis:** as cores são as mesmas; só ganharam volume, trama e brilho.
- **Placa do Brutamontes e do capanga grande:** era uma caixa lisa solta na frente deles. Agora é uma laje de aço com fresta e marcas de tiro. A mão esquerda segura a borda; no golpe a placa abre como porta (antes afundava no chão) e, na queda, fica no piso.
- Capacete, bota e lente refletem as lâmpadas de `levels/surface/reflexos.tres`. A luz da sala não mudou.
- A câmera de morte e os agentes do clube usam os mesmos corpos.

**Medido:** luz média do pé e da cabeça, de 0 a 255. Agentes 22 e 46 (antes 41 e 41); Brutamontes 24 e 61; o mais próximo é o Espreitador, 19 e 36. A regra pede 15 de diferença, e `tests/unit/test_bodies.gd` cobra isso, o relevo, o brilho e o preto dos agentes.

**Como refazer um corpo:** gere o modelo como antes e rode `python art_source/corpos/vestir.py <nome>`. Sem isso o teste acusa a falta. Para mudar a pintura: `assar.py` (só se a malha mudar), `pintar.py` e `vestir.py`.

## 25/12/2026: a base da G.A.S e o bar refeito

Pedido do dono: um bar melhor, um Hall da Fama com troféus desbloqueáveis, banheiro, dormitórios para trocar item e roupa, e a ideia de um bunker que é a base, com o bar sendo só onde eles passam o tempo. Desenho, referências e como usar os materiais: [2026-12-24-base-gas-design.md](superpowers/specs/2026-12-24-base-gas-design.md).

- **A base:** seis salas em que se anda, com porta que corre quando alguém chega. O jogador nasce no bar. Letras no chão dizem para onde ir.
- **Bar:** balcão com fundo aceso e garrafas em fileira, seis mesas em arco viradas para o palco, sofás na beira, sinuca, dardos e fliperama. Um abajur em cada mesa e o resto mais escuro. Concreto, vigas e canos aparecem por trás do clube.
- **Memorial:** uma plaquinha por agente perdido na carreira. Usar puxa um brinde.
- **Hall da Fama:** 13 troféus. Bloqueado é silhueta com o progresso (12/50); ganho é a peça em metal com o nome. Metas em `data/trophies/`.
- **Dormitório:** cinco camas e cinco armários, com as mesmas telas do vestiário antigo.
- **Banheiro:** a descarga esfria o chuveiro de quem está no banho; a cabine ocupada responde a quem bate.
- **Treino:** o saco de pancada saiu do bar. O estande tem quatro alvos, 30 segundos por rodada e recorde, e não gasta a bala da missão.
- **Saída:** a missão começa no elevador.
- Troféus e recordes ficam em `user://trophies.json` e não somem com **Nova carreira**.

**Erros achados no caminho**

- O agente sumia atrás da parede ao passar para o bar e para o banheiro: as duas paredes não recebiam o lugar dele, e a folha da porta recolhida tapava o furo. Eram 50 pontos do chão; agora nenhum, com teste.
- As plaquinhas do Hall apareciam por cima do bar. Agora só para quem está no Hall ou na porta dele.
- A sombra do sol ficava borrada: com câmera paralela o Godot espalha a sombra até o fim do alcance da câmera, que era de 4000 m. No clube passou a 60 m.
- A mesma madeira clareava ao ir para a direita da tela, por causa do reflexo. Material fosco não reflete mais.
- O vão entre o banco e a cabine do banheiro tinha 0,9 m e raspava no agente. Foi alargado.

**Medido**

- Tempo de um quadro no PC, do primeiro jeito para o de agora: bar 2,99 para 1,98 ms; Hall 3,05 para 1,52 ms. O clube antigo, com uma sala só, dava 1,81 ms.
- O maior gasto era a animação dos figurantes. Quem está calmo anda 30 vezes por segundo, e quem está fora da tela não anda.
- Da abertura até a missão, passando por todas as salas, são 140 metros a pé, com pior quadro de 7,1 ms.

**Conferido**

- 31 arquivos de teste ligados à base, ao clube e ao online: 266 testes, todos passam.
- Online com dois jogos nesta máquina e botões sorteados: 35 amostras de 35 iguais, e os mesmos 8 usos de objeto no mesmo quadro.
- Todas as salas fotografadas em 1920x1080, com antes e depois do bar.
- Falta gente: controle e toque de verdade, ouvir os sons, jogar online por duas redes, e dizer se dá para achar cada sala sem ninguém explicar.

A versão do online subiu para `gas-8`.

## 25/12/2026: salas do bunker com cara própria

Pedido do dono: as salas estavam genéricas, com texturas simples, e havia um "ruído ruim" na tela. Desenho e referências (Ruiner, Hades, Shadowrun Hong Kong, League of Legends): [2026-12-24-acabamento-design.md](superpowers/specs/2026-12-24-acabamento-design.md), parte 1.

- **15 tipos de sala**, cada um com um marco, uma cor de luz, um piso e o nome pintado no chão, com o número do andar e a seta da saída: entrada, saída, dormitório, depósito, máquinas, triagem, laboratório, refeitório, celas, tanques, oficina, arquivo, corredor, dutos e passagem. Valores em `data/rooms/`.
- Cada sala tem as próprias peças, feitas por código e com partes do kit de fábrica do Kenney, no lugar dos sete modelos que vestiam todas. Toda peça que segura tiro tem 1 m ou mais.
- Chão, parede e metal com cor, relevo e brilho do Poly Haven. Vermelho, roxo de gás, azul de cura e amarelo de dano não entram em móvel nem em luz; um teste recusa.
- A parede da frente é sempre baixa (0,42 m). A do fundo fica inteira só na sala do agente desta tela, e a troca leva 0,2 s. O pontilhado que cobria os agentes saiu.
- Andar 1 limpo, andar 2 alagado, andar 3 com carne.
- **O que não mudou:** colisão, caminhos, proteções, portas e sorteio. Comparado com a versão anterior em 400 sementes: 4.400 salas, nenhuma diferente.
- **Ainda com a cara antiga:** laboratório (graus D e C) e metrô (graus B e A), até o dono aprovar o bunker em jogo (graus F e E). **O dono aprovou o bunker em 25/12/2026, pelas fotos dos três andares.** Depois pediu só a correção de três pontos fracos (veja o fim deste arquivo). Laboratório e metrô não foram mexidos.

**Erros achados no caminho**

- O pontilhado em volta dos pés de todo mundo era a sombra do sol: a câmera enxergava 4.000 m, e o Godot espalhava a sombra por tudo isso. Agora ela enxerga só o que cabe na tela.
- `Array[PackedStringArray].find()` do Godot 4.8 devolve −1 mesmo quando o elemento está lá. O desenho da sala agora é guardado pelo número dele.
- O mapinha se redesenhava a cada quadro.

**Peças e materiais:** para refazer uma peça, rode no Blender 5.2 o script dela em `art_source/bunker/` (`pecas.py`, `paredes.py`, `trabalhos.py` ou `letras.py`), importe e rode `python art_source/bunker/materiais.py pecas`. Material novo entra em `materiais.py`.

## 25/12/2026: os círculos da missão viraram objetos

Decisão do dono: nenhum círculo no chão para ativar coisas; no lugar, um botão no objeto do cenário. Referências: [geradores do Dead by Daylight](https://deadbydaylight.wiki.gg/wiki/Generators), que são o próprio objeto e mostram nele o quanto falta; [Salvage Operation do Deep Rock Galactic](https://deeprockgalactic.wiki.gg/wiki/Salvage_Operation), em que a equipe fica perto enquanto o trabalho anda; [Josh Bycer, sobre botões que mudam com o lugar](https://www.gamedeveloper.com/design/implementing-context-sensitive-commands-in-ui-design); e a [manivela do Resident Evil 4](https://www.evilresource.com/resident-evil-4-remake/items/checkpoint-crank), para o guincho.

- **19 trabalhos, cada um num objeto:** cofre, quadro com o diagrama, central de alarme, terminal da porta trancada, mesa que controla os lasers, poste da câmera, válvulas, duto de ar, gerador, caixa de luz, leitor de gás, guincho, entulho, ferido, painel da senha, rádio dos heróis e posto do elevador. Valores em `data/work/`.
- **Como se usa:** chegar perto acende o objeto e mostra o botão. A pessoa aperta **uma vez** e fica por perto; uma régua de cinco luzes, no objeto, enche até o fim. Quem se afasta vê a régua voltar aos poucos.
- **Quem faz:** a placa em cima do objeto tem o número de quem sabe. O aliado desse número vai sozinho quando uma pessoa chega a 8 m. Com ele no chão, qualquer um faz, em 30% da velocidade. Trabalho sem número (gerador e registro) espera a mão de uma pessoa.
- **Painel da senha:** cada toque gira um número. **Rádio dos heróis:** uma mesa com um lugar por herói. **Guincho do andar 2:** com manivela.
- No fim do andar, o balcão do barman e o botão de descer são do dono da partida.
- Fora o ferido, os objetos são sólidos. Nunca fecham passagem, nem para o corpo largo do Brutamontes: um teste põe cada um em todas as salas, giradas e espelhadas, e ao lado de toda porta.
- Saíram os últimos blocos lisos: baú que abre, cartão, maço de dinheiro no lugar da moeda e rádio de campanha na pista, com luz na antena e uma onda a cada apito.
- **Couraça do vilão:** era uma bola azul. Agora quase não se vê parada, acende em hexágonos onde o tiro bate, mostra todos quando nada mais passa e quebra quando o herói chega. Referência: [escudos do Halo](https://www.halopedia.org/Energy_shielding).

**Erros achados no caminho**

- A mancha do vazamento de gás tem 4,6 m e fechava o corredor de 5 m da sala em cruz. A equipe ficava indo e vindo sem passar, e a partida não acabava. Já era assim antes. Agora a mancha procura o lugar mais perto em que sobra passagem: em 209 manchas de 25 sementes, 57 mudaram, no máximo 2 m, e nenhuma sumiu.
- Um dos objetos do módulo de veneno podia fechar a volta por fora da nuvem (1 sala em 48). Agora, 0 em 56.
- Um aliado que parasse numa quina ao lado da nuvem de gás ficava preso ali para sempre: a saída em linha reta dava na parede. Em 90 quinas de 6 andares, pelo menos 34 prendiam. Agora ele procura o caminho livre mais curto para fora, e as 90 soltam.

## 25/12/2026: efeitos sem figura pronta

Pedido do dono: o fogo do Meteoro era um PNG, e nenhum efeito deve ser. A referência é o **RiME**, da Tequila Works: o artista [Simon Trümpler explica o fogo e a fumaça do jogo](https://simonschreibt.de/gat/stylized-vfx-in-rime/), e [Sam Hedges refez a chama passo a passo](https://sam-hedges.github.io/1-stylized-fire). Para a leitura na luta, o [guia de efeitos do League of Legends](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/): primeiro o que importa para jogar, com forma clara e pouco tempo de tela.

**A regra:** a forma sai de uma conta no shader, um ruído em movimento entorta e rasga a borda, a cor vem em três degraus, e o efeito some se desfazendo, sem ficar transparente. Um teste recusa figura pronta nas pastas de efeito.

- **Fogo** (`systems/fx/flame.gdshader`): dois ruídos sobem em ritmos diferentes e entortam uma gota. A base fica presa no chão, e a ponta solta línguas. Cada fogueira tem três labaredas, brasas, a luz tremendo no chão e, se for alta, uma coluna fina de fumaça.
- **Fumaça e poeira** (`puff.gdshaderinc`): sete bolas com volume, um lado claro e um escuro. O fogo pinta a de baixo de vermelho.
- **Chão queimado:** mancha raiada e brasa nas rachas, feitas do ruído do jogo.
- **Cometa do Meteoro:** riscos compridos nas mesmas cores, com ele visível lá dentro.
- **Combate** (`systems/combat/fx/`): corte, impacto, fagulhas, clarão do cano, rastro e onda no chão. O aro da onda marca o alcance certo.
- **Mortes e órbita:** fumaça, brilho, raio e clarão de lente.
- O sangue já era líquido com relevo e brilho, e ficou. Só a forma dele vem de arquivo.
- Saíram do jogo 17 desenhos de tinta, a chama e 9 figuras do Kenney. Os originais continuam em `art_source/`.
- **Peso, a 1920x1080:** o estrago do Meteoro custa 0,2 a 0,7 ms de placa por quadro e 18 ms uma vez só, no impacto.

## 25/12/2026: finalização à venda

- O barman vende a **Coronhada** por $ 180, valor provisório. É só aparência, então custa mais que qualquer equipamento.
- Comprada, é da equipe, e cada número usa a sua. O **Tiro** aparece ao lado para quem quiser voltar, sem pagar.
- Vai no arquivo da run e no online. Finalização nova: um arquivo em `data/finishers/`, o caminho dele em `FinisherData.ALL` e a peça do balcão.

**Conferido, com efeitos e venda já no jogo**

- 20 partidas do robô, nos três andares do bunker, no laboratório e no metrô: todas chegam ao fim. Uma prendia o robô, e o erro era dele: insistia num baú dentro do gás em vez de fechar o registro.
- Online com dois jogos nesta máquina e botões sorteados, graus F, D e B, três das quatro provas com briga: 28 amostras de 28 iguais.
- Falta gente: ouvir os sons, jogar online por duas redes e dizer se os efeitos deixam ler a luta.

## 25/12/2026: a folga na base tem vida

Pedido do dono: acontecimentos ao acaso com os agentes de folga. Desenho, referências e a tabela medida: [rotina da base](superpowers/specs/2026-12-25-rotina-base-design.md).

- **Pedidos pelo dono:** um bebe demais e vomita, outro levanta e vai embora, dois discutem e saem na porrada.
- **Propostas:** faxina, cochilo, brinde de dois, dança e lavar as mãos.
- **Para mudar chance e intervalo:** `data/base_events/`, um arquivo por acontecimento. Limites gerais em `data/base_routine.tres`.
- Quem vai embora sai pelo elevador. Pouco depois chega outro, com outro número.
- Só enfeite: não muda colisão, dinheiro nem run. No online as duas máquinas veem a mesma cena.
- **Acontecimento novo:** um script em `levels/base/routine/events/`, a linha dele em `BaseRoutine.SCRIPTS` e o arquivo em `data/base_events/`.
- **Clipes:** `art_source/clube/anim_rotina.py`, chamado por `anim_clube.py`. Depois de gerar, vista o corpo com `art_source/corpos/vestir.py`.

**Erros achados no caminho**

- Dois que iam embora no mesmo elevador seguravam a porta um do outro, e a cena não acabava nunca. Só a simulação de horas mostrou.
- Um agente podia ser escolhido para dois papéis na mesma briga.
- Na briga, os dois capacetes viravam uma bola só, de costas para a câmera. Agora há espaço entre eles, e os dois abrem o corpo para quem olha. Um teste mede.

## 25/12/2026: ameaças, movimento, laser, avisos e comportamento

Pedido do dono: os monstros andavam de braços abertos, o tiro à distância era uma listra que ninguém entendia, e as marcas de aviso precisavam ser refeitas. O desenho completo, com todas as referências, está em `docs/superpowers/specs/2026-12-25-ameacas-design.md`. As principais: [a palestra da Valve sobre Left 4 Dead](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf), [os Voláteis de Dying Light: The Beast](https://gamingbolt.com/dying-light-the-beast-develops-outlines-improvements-to-volatiles-for-more-terrifying-nights), [a Fatshark sobre os inimigos de Darktide](https://forums.fatsharkgames.com/t/darktide-101-enemy-design-and-prototyping-dev-blog/98452), [mira a laser antes do tiro](https://critpoints.net/2016/08/08/hitscan-solutions-and-drawbacks/), [um feixe de energia feito em camadas](https://realtimevfx.com/t/breakdown-stylized-energy-beam/21866) e [a clareza de League of Legends](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/).

- **Movimento.** A causa dos braços abertos era um número no gerador (`estilos.py`): a mão ficava num ponto fixo a 54° do corpo. Cada corpo ganhou andares próprios, feitos para a velocidade em que o jogo o move. Em média, o braço do Brutamontes foi de 51° para 16°, e o do Perseguidor, de 29° para 7°. O pé de apoio desliza de 0 a 3% da velocidade.
- **Bando.** Dois iguais nunca pisam juntos, e cada um é até 6% mais lento ou mais rápido.
- **Velocidades, valor antigo entre parênteses (proposta):** Perseguidor 5,6 (5,2), Investida 4,2 (4,6), Brutamontes 2,6 (3,0), Controlador 2,8 (3,4), Suporte 2,8 (3,0), Devorador 3,6 (4,4) e Capanga grande 3,5 (4,0). Ficam em `data/enemy_*_stats.tres`.
- **Laser do Atirador.** Sai dos olhos: a carga junta riscos, o fio de mira segue o alvo, trava e pisca com duas linhas fechando, o feixe sai grosso com miolo branco, estoura onde bate e se rasga em um quarto de segundo. Os tempos e o dano são os mesmos.
- **Avisos.** A borda clara é o limite exato do dano, com uma sombra fina por fora para aparecer em qualquer piso. O vermelho cresce até ela, e o golpe cai quando encosta. A faixa ganhou setas. O golpe de alvo único virou quatro cantos que fecham.
- **Antes de ver a equipe (proposta).** Mutantes e capangas vagam em volta do lugar, e um em cada três dorme. Ao notar, cada um leva de 6 a 24 quadros para reagir. Antes, a sala inteira saía no mesmo quadro.
- **Esperando a vez.** Antes, todos giravam em volta. Agora o Perseguidor vai para o lado vazio do cerco e ameaça entrar, a Investida toma distância, o Brutamontes e o Capanga grande ficam na frente dos frágeis, o Capanga pequeno procura as costas, e o Espreitador foge depois do bote. O limite de golpes ao mesmo tempo não mudou.
- Os números do comportamento ficam em `data/tactics.tres`.

**Erros achados no caminho**

- O jogo desliga os inimigos das salas longe de quem joga. Um golpe parado no meio continuava "perigoso" para sempre, e o aliado que tinha ficado lá fugia e voltava sem nunca sair. Agora inimigo desligado não ameaça ninguém.
- A perna de trás esquerda do Devorador não tinha ossos: arrastava. Ganhou os da direita, espelhados.

**Medido e aprovado**

- As mesmas 70 partidas do robô, antes e agora: 57 e 55 passaram ou venceram, 11 e 14 perderam, 2 e 1 ficaram presas, 162 e 158 quedas. A diferença cabe na sorte, então nenhum número de dano mudou.
- O dono aprovou em 25/12/2026 e mandou parar os testes. A suíte completa não chegou ao fim com esta versão.

**Para refazer um corpo:** `converter.py` no Blender, com os andares em `andar.py` e `estilos.py`; depois `python art_source/corpos/vestir.py <nome>` e importar. As velocidades que o script imprime vão para `gaits`, em `data/enemy_*_stats.tres`.

## 25/12/2026: três correções no bunker

O dono aprovou o bunker e pediu para corrigir só os três pontos fracos apontados nas fotos.

- **Andar 2 parece alagado.** A água antiga só escurecia o piso. A nova cobre a sala toda, com linha clara em tudo que encosta nela, anéis de goteira e as lâmpadas da parede refletidas. Referências: [Stylized Water Shader, de Alexander Ameye](https://ameye.dev/notes/stylized-water-shader/) para a linha de contato e a cor pela profundidade, e [Water drop 2b, de Sébastien Lagarde](https://seblagarde.wordpress.com/2013/01/03/water-drop-2b-dynamic-rain-and-its-effects/) para os anéis. O contratempo do alagamento usa a mesma água no bunker. Shader em `levels/bunker/surface/agua.gdshader`.
- **Objeto sem contorno na água (o dono viu no mesmo dia).** Na primeira versão a linha vinha do mapa de quadrados da sala: baú, posto de trabalho, poste de laser e quem anda ficavam de fora, e ela sumia nas partes "só molhadas". Agora a água compara a profundidade da cena com a dela e contorna qualquer coisa, na forma real e em movimento. Medido em 189 objetos dos três andares: os que tinham menos de um quarto da beirada com linha caíram de 52 para 3.
- **Água sem movimento e sem reação (o dono viu no mesmo dia).** A ondulação parada andava 9 cm por segundo, lenta demais para notar; agora anda três vezes mais rápido. E a água passou a ser uma simulação de onda na placa de vídeo, como na [demonstração oficial da Godot](https://github.com/godotengine/godot-demo-projects/tree/master/compute/texture): cada passo, corrida, golpe, explosão e queda empurra a água, e a onda bate em parede e caixa e volta. Monstro mexe pouco mais da metade do que o agente, para não esconder o aviso do golpe dele. Quem empurra está em `levels/bunker/surface/water_ripples.gd`; a conta, em `water_grid.gd` e `ondas.glsl`. Custa cerca de 0,02 ms por passo da simulação neste PC. Em aparelho sem essa conta na placa, a água só fica sem as ondas. Laboratório e metrô não mudaram.
- **Manchas claras soltas na água.** Era o brilho do motor, que cai no lugar errado com câmera sem perspectiva. Ficou só o reflexo calculado (`SPECULAR = 0`).
- **Cada sala tem a sua cor de luz.** Antes, 15 tipos de sala dividiam 6 cores quase brancas, e a luz só chegava à beira da parede. Agora são 15 cores, e uma parte dela cobre o chão inteiro (`FILL`, em `room_look.gd`). É a regra que já vinha do Ruiner, uma cor de luz por lugar. Celas e dutos ficam longe do violeta, que é do gás. Valores em `tone`, em `data/rooms/`.
- **Nome e número se leem inteiros.** A conta supunha móvel de 1,1 m, e há peça de 1,5 m. Agora o nome procura um lugar sem nada na frente e, se precisar, diminui até 70%. Antes, 38 linhas da conferência de 16 plantas em 4 giros acusavam nome ou número coberto; agora, nenhuma.
- **Peso a 1920x1080, no andar 2:** 0,45 ms de placa por quadro; a água antiga, na mesma sala, 0,38 ms. No celular não foi medido.
- **O que não mudou:** plantas, colisão, caminhos e luta.

## 25/12/2026: decisões entre as lutas, seleção de personagem e inventário

O dono aprovou os desenhos das duas telas e as quatro mudanças do levantamento ("Pode. Gostei das mudanças do que está
simples. Pode fazer também."). Regras e valores: `docs/superpowers/specs/2026-12-25-decisoes-e-telas-design.md`.

- **Fichas de escolha.** Toda escolha nova são 2 ou 3 fichas; a escolhida leva um carimbo e o jogo segue. A primeira versão era papel
  com ícone; o dono viu e disse "Essas fichas ficaram ruins. Use o imagegen do Codex." Agora cada ficha tem uma ilustração do Codex no
  traço da capa. Código: `ui/paper/`. Figuras: `ui/paper/cards/`, originais e pedidos em `art_source/telas/fichas/`.
- **Seleção "QUEM VAI?"** (referência: Castle Crashers). Depois de "Jogar" e no armário, aba AGENTES. Cinco vagas com o modelo de verdade,
  número disputado vai para o lugar menor. Quem aperta START com o jogo andando escolhe numa vaga de canto, sem pausar ninguém. `ui/select/`.
- **Inventário.** Tecla I, Back do controle ou toque no próprio cartão: agente, arma, equipamento, treino, gás, reações e habilidades. No online o jogo não
  para. A ficha do menu de pausa virou esta tela. `ui/inventory/`.
- **Gás: reações do corpo.** Caiu o capanga dos andares 1 e 2, cada pessoa escolhe 1 de 3 mudanças para o poder que tem; ficam até o agente morrer. São 19, 2
  por poder e 3 gerais. `data/reactions/`.
- **Gás: ordem de inalar.** Tecla G, ou Marcar segurado + Gás no controle. O 1 manda, o aliado inala e paga a vida.
- **Névoa consertada.** A equipe reescrevia a atenção do agente em todo quadro e apagava o poder. Agora a névoa tem número próprio (`Damageable.veil`).
- **Cubo roxo trocado.** Quem inalava ficava dentro de uma caixa transparente, que tapava os efeitos. Agora o gás brilha na borda do corpo.
- **Mortes.** Cada morto gera um formulário na base: recruta com 1 nível, pensão ($30 + $15 por missão, até $120) ou Memorial (o primeiro que cair na próxima missão
  levanta sozinho). Equipe toda morta: um papel só, pensão pela metade. O quadro do Memorial mostra as últimas fichas.
- **Missão: três serviços no elevador.** Caçada, Testemunha e Tonel, cada um com um risco que paga mais. O vilão continua no fim de todos.
- **Missão: placa na porta.** Mostra dinheiro, cura ou gás antes de entrar; limpar a sala entrega.
- **Herói.** Se o último golpe foi da equipe: assinar que foi ele (bônus de $50 a $90) ou contar a verdade (multa de $40, 1 ponto para cada vivo, e ele não atende na próxima).
- **Online.** Versão `gas-10`: não conecta com jogo de versão antiga.
- **Água.** Dava erro quando um corpo sumia em andar alagado; corrigido.

## 25/12/2026: chamar o herói pelo rádio e heróis refeitos

O dono pediu que chamar o herói fosse escolha do jogador, com espera, hordas, minigames e a chance de errar, e aprovou o desenho
("Pode construir o rádio com os minigames e os heróis"). Regras: `docs/superpowers/specs/2026-12-25-chamar-o-heroi-design.md`. Números: `data/radio.tres`.

- **Rádio do 3.** Segurar E abre a escolha do herói, em qualquer andar, uma vez por missão. Quickstep 45 s, Shark 70 s, Meteoro 110 s. A mesa da sala do vilão saiu. `heroes/radio/`.
- **Seis minigames na espera:** Sintonia, Código, Fios, No pulso, Telefonista e Antena. Acerto tira 3 s, erro soma 1 s, golpe perde a rodada. O 3 da IA acerta um a cada 10 s.
- **Hordas:** a cada 8 s, cada uma maior, até 10 mutantes vivos. Não pagam moeda.
- **À toa:** sem o vilão nem um capanga acordado, ele reclama, vai embora e não atende na próxima missão.
- **Sem herói:** a couraça do vilão saiu. O robô venceu o vilão sozinho em 6 de 6 lutas (graus F, D, C e A), em 2 a 3 minutos, com 0 a 2 quedas. Com herói, 1 a 2 minutos.
- **Quickstep:** a sala fica lenta por 2,5 s e ele some e reaparece batendo em até 5, com cópias do corpo e raios no rastro. Quem fica lento são os corpos, nunca o relógio (`heroes/slow_time.gd`).
- **Shark:** mergulha, só a barbatana aparece, salta em arco por cima do alvo e fere quem está no caminho. Em andar seco, arrebenta um cano e alaga. Salto conferido quadro a
  quadro em "Salto-Delfin 1" (Wikimedia Commons).
- **Texturas dos heróis.** O dono pediu o mesmo cuidado dos outros corpos. Estavam quase lisas; agora cada peça tem material: escama, malha, gomos, trama, couro, borracha, dourado e cabelo.
- **Tecla na tela.** Em cima do cartão: "E FORMAÇÃO" para o 1 e "E segure RÁDIO" para o 3. Os outros números ficam para depois ("aos poucos").
- **Online.** Versão `gas-11`. Duas cópias iguais do começo ao fim, com cada um dos três heróis.

## 25/12/2026: heróis sem pose dura

O dono disse: "os herois ainda estão com poses e animações duras." Refiz os movimentos dos três e as trocas entre eles dentro do jogo.

- **O que estava duro, medido.** Em um terço de segundo, a parte que mais mexia andava 0,5% da altura do corpo na espera, 2,3% a 2,6% na comemoração e nada na saída. Agora são
  1,4% a 2,5%, 3,1% a 5,6% e 9,9% ou mais. Antes, na espera, o corpo contava como parado em todos os quadros; agora, em 7% a 14% deles.
- **Como o corpo se mexe.** O quadril puxa, e tronco, cabeça, braços e dedos chegam depois, passam do ponto e assentam. Peso numa perna só, ombro contra quadril, preparo antes
  do golpe. O corpo está em `art_source/monstros/heroi.py`; as poses de cada um, em `herois.py`.
- **Shark.** Cai de quatro, com as duas mãos no chão. A mordida fica presa na nuca (a boca estava a 1,6 m dela; agora, 0,16 m), puxa o corpo do vilão e solta passando por cima.
- **Quickstep.** Freia deslizando, com uma perna esticada e a mão no chão. Não para quieto na espera e reveza quatro golpes: direto, gancho, chute e de baixo para cima.
- **Meteoro.** Na órbita, braços cruzados de verdade e olhos fechados; o chamado apita, ele acorda, vira de cabeça e cai. Depois do impacto, a fumaça abre com ele de joelho e
  punho no chão, e só então ele se levanta (antes já aparecia no meio da comemoração).
- **Chamado à toa.** Os três ficam de mal com o corpo inteiro: ombro caído, pé batendo, olhada de lado para a equipe.
- **Trocas no jogo.** Um movimento vira o outro em até 0,2 s, o corpo deita na curva e na arrancada, e o herói se apresenta de frente para a tela. `heroes/hero.gd`.
- **Pouso à vista.** Com o vilão colado na equipe, o herói caía dentro dele e sumia. Agora cai à frente dele na tela, com folga (`landing_room`, em `heroes/radio/radio_data.gd`).
- **Espuma do mergulho.** Passava por baixo da parede e aparecia no vazio. Agora só existe onde há piso.
- **Testes novos.** Nenhum clipe de herói congela; a mão de apoio encosta no chão no pouso; o Meteoro se levanta depois da fumaça; a mordida não larga a nuca; o pouso fica à vista.
- **Online.** Versão `gas-12`. Duas cópias iguais por 2.500 quadros, com cada um dos três heróis.
- **Para refazer um herói:** `converter.py` no Blender, `art_source/corpos/vestir.py` para a textura e depois a importação do Godot.
- **Referências.** [12 princípios em jogos](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games),
  [a Mei de Overwatch, por David Gibson](https://80.lv/articles/david-gibson-animating-mei-in-overwatch),
  [partes que chegam depois](https://en.wikipedia.org/wiki/Follow_through_and_overlapping_action),
  [Superman em órbita](https://fandomwire.com/10-best-live-action-superman-moments/),
  [braços cruzados](https://medibangpaint.com/en/use/2021/05/how-to-draw-crossed-arms),
  [pouso de três pontos](https://nerdist.com/article/mcu-superhero-landing-supercut-video-black-panther-iron-man) e
  [mordida do tubarão-branco](https://en.wikipedia.org/wiki/Great_white_shark).

## 25/12/2026: o Meteoro mata os jogadores também

O dono disse: "só uma coisa, o meteoro mata os jogadores também." A regra já existia, mas tinha furos, e quem jogava não via a equipe morta.

- **Ninguém escapa.** Quem estava finalizando um mutante ficava protegido e saía vivo, e o Memorial levantava o primeiro caído 1,4 s depois. Agora o impacto é morte certa
  (`crush()`, em `systems/combat/damageable.gd`), e o Memorial larga quem segurava (`let_go()`, em `agents/undertaker.gd`).
- **A equipe primeiro.** Ela morre antes do vilão, então a morte dele não vale vitória. O vilão e os mutantes também acabam de vez; antes caíam com a contagem de levantar.
- **Reféns.** Quem ainda não tinha saído morre junto. Os que saíram continuam salvos.
- **Corpos no chão.** A equipe morta ficava de joelhos, na pose de quem espera o médico. Agora a fumaça abre com todos deitados, e nem pedra nem fogo nascem em cima deles.
  Vale para o jogo todo: o ferido que ninguém mais pode levantar tomba no chão.
- **Câmera.** Depois do impacto ela ficava tão longe que os corpos viravam pontos. Agora a fumaça abre perto dele e da equipe; quando ele fica de pé, ela se afasta e mostra o
  mapa queimado (`ruin_view` e `ruin_hold`, em `heroes/hero_data.gd`).
- **Mapa aceso.** Correr para outra sala durante a queda apagava as salas longe. Agora elas ficam à mostra até o fim.
- **Testes novos.** O impacto mata todo mundo e acaba com a missão, com esquiva, finalização, couraça e Memorial ligados; todos no chão quando a fumaça abre; a câmera perto e
  depois longe; nada por cima dos corpos; o mapa inteiro aceso; o ferido sem socorro deita.
- **Online.** Duas cópias iguais por 2.500 quadros, com o impacto no meio.

## 25/12/2026: a queda do Meteoro não se repete

O dono disse: "eu não quero que repita a animação", e que dali o jogo vá para "a tela de escolher o que fazer", a das três opções do próximo recruta. O dono viu o vídeo e aprovou ("Aprovada", 25/12/2026).

- **Sem cena repetida.** O Meteoro não tem mais cena de morte: a queda no mapa já é a cena. As outras mortes continuam com a delas. A cena antiga e o laudo "RECEBEU REFORÇO"
  saíram de `ui/kill_cam/kill_cam.gd`.
- **Direto para a escolha.** Cinco segundos depois do impacto a tela escurece e já acende na BAIXA DA EQUIPE (recruta, pensão ou memorial), sem mostrar o clube antes. Vale
  sempre que a equipe inteira morre (`levels/base/casualty_desk.gd`). Ao reabrir o jogo com essa escolha pendente, ela espera a capa sair da tela.
- **Defeito achado no online.** A espera da cena de morte contava duas vezes: o jogo ficava 4 s parado depois dela. E se um dos jogadores tinha desligado as cenas de morte nas
  opções, a máquina dele saía antes, as duas se separavam e a missão recomeçava. Agora todos esperam igual (`_show_death()`, em `levels/bunker/bunker_director.gd`).
- **Testes novos.** `tests/unit/test_defeat.gd` (a cena aparece, dá para pular sozinho, a mesma espera para todos no online), mais um no Meteoro e um no formulário de baixa.
- **Prova do online.** Duas cópias, uma com as cenas ligadas e a outra sem, chegam à escolha no mesmo quadro, na morte comum e na do Meteoro.
