# Levantamento: o que está simples demais no GAS

Feito em 25/12/2026, só lendo o código e os dados do projeto. Nada foi rodado: nem o jogo, nem testes. Os números saíram
dos arquivos. O que depende de sentir o jogo na mão está marcado como **a conferir jogando**. Os jogos citados como
referência são de memória; conferir a fonte antes de construir.

**Como ler a nota**

- **SIMPLES DEMAIS**: uma decisão só (ou nenhuma), sempre igual, e não mexe com outro sistema.
- **OK**: tem uma decisão de verdade, mas para nela.
- **JÁ É BOA**: várias decisões que se misturam com o resto do jogo.
- **Custo**: P = poucas horas de trabalho em um ou dois arquivos; M = vários arquivos, com teste e efeito; G = sistema novo.

60 quadros = 1 segundo.

## O padrão que se repete

1. **Quase toda recompensa é um número maior.** Caminhos, atributos, loja, formações e doenças mexem em um multiplicador.
   O jogador não aprende nada novo ao longo da run: faz as mesmas coisas com valores melhores.
2. **Quase todo serviço da equipe é "aperte uma vez e fique perto".** Módulos, contratempos, chamada do herói e porta usam
   a mesma peça (`levels/bunker/station.gd:150-158`), e a IA do número certo vai sozinha.
3. **Os sistemas não se tocam.** Gás não reage a água, vazamento ou granada; contratempos não se somam; o apagão não apaga
   os lasers. Cada peça funciona, mas sozinha.
4. **A identidade do jogo está no texto e na câmera, não na regra.** "O herói rouba a glória" é uma frase na tela. "O agente
   é um número descartável" é um contador na parede. Nenhum dos dois muda uma decisão do jogador.

O combate contra os mutantes é o oposto disso: é a parte mais funda do jogo e serve de régua para o resto.

---

## 1. Combate do agente

### Golpe corpo a corpo: OK
- **Hoje:** um botão, três golpes em sequência automática (10, 10 e 25 de dano), com 16 quadros para emendar
  (`agents/agent_attack.gd:9` e `:106`; `data/attack_light.tres`, `data/attack_heavy.tres`).
- **Por quê:** o terceiro golpe já vale a pena esperar: derruba a guarda, corta mutação, ritual e refeição, enche a postura
  do chefe em 20. Falta só diferença entre os números: os cinco batem igual.

### Tiro e armas: OK
- **Hoje:** segura para mirar com laser e solta para atirar; acerta o primeiro corpo, aliado ou não. Pistola 12 de dano com
  bala infinita (1, 3 e 5), fuzil 6 automático com 30+90 (4), rifle 60 com 5+15 (2) (`agents/agent_shot.gd`,
  `data/weapon_*.tres`).
- **Por quê:** fogo amigo e linha de tiro dão decisão. Mas a arma nunca muda, e três dos cinco números têm a mesma pistola.

### Recarga: SIMPLES DEMAIS
- **Hoje:** recarrega sozinha quando o pente zera (`agents/agent_shot.gd:186`), com o passo mais lento; levar golpe faz
  perder o pente inteiro (`systems/weapons/weapon_magazine.gd`).
- **Por quê:** a única decisão é a hora. O risco já existe (o chefe pula em quem recarrega na frente dele,
  `enemies/enemy_boss.gd:152-175`), mas não há ganho em arriscar.
- **Melhoria 1, "Herança" (P/M):** perto de um colega caído ou morto, recarregar pega o pente **dele**: na hora, sem
  esperar, e o corpo fica sem munição quando levantar. O agente vira estoque. Onde: `agents/agent_shot.gd` e
  `systems/squad/down_clock.gd`.
- **Melhoria 2, pente jogado (P):** recarregar com balas sobrando arremessa o pente velho; o barulho acorda ou desvia um
  mutante naquele ponto. Troca bala por distração. Onde: `agent_shot.gd` com `Damageable.notice` e
  `enemies/enemy_cube.gd:374`.

### Esquiva: SIMPLES DEMAIS
- **Hoje:** 13 quadros, 12 deles sem levar dano, 22 de espera; atravessa inimigos e cancela o golpe
  (`agents/agent_dodge.gd:40-83`, `data/dodge.tres`).
- **Por quê:** é boa de usar, mas esquivar cedo ou no último instante dá no mesmo. Não existe prêmio por acertar o tempo
  (busca por "perfeita" e "último instante" no código: nada).
- **Melhoria, "Sai da frente" (P/M):** se a esquiva começa nos últimos quadros do aviso de um mutante, o golpe dele continua
  e pega **quem estiver atrás**: outro mutante ou, pelo fogo amigo, o seu colega. Reaproveita o dano entre mutantes que a
  Investida já usa. Referência: Into the Breach, em que mover o alvo faz o inimigo acertar o inimigo. Onde:
  `agents/agent_dodge.gd` e o golpe do mutante em `enemies/`.

### Finalizações: SIMPLES DEMAIS
- **Hoje:** o mesmo botão de golpe perto de um caído, 42 quadros protegido, empurra os outros a 2,5 m
  (`agents/agent_finish.gd:91`, `data/finish.tres`). A segunda, a coronhada de $180, só muda o visual
  (`systems/progress/finisher_shelf.gd:1-6`).
- **Por quê:** o ciclo é bom (quem não é finalizado levanta em cerca de 7 segundos). A finalização em si dá sempre o mesmo:
  morte e dinheiro.
- **Melhoria 1, "Depoimento" (M):** segurar o botão em vez de tocar interroga o caído. Demora mais e deixa exposto, mas ele
  entrega uma coisa: uma sala do mapa, um dígito da senha ou onde está o cartão. Depois morre igual. Reaproveita o
  minimapa (`ui/minimap.gd:58`), as pistas (`levels/bunker/clue.gd`) e o cartão. Onde: `agents/agent_finish.gd`.
- **Melhoria 2, "Isca" (P/M):** deixar o corpo inteiro para o Devorador comer, com uma granada dentro. Ele já procura corpo
  para comer (`enemies/enemy_devourer.gd`).

---

## 2. Gás

### Gás e poderes: SIMPLES DEMAIS (é o nome do jogo)
- **Hoje:** 3 usos por missão, cada um tira 15% da vida máxima e tem 35% de chance de doença; o poder dura de 5 a 7
  segundos e **age sozinho** (`agents/agent_gas.gd:74-80`, `systems/gas/gas_state.gd`, `data/gas.tres`).
- **Por quê:** a decisão é uma só, "uso agora ou não". Depois de apertar, o jogador não controla nada: os poderes dão dano
  em volta de tempos em tempos. O poder é sorteado uma vez por recruta e é o mesmo a run toda. Nenhum reage ao cenário.
- **Defeito: a Névoa não funciona no jogo de verdade.** Ela baixa a atenção dos inimigos para 0,05 uma vez, no começo
  (`systems/gas/power_mist.gd:11-13`), mas a equipe reescreve esse valor em todo quadro (`agents/squad.gd:241` e
  `:308-316`). O jogador paga 15% da vida máxima por nada. O teste passa porque roda sem a equipe
  (`tests/unit/test_gas.gd`). Confirmado rodando a missão: com o poder ativo, a atenção fica em 1,0 o tempo todo. Conserto: P.
- **Os aliados nunca usam gás:** só quem é controlado por pessoa (`agents/agent_gas.gd:79`). Quatro dos cinco poderes da
  equipe só aparecem se o jogador trocar de agente.
- **Melhoria 1, "É uma ordem" (M):** quinta ordem do 1: mandar um número inalar. O poder sai na hora e **a vida máxima é
  dele**, não sua. É o tema do jogo em um botão: gastar gente. Reaproveita `agents/squad_orders.gd:61` e
  `AgentGas.request()`.
- **Melhoria 2, "Segunda tragada" (M):** apertar de novo com o poder ativo dobra o efeito e a duração, com doença certa e uma
  nuvem no fim que transforma os mutantes por perto. A nuvem já existe (`MutantCloud`, usada ao levantar um caído,
  `agents/squad.gd:250-251`). Onde: `agents/agent_gas.gd`.
- **Melhoria 3, gás e cenário (M):** Descarga eletrifica a sala alagada, equipe junto; Pulso empurra o gás tóxico para fora;
  a granada acende o Rastro. Referência: Divinity: Original Sin 2. Onde: `systems/gas/power_*.gd` com
  `levels/bunker/mishaps/mishap_flood.gd` e `mishap_gas_leak.gd`.

### Doenças: SIMPLES DEMAIS
- **Hoje:** três, cada uma com um multiplicador só: Rigidez (passo 0,85), Pele fina (dano 1,2), Tremor (tiro desvia 7
  graus) (`systems/gas/disease.gd`, `systems/gas/gas_state.gd:70-90`). Nunca duas ao mesmo tempo.
- **Por quê:** é castigo puro. A resposta é sempre igual: antídoto de $100 ou aguentar.
- **Melhoria, "Apto para o serviço" (M):** cada doença ganha um lado útil, e curar passa a ser escolha. Rigidez: ninguém
  consegue agarrar nem empurrar. Pele fina: sente mutante atrás da parede. Tremor: golpe e recarga mais rápidos. O laudo do
  5 carimba "APTO" em todos os casos. Referência: Darkest Dungeon. Onde: `systems/gas/disease.gd`, `data/disease_*.tres`.

---

## 3. Os cinco números

### Habilidade de cada número (tecla E): SIMPLES DEMAIS
- **Hoje** (`agents/agent_ability.gd:44-48` e `:67-78`):

| Número | O que a tecla E faz |
| --- | --- |
| 1 | passa para a próxima formação |
| 2 | **nada, nunca** |
| 3 | **nada** até aprender Base ou Interferência |
| 4 | **nada** até aprender Dano |
| 5 | cura 30 em quem está pior a até 6 m, espera de 10 segundos |

- **Por quê:** quem começa com o 2, o 3 ou o 4 tem um botão morto. Como a escolha do número é livre desde o começo, esse
  pode ser o primeiro contato com o jogo.
- **Melhoria, um E de fábrica para o 2, o 3 e o 4 (M):**
  - 2, **Laudo**: marca um alvo; o próximo tiro ou golpe **de outro número** nele derruba. O atirador trabalha para o crédito
    de outro. Reaproveita o marcador rápido, que hoje "não muda nenhuma regra" (`agents/quick_marks.gd:3-4`).
  - 3, **Trote**: o rádio toca num ponto e atrai os mutantes que ouvirem. Reaproveita a ideia do rádio que já chama 3
    mutantes no módulo do ferido.
  - 4, **Pé na porta**: arromba uma porta ou caixa e derruba quem está atrás. Barulho garantido.

### Caminhos de habilidade: SIMPLES DEMAIS
- **Hoje:** 15 caminhos com 3 níveis, 1 ponto por missão ganha (`systems/session.gd:255-259`). Os níveis sobem o mesmo
  número; a exceção clara é a Cura 3, que tira a doença, e a Base, que traz mais recrutas.
- **Por quê:** a escolha é entre três números. Só três caminhos usam a tecla E junto com outro. Não há conversa entre
  caminhos de agentes diferentes.
- **Melhoria, nível 3 com regra nova (M):** o terceiro nível deixa de ser "mais" e muda como se joga. Exemplos: Dano 3 do 4,
  a granada pode ser **presa num aliado** que corre até o inimigo; Revive 3 do 5, quem levanta volta com o poder ativo por 5
  segundos; Moral 3 do 1, a equipe bate mais forte **para cada colega no chão**. Onde: `data/paths/`,
  `agents/skill_actions.gd`.

### Atributos: SIMPLES DEMAIS (e pode continuar assim)
- **Hoje:** Força, Vida, Velocidade e Tolerância, 3 níveis (`data/skills.tres`).
- **Por quê:** são números puros, mas isso é normal em um treino. Não gastaria trabalho aqui.

---

## 4. A equipe

### Formações: SIMPLES DEMAIS
- **Hoje:** seis, todas com um bônus passivo enquanto dois aliados estão a 2,2 m do lugar (`agents/squad.gd:363-389`,
  `data/formation_*.tres`). O nome promete mais do que faz:

| Formação | O nome promete | O que faz |
| --- | --- | --- |
| Retranca | defesa | só a cura do 5 volta mais rápido; dano igual |
| Contra-ataque | devolver o golpe | só recebe 0,82 do dano; nenhum contra-ataque |
| Emboscada | surpresa | inimigo nota a 55% da distância, dano 1,08; nenhum bônus no primeiro tiro |
| Ataque | força | dano 1,15 |
| Linha | rapidez | passo 1,15 |
| Leque | visão | câmera 1,2 |

- **O jogador não tem como saber disso:** o nome da formação existe (`systems/squad/formation_data.gd:5`) e nenhuma tela o
  usa; a tela de luta mostra só os pontinhos (`ui/hud/order_tag.gd:152-158`). E o líder da IA só usa Linha, Retranca e Leque
  (`agents/agent_brain.gd:232-235`).
- **Melhoria (M):** a formação faz o que o nome diz. Contra-ataque: quem bate em um agente na posição leva um tiro do
  vizinho. Emboscada: o primeiro tiro contra quem dorme sai de **todos juntos**. Retranca: o da frente segura o golpe pelos
  outros, e troca quando cansa. Onde: `systems/squad/formation_data.gd`, `agents/squad.gd:372`.
- **Junto disso (P):** escrever o nome da formação ao trocar.

### Ordens: OK
- **Hoje:** Focar, Avançar, Recuar e Defender, para todos, só com o 1 de pé (`agents/squad_orders.gd:61-80`).
- **Por quê:** claras e úteis; dependem do 1 vivo, o que é bom. Falta mandar em uma pessoa só. A ordem do gás (seção 2)
  resolve com a cara do jogo.

### IA dos aliados: JÁ É BOA
- **Hoje:** cada um segura um mutante, esquiva de 45% dos golpes, evita acertar colega, faz os serviços sozinha e causa 30%
  do dano (`agents/agent_brain.gd:158`, `data/brain.tres`, `data/fight.tres`).
- **Limites:** não usa gás, não finaliza (`agents/agent_finish.gd:94`), não dá ordem.

### Quedas e reviver: OK, com um buraco
- **Hoje:** 60 segundos para o 5 levantar, metade a cada nova queda, mínimo de 3; 2 segundos por perto; volta com 40% da
  vida. Se o 5 cai, todos no chão são perdidos na hora (`systems/squad/down_clock.gd`, `agents/squad.gd:285-292`).
- **Por quê:** a corrida contra os mutantes que executam o caído é ótima. O buraco é o caído: **não faz nada**
  (`agents/agent_cube.gd:113-115`). No co-op, quem é o 5º jogador e cai só assiste.
- **Melhoria, "Último serviço" (M):** o caído rasteja devagar e pode puxar o pino de uma granada. Mata quem veio executá-lo
  e **ele morre de vez**, contando como baixa. Conta feita pelo jogador: um número a menos ou a equipe toda. Referência: Gears
  of War. Onde: `agents/agent_cube.gd:113`, `DownClock.give_up()`, `agents/grenade.gd`.

### Perda de agente: SIMPLES DEMAIS
- **Hoje:** quem se perde é apagado e volta como recruta; o equipamento fica com o número e o Memorial soma um
  (`systems/session.gd:83-88` e `:238`).
- **Por quê:** é o coração do tema e o jogador não decide nada. Não há despedida nem herança.
- **Melhoria, "Formulário de baixa" (M):** na volta, um papel por morto, com três quadradinhos e **um só pode ser marcado**:
  passar 1 nível de caminho ao recruta; receber a pensão em dinheiro; ou pôr o nome no Memorial, que dá um bônus pequeno à
  equipe até a próxima baixa. A opção humana é a que menos rende. Referência: Papers, Please. Onde: `systems/session.gd:83`,
  `levels/base/memorial.gd`.

---

## 5. Inimigos, chefes e final

### Mutantes comuns: JÁ É BOA
- **Hoje:** oito tipos com papel próprio, cerco com vagas de ataque, mutações, Devorador que come e vira chefe, Suporte que
  liga colegas, Espreitador que caça quem está só (`data/enemy_*_stats.tres`).
- **Furo pequeno (P):** Suporte e Espreitador não têm mutação. A nuvem de gás não faz nada com eles, e o Devorador não ganha
  nada ao comê-los (`enemies/enemy_devourer.gd:132-144`). Ideia: comer o Suporte deixa o Devorador ligar os colegas a ele;
  comer o Espreitador o deixa sumir por alguns segundos.

### Mini-chefes: OK
- **Hoje:** dois capangas (595 e 910 de vida) com sequência de final variável, postura, joelho no chão e castigo para quem se
  descuida (`enemies/enemy_boss.gd`).
- **Por quê:** a luta é boa. Mas são os **mesmos dois nas três missões** (`data/floor_*.tres`): 6 lutas de capanga com 2
  capangas.

### Vilões: SIMPLES DEMAIS (perto do resto da luta)
- **Hoje:** três vilões, 2240, 2660 e 3080 de vida. Os três usam **os mesmos três golpes de sequência, o mesmo castigo e as
  mesmas cinco habilidades em outra ordem** (`data/boss_villain.tres`, `boss_villain_doctor.tres`,
  `boss_villain_matriarch.tres`).
- **Por quê:** o fim de cada missão é o ponto alto, e o terceiro vilão não ensina nada que o primeiro não ensinou.
- **Melhoria, uma regra por vilão (G; M para um só):**
  - Doutor: injeta gás **nos seus agentes**. O atingido ganha o próprio poder por 5 segundos e perde vida máxima.
  - Matriarca: não ataca quem está com o Suporte dela vivo; pare mutantes dos reféns que ninguém tirou.
  - Vilão do bunker: usa as formações do 1 com os capangas.
  - Onde: script próprio que estende `enemies/enemy_boss.gd`.

### Heróis e luta final: SIMPLES DEMAIS na escolha, OK na luta
- **Hoje:** o 3 trabalha 5 segundos no rádio e escolhe Shark, Quickstep ou Meteoro (grau C). A mesa **já vem apontando a
  resposta certa**: Shark se há água, senão Quickstep (`heroes/final_fight.gd:98-99`). Antes do herói, só 30% do dano
  passa e o vilão para em 45% da vida (`:9-10`).
- **Por quê:** chamar não custa nada e não há consequência. O herói "roubar a glória" é só a câmera e a frase "SALVOU O DIA"
  (`levels/bunker/bunker_director.gd:493-502`). O jogo não sabe quem bateu mais, e o pagamento é igual. Os reféns são a parte
  boa: tiram o jogador da luta.
- **Melhoria, "Contrato do herói" (M):** cada herói tem cachê e uma cláusula vaidosa, lida no rádio antes de chamar. Shark
  exige a sala alagada; Quickstep exige os três reféns salvos na foto; Meteoro não exige nada, porque não vai ler. E o jogo
  passa a contar o dano: **se a equipe derrubar o vilão, o herói se ofende**. Você escolhe entre assinar que foi ele (bônus)
  ou ficar com a verdade (multa, e um troféu). É a piada do jogo virando decisão. Onde: `heroes/hero_call.gd`,
  `heroes/hero_data.gd`, `heroes/final_fight.gd`.

---

## 6. Exploração

### Salas, caixas e segredos: SIMPLES DEMAIS
- **Hoje:** 11 salas por andar, até 2 atalhos. A caixa **abre sozinha a 1,25 m** e dá $14 a $26, mais 8 por andar, bala para
  o jogador e às vezes cura (`levels/bunker/loot_crate.gd:51-58`). Não há sala secreta (busca por "secret": nada).
- **Por quê:** o caminho certo é sempre abrir tudo. A caixa não pede decisão nem gesto.
- **Melhoria 1, "Prova lacrada" (M):** algumas caixas são prova do caso. Abrir dá o dinheiro agora; levar fechada ocupa as
  mãos (sem tiro) até o elevador e paga o triplo. Pode ser largada na luta. Onde: `loot_crate.gd` e o carregar do cofre
  (`module_vault.gd`), que já deixa o 1 lento.
- **Melhoria 2, parede oca (M):** uma sala fora do mapa por andar, marcada só por sinais no cenário e aberta com granada, com
  a Investida ou com o E do 4. Dentro, o armário de uma equipe anterior, com o número dela.

### Senha e pistas: SIMPLES DEMAIS
- **Hoje:** só no primeiro andar, sempre as mesmas três pistas (riscos, rádio e corpos), dígitos de 2 a 5
  (`levels/bunker/clue.gd:8`, `levels/bunker/bunker_director.gd:266`): 64 combinações. A mesa confere **a cada giro**
  (`levels/bunker/code_panel.gd:54-61`), e errar não custa nada.
- **Por quê:** na segunda run o jogador já conhece as três pistas. E dá para girar até abrir, sem procurar.
- **Melhoria, "Assine embaixo" (P):** uma alavanca confirma a senha. Errou, chegam reforços pela função que já existe
  (`bunker_director.gd:218`). Um dos três sinais pode ser falso, deixado pelo vilão, e o 3 percebe a diferença. Com o tempo,
  mais tipos de pista.

### Portões: OK
- **Hoje:** andar 1 senha, andar 2 sempre a manivela do 4 com 4 visitantes, andar 3 sempre o herói (`data/floor_*.tres`).
- **Por quê:** cada um funciona, mas a ordem é igual nas três missões. Sortear qual portão cai em qual andar é P.

### Módulos de equipe: SIMPLES DEMAIS na mão, OK na ideia
- **Hoje:** seis (escuro, lasers, câmera, cofre, ferido, tóxico). Todos terminam em apertar uma vez e ficar perto, e a IA do
  número certo vai sozinha a 8 a 13 m (`levels/bunker/station.gd:150-158` e `:217-222`).
- **Por quê:** o tema de cada sala é ótimo (o ferido que grita e chama mutante, os três números em sequência no tóxico). Mas
  o jogador muitas vezes só espera. No cofre, o pavio dá de 25 a 38 segundos para 7 de trabalho.
- **Melhoria, "Preencha direito" (M):** durante o trabalho aparece um momento de escolha: continuar rápido com barulho ou
  devagar em silêncio. No ferido, tapar a boca dele cala o grito e tira vida. No cofre, cortar o pavio dobra o prêmio e
  acelera o alarme. Onde: `station.gd`, um estado a mais, com valores em `data/work/`.

### Contratempos: OK, menos o apagão
- **Hoje:** seis, um ou dois por andar, depois de três salas abertas (`bunker_director.gd:22`). O alagamento (passo 0,78 e
  choque de 22 a cada 7 segundos, ajuda o Shark) é o melhor exemplo.
- **Apagão: SIMPLES DEMAIS.** Só muda a luz (`levels/bunker/mishaps/mishap_blackout.gd`; `bunker_director.gd:645-657`).
  Lasers, câmeras e alarme continuam ligados, e o mutante nota à mesma distância de 6,5 m (`enemies/enemy_cube.gd:30` e
  `:379`). Só o jogador fica cego.
- **Melhoria, "Economia de energia" (P):** sem luz, laser, câmera e alarme desligam e os mutantes notam de perto; mas a
  lanterna chama. Religar o gerador vira **escolha**. É a melhoria mais barata da lista perto do que rende.

---

## 7. Dinheiro e progresso

### Loja da missão e itens: SIMPLES DEMAIS
- **Hoje:** 3 ofertas entre 9, trocar custa $10 e sobe 10 por vez (`systems/economy/shop_data.gd:5-9`). Quase todos os itens
  são um número: botas 10%, colete 25, filtro 30%, recarga 0,75 (`data/shop.tres`). Vale só para quem o jogador controla.
- **Por quê:** a pergunta é sempre "qual número está pior". Nenhum item muda como se joga.
- **Melhoria 1, "Fiado, sim" (P):** hoje o vendedor diz "Fiado, não." (`ui/shop/shop_screen.gd:34`). Passa a aceitar vida
  máxima ou **um colega como garantia**: se a dívida não for paga até o fim da missão, aquele número vira recruta. Onde:
  `systems/economy/shop_data.gd:41`.
- **Melhoria 2, letras miúdas (M):** itens com vantagem grande e cláusula: colete que explode quando quebra, botas que não
  param de andar, cápsula vencida (poder em dobro, doença certa). O texto da cláusula vem pequeno no cartão. Onde:
  `shop_item.gd` e `data/shop.tres`.

### Equipamentos do clube: OK
- **Hoje:** quatro peças de $80 a $120, uma por número, ficam com a equipe (`systems/progress/gear_data.gd`).
- **Por quê:** são bem pensadas ("muda o jeito de jogar, não o número"). São só quatro: em poucas missões acaba.

### Graus e escolha de missão: SIMPLES DEMAIS
- **Hoje:** a letra decide a missão (`systems/progress/mission_data.gd:17-22`): Bunker em F e E, Laboratório em D e C, Metrô
  em B e A. Subir pede vencer sem baixa, salvar reféns ou repetir a vitória (`systems/progress/grade_data.gd:155-165`).
- **Por quê:** **não há escolha nenhuma entre uma missão e outra**, e o documento do jogo diz que o jogador "escolhe uma
  missão do seu grau". Nos graus C e B é preciso ganhar a mesma missão duas vezes seguidas.
- **Melhoria, "Quadro de serviços" (M):** no elevador, três ordens de serviço para a mesma missão, cada uma com uma cláusula
  absurda e um prêmio: "auditoria: cada tiro é descontado", "sem barulho, tem vizinho", "leve o estagiário: um número a
  menos", "patrocinado: o herói chega no andar 2 e atrapalha". Referência: Deep Rock Galactic. Onde: `mission_data.gd`,
  `levels/lobby/lobby.gd:206-214`; várias cláusulas são só valores que `GradeData` já tem.

### O que fica entre runs, e o fim da run: SIMPLES DEMAIS
- **Hoje:** 13 troféus e recordes que não liberam nada. **E a run não acaba em derrota:** se todos morrem, a equipe volta ao
  clube no mesmo grau, com o equipamento e metade do dinheiro (`systems/session.gd:227-261`; `grade_data.gd:162-165`). Só
  "Nova carreira" no menu recomeça.
- **Por quê:** o documento do jogo diz que a run vai "da equipe F até a morte". Sem fim, a derrota só custa os pontos dos
  agentes, e perder a mesma missão várias vezes não tem peso. **É uma decisão sua, não um defeito certo.**
- **Melhoria, "Reestruturação" (M):** a equipe exterminada é **dissolvida**: volta a F, mas o prédio lembra. Cada equipe
  extinta deixa uma coisa para sempre no clube, como uma mesa com o número, uma cláusula nova no quadro ou um item na
  loja. Assim morrer também abre conteúdo. Referência: Hades. Onde: `systems/session.gd:247`, `systems/run_save.gd`.

---

## 8. Base, co-op, começo e telas

### Base e folga: OK como lugar, SIMPLES DEMAIS como regra
- **Hoje:** nove acontecimentos (briga, vômito, cochilo, dança e outros), dardos, estande e troféus. Tudo enfeite, por
  decisão escrita em `docs/ajustes.md`.
- **Melhoria, "Ressaca" (M):** o que aconteceu na folga vai para a missão. Quem bebeu entra com Tremor; quem brigou não cobre
  o outro no primeiro andar; quem dormiu entra com 1 uso de gás a mais. O jogador pode interromper a cena. Onde:
  `levels/base/routine/events/`. **Isso muda uma decisão já tomada; precisa do seu sim.**

### Co-op: OK
- **Hoje:** START entra e assume um aliado; limite de 12 m na mesma tela; marcadores rápidos (`agents/squad_party.gd:9`,
  `agents/quick_marks.gd`).
- **Por quê:** os módulos por número já pedem conversa. Nada existe só para duas pessoas. "Último serviço" e "É uma ordem"
  ficam melhores ainda em co-op: um amigo manda o outro inalar.

### Começo e escolha do agente: OK
- **Hoje:** abertura, clube e armário, com os cinco números livres e uma linha de explicação cada
  (`systems/progress/locker_shelf.gd:8-26`).
- **Por quê:** simples e direto. O problema é o botão E vazio do 2, 3 e 4 (seção 3).

### Telas e inventário: SIMPLES DEMAIS
- **Hoje:** a ficha do agente no menu tem seis linhas: função, vida, arma, corpo, poder e doença
  (`ui/menu/agent_sheet.gd:10-21`).
- **Falta nela:** equipamento vestido, itens comprados nesta missão, níveis dos caminhos, atributos, exigência do grau.
- **Melhoria, "Prontuário" (P/M):** a ficha vira um formulário com tudo isso, em carimbos: "ITENS NÃO DEVOLVIDOS",
  "EXPECTATIVA DE VIDA: 2 salas". Onde: `ui/menu/agent_sheet.gd`; os dados já existem.

---

## O que o código faz e o jogador não tem como saber

1. **O que cada formação dá.** Nem o nome aparece em tela nenhuma.
2. **O que cada doença e cada poder faz.** Só o nome aparece; não existe campo de descrição (`systems/gas/disease.gd`,
   `systems/gas/gas_power.gd`).
3. **Itens comprados na missão** somem da vista depois da compra.
4. **A exigência para subir de grau** só aparece no elevador do clube (`levels/lobby/lobby.gd:209`), não durante a missão,
   quando faz diferença (quantas quedas, quantos reféns).
5. **A corrida contra o Meteoro:** se a equipe derruba o vilão antes do impacto, ele só pousa e ninguém morre
   (`heroes/hero_meteor.gd:72-84`). É ótimo e nada conta isso.
6. **Os aliados não usam gás**, então os poderes deles passam a run como "?".
7. **O mutante mira mais em quem você controla**, e trocar de agente muda o alvo (`agents/squad.gd:307-316`).

## Ordem que eu seguiria

1. **Consertos e baratas (P):** Névoa, apagão que desliga lasers e câmeras, alavanca na senha, nome da formação na tela.
2. **O tema vira regra (M):** ordem de inalar, formulário de baixa, contrato do herói.
3. **Variedade entre missões (M):** quadro de serviços, E de fábrica para 2, 3 e 4.
4. **Grande (G):** uma regra própria por vilão.

## Decisões que são suas

- A equipe exterminada continua no mesmo grau, como hoje, ou a run acaba?
- A folga continua só enfeite, ou passa a ter efeito na missão?
