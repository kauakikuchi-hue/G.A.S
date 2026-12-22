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
