# Jogos de referência: o que eles têm e o GAS não tem

Pesquisa de 25/12/2026. Nada foi mudado no projeto.

**Como ler**

- **Funciona assim:** veio da página ligada, que foi aberta.
- **Por que funciona:** quando a explicação é do estúdio, está escrito quem disse. O resto é leitura minha, marcada **[leitura minha]**.
- **No GAS:** é tudo proposta minha. Os números são ponto de partida para testar.
- As páginas foram lidas por uma ferramenta que resume. Antes de copiar um número exato, abra a página.

## Resumo

O GAS está bem servido de luta, equipe, módulos, heróis e humor. O que falta é **decisão no meio da missão**. Hoje o jogador luta, junta dinheiro e compra. Quase nada muda o jeito de jogar entre a entrada e o vilão.

Os oito buracos, em ordem:

1. Escolher uma evolução durante a missão.
2. Poder, arma e número combinarem entre si.
3. Escolher a missão, e ela ter objetivos diferentes.
4. Arriscar mais para ganhar mais.
5. Saber o prêmio da sala antes de abrir a porta.
6. Os agentes deixarem história.
7. Um final em que é preciso sair vivo.
8. Recarga com habilidade e peças de arma.

## O que o GAS já tem, conferido no projeto

| Tema | Como está hoje | Onde vi |
| --- | --- | --- |
| Poder do gás | 8 poderes. O recruta nasce com um, sorteado entre 2 ou 3 do corpo dele, e fica com ele até morrer. O poder não evolui | `systems/gas/gas_state.gd`, `data/body_*.tres` |
| Evolução | 15 caminhos e 4 atributos. O ponto só vem no fim da missão vencida e se gasta na base | `systems/session.gd`, `data/paths/` |
| Prêmio no andar | Baús e módulos dão dinheiro; baús também dão bala e às vezes cura. Nenhum dá melhoria | `levels/bunker/loot_crate.gd`, `module_vault.gd` |
| Loja da missão | 9 itens, 3 à venda por vez. Quase todos são cura, bala ou número maior; só a bala perfurante muda o tiro | `data/item_*.tres`, `data/shop.tres` |
| Equipamento | 4: ghillie, visão noturna, mira laser e bastão de choque | `data/gear_*.tres` |
| Armas | 3 (pistola, fuzil e precisão), sem peças nem versões | `data/weapon_*.tres` |
| Missão | O grau decide o mapa: bunker (F, E), laboratório (D, C), metrô (B, A). Não há escolha. Todas terminam no vilão e no herói | `systems/progress/mission_data.gd`, `bunker_director.gd` |
| Risco | Só o que o jogo sorteia (contratempos). O jogador nunca pede mais dificuldade. Exceção: deixar o Devorador crescer paga mais | `levels/bunker/mishaps/` |
| Perda | O memorial da base conta quantos morreram, e só. Não guarda quem, onde nem como | `levels/base/memorial.gd`, `session.gd` |
| Depois do Alpha | O grau A não tem próximo passo | `data/grades.tres` |
| Comunicação | Marcar chão, inimigo ou perigo, e as 4 ordens do líder | `agents/quick_marks.gd`, `squad_orders.gd` |

O próprio projeto já tinha visto dois desses buracos em 21/12: `docs/revisao_mecanicas.md` sugeria escolher uma habilidade ao vencer cada andar e fazer os itens conversarem com o poder. Não achei no projeto a decisão nem o código disso.

---

## Os jogos

### 1. Hades

**a) Escolher uma de três melhorias durante a partida**
- **Funciona assim:** cada deus oferece três bênçãos, e o jogador fica com uma até o fim da partida ([Wikipedia](https://en.wikipedia.org/wiki/Hades_(video_game))). Ataque, especial, arremesso, chamado e corrida guardam uma bênção cada ([Fextralife](https://hades.wiki.fextralife.com/Boons)).
- **Por que funciona [leitura minha]:** a pessoa monta o personagem enquanto joga, e perder uma coisa para levar outra faz a escolha pesar.
- **No GAS: "Reação do corpo".** Ao vencer o capanga dos andares 1 e 2, o 5 examina o agente e aparecem três reações. Elas mudam **o poder que ele já tem**, sem trocar o sorteado, porque o GDD diz que o poder não se escolhe. Exemplo para a Descarga: pular para mais um alvo, durar mais e doer no dono, ou soltar tudo num estouro só.

**b) A porta mostra o prêmio**
- **Funciona assim:** o símbolo na porta diz o que há do outro lado: dinheiro, vida, bênção de um deus, loja ou caveira de mini-chefe com prêmio melhor ([Shacknews](https://shacknews.com/article/122186/door-symbol-meanings-hades)).
- **Por que funciona [leitura minha]:** transforma "qual corredor" em "do que eu preciso agora".
- **No GAS: luz sobre a porta.** O bunker já é um labirinto com ramos. Uma lâmpada em cima da porta fechada diz o tipo: dinheiro, remédio, gás, arma ou perigo com prêmio dobrado. Só o 3 lê a placa de longe; os outros, encostando. Sem texto.

**c) Bênção dupla**
- **Funciona assim:** só aparece para quem tem bênçãos dos dois deuses certos ([Fextralife](https://hades.wiki.fextralife.com/Boons)).
- **No GAS:** entra em "combinações", com o Enter the Gungeon.

**d) Pacto de Punição**
- **Funciona assim:** depois de vencer, o jogador liga castigos escolhidos (inimigo mais forte, cura menor, tempo limitado, chefe com golpes novos). Cada um soma calor, e o calor é contado por arma ([RPG Site](https://rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards)).
- **No GAS: "Cortes de verba"**, para depois do Alpha. O governo corta algo da equipe, e o jogador escolhe o quê: sem barman no andar 2, uma cápsula de gás a menos, vilão com fase nova. Cada corte aceito rende uma peça no Hall. Contar por **número**: dá motivo para repetir com o 1, o 3 e o 5.

**e) A morte dá história**
- **Funciona assim:** encontros e falas mudam conforme o que aconteceu na partida, e o estúdio queria "to take the pain out of dying" ([Game Developer](https://gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death)).
- **No GAS:** o barman e os clientes comentam a última missão em uma linha: como o 4 morreu, qual herói veio, quem levou tiro amigo.

*Hades II: a wiki não abriu. Nada aqui vem dele.*

### 2. Ravenswatch

**a) O jogador escolhe quando enfrentar o chefe**
- **Funciona assim:** há três dias e três noites para se fortalecer; dá para ir ao chefe antes ou esperar o prazo ([Steam](https://store.steampowered.com/app/2071280/Ravenswatch)). Cada nível dura 18 minutos ([GameGrin](https://www.gamegrin.com/reviews/ravenswatch-review/)).
- **Por que funciona [leitura minha]:** cada desvio custa tempo, então explorar vira decisão.
- **No GAS: "O vilão está se arrumando".** Sem relógio na tela. Quanto mais a equipe demora no andar, mais pronta fica a sala do capanga: primeiro uma barricada, depois mais um guarda, depois um mutado. Ouve-se pelo rádio. Quem vai direto luta com menos melhorias e contra menos gente.
- **Cuidado:** só fazer junto com a porta que mostra o prêmio. Sozinho, vira pressa.

**b) Ajudar alguém no mapa e receber depois**
- **Funciona assim:** o jogador ajuda moradores, como os Três Porquinhos, e ganha recompensa para lutas futuras ([Steam](https://store.steampowered.com/app/2071280/Ravenswatch)).
- **No GAS: sobrevivente de outra equipe.** O ferido do módulo é um agente de outra letra. Salvo, ele aparece no andar seguinte abrindo uma porta por dentro ou segurando um corredor.

**c) Vidas divididas pela equipe**
- **Funciona assim:** há um prazo para levantar o caído; passado o prazo, gasta-se uma pena, e sem penas a morte é definitiva ([GameGrin](https://www.gamegrin.com/reviews/ravenswatch-review/)).
- **No GAS:** **não copiar.** O prazo que encolhe (60, 30, 15 segundos) já faz esse papel e é decisão do dono.

### 3. Helldivers (2015, visto de cima)

**a) Pedir apoio digitando um código no meio da luta**
- **Funciona assim:** em vez de menu, uma sequência de setas o mais rápido que der, sob ataque ([Cubed3](https://cubed3.com/review/1921/1/helldivers-playstation-4.html)). Depois joga-se um sinalizador que traz munição, bombardeio, torreta ou robô ([TheSixthAxis](https://www.thesixthaxis.com/2015/03/03/helldivers-review/)). Cada jogador leva quatro, e o diretor chama isso de talvez a parte mais importante do jogo ([GamingBolt](https://gamingbolt.com/helldivers-interview-gameplay-mechanics-stratagems-ps4-development-and-more)).
- **Por que funciona [leitura minha]:** o apoio é forte, mas quem pede fica exposto. A equipe precisa cobrir.
- **No GAS: "Chamada de campo" do 3.** O 3 disca no rádio das costas, parado, com a antena subindo. Três pedidos por missão, escolhidos na saída da base: caixa pelo duto de ar, porta destrancada por dentro, cano de vapor estourado numa sala. Num bunker nada cai do céu; tudo vem pela parede, pelo chão ou pelo duto. Também esmaga aliado.

**b) Sair vivo é a última fase**
- **Funciona assim:** cumprido ou perdido o objetivo, a equipe chama a nave. Ela leva 90 segundos, e a chamada atrai inimigos para o ponto de pouso ([Wikipedia](https://en.wikipedia.org/wiki/Helldivers)).
- **Por que funciona [leitura minha]:** o fim tem um pico próprio, e quem ficou para trás vira problema de todos.
- **No GAS: "Saída pelos fundos".** O herói vence e vai dar entrevista. O bunker começa a cair, e a equipe tem 60 a 90 segundos para chegar ao elevador, carregando caídos e, se quiser, uma mala de dinheiro que deixa o passo lento. Quem não chega vira recruta novo.
- **Decisão do dono:** o GDD diz que a missão termina quando o herói derrota o vilão. Isto muda essa regra.

**c) Objetivos que variam**
- **Funciona assim:** tomar e defender pontos, destruir ninhos, escoltar ([Game Informer](https://gameinformer.com/games/helldivers/b/playstation4/archive/2015/03/03/helldivers-review-game-informer.aspx)), resgatar sobreviventes ([Cubed3](https://cubed3.com/review/1921/1/helldivers-playstation-4.html)). Alguns podem falhar sem acabar a missão ([Wikipedia](https://en.wikipedia.org/wiki/Helldivers)).
- **No GAS:** entra em "contratos", com o Deep Rock Galactic.

### 4. SYNTHETIK

**a) Recarga com tempo certo**
- **Funciona assim:** apertar de novo na hora certa da barra termina a recarga na hora e dá mais dano aos próximos tiros ([site oficial](https://www.synthetikgame.com/weapons)).
- **Por que funciona [leitura minha]:** a pausa chata vira um pequeno acerto, sem peça nova na tela.
- **No GAS:** apertar R de novo durante a recarga hoje não faz nada (`weapon_magazine.gd`), então a tecla está livre. Um "clac" e um brilho na arma avisam a hora. Acertar encaixa o pente; errar custa meio segundo e o agente bate na arma com a mão. No 2, que põe bala por bala, cada bala certa entra mais rápido.

**b) Escolher uma de três peças para a arma**
- **Funciona assim:** um kit monta uma peça entre três sorteadas, de um total de mais de vinte, e a arma tem quatro encaixes ([site oficial](https://www.synthetikgame.com/weapons)).
- **No GAS: "Gambiarra".** Na sala da oficina, que já existe no bunker, uma bancada oferece três peças para a arma do número. Uma por missão, e aparece no modelo. Exemplos: cano serrado (perto dói mais, longe não chega), pente colado (mais bala, recarga lenta), silenciador de lata (não acorda quem dorme). Só peça que muda o jeito de jogar, como o GDD pede.

**c) Arma amaldiçoada**
- **Funciona assim:** entre 20 versões possíveis há a amaldiçoada, com dano muito alto e chance de ferir o dono ([site oficial](https://www.synthetikgame.com/weapons)).
- **No GAS:** arma suja de gás: tira mais, mas cobra vida máxima a cada pente. Usa o custo que o jogo já tem.

**d) Arma que trava e esquenta**
- **Não copiar.** Mais uma barra, num jogo que já tem vida, gás, balas e recarga.

### 5. Enter the Gungeon

**a) Combinações com nome**
- **Funciona assim:** certos pares de itens ganham um efeito só deles. Uma seta azul sobe na cabeça do personagem e o nome aparece ([wiki](https://enterthegungeon.wiki.gg/wiki/Synergies)). Uma atualização somou cerca de 350 ([wiki](https://enterthegungeon.wiki.gg/wiki/Advanced_Gungeons_%26_Draguns_Update)).
- **Por que funciona [leitura minha]:** um item comum fica emocionante por causa do que você já carrega.
- **No GAS: "Receitas".** Começar com 12, escritas à mão. Exemplos:
  - Bastão de choque + Descarga: o golpe pesado vira ponto de partida do raio.
  - Ghillie + Vulto: o invisível deixa uma cópia parada, que os mutantes atacam.
  - Frasco do 5 + granada do 4: a nuvem explode. Fere a equipe também.
  - Pulso perto do 1 em Retranca: a onda empurra só para fora do grupo.
  - Qualquer choque num andar com água: corre pela poça e pega todo mundo. A água do andar 2 hoje é só visual fora do contratempo.
- Sinal: os dois objetos piscam juntos e o nome aparece uma vez no cartão. Nada de texto longo.

**b) Maldição que você aceita**
- **Funciona assim:** itens fortes e altares sobem um valor escondido. Com ele surgem inimigos mais perigosos, que largam mais dinheiro ([wiki](https://enterthegungeon.wiki.gg/wiki/Curse)).
- **No GAS:** usar gás já deveria ser isso. Ver "Arriscar mais", abaixo.

**c) Altares de troca**
- **Funciona assim:** dar um coração por 25% a mais de dano; encarar três ondas por um baú; trocar a arma por cura ([wiki](https://enterthegungeon.wiki.gg/wiki/Shrines)).
- **No GAS: salas de troca**, com cara do lugar. Máquina de sangue da triagem: dá vida máxima, recebe dinheiro. Cela com um mutante preso batendo na porta: solte e lute por um prêmio. Geladeira do laboratório: uma ampola sem rótulo, que cura ou adoece.

### 6. Risk of Rain 2

**a) Santuário da Montanha**
- **Funciona assim:** de graça, ele deixa o chefe da fase mais difícil e paga uma cópia a mais de cada item para o grupo. Dá para ligar mais de um, e soma ([wiki](https://riskofrain2.wiki.gg/wiki/Shrine_of_the_Mountain)).
- **Por que funciona [leitura minha]:** o time decide junto, antes, e sabe o que ganha. É a forma mais limpa de risco escolhido que encontrei.
- **No GAS: "Interfone do capanga".** Perto da sala do chefe há um interfone. Alguém aperta e xinga. O capanga chama um reforço ou já começa na segunda fase, e a Reação do corpo do fim do andar vem com quatro opções no lugar de três. Qualquer um pode apertar, até o amigo sem noção.

**b) Artefatos**
- **Funciona assim:** regras que se ligam no começo da partida. Um faz os aliados darem 500% de dano com 10% da vida; outro dobra os inimigos com metade da vida; outro deixa escolher cada item ([wiki](https://riskofrain2.wiki.gg/wiki/Artifacts)).
- **No GAS: "Memorandos".** Papéis no quadro da base com regra absurda para uma missão: "Hoje só golpe", "Todos com o mesmo poder", "Cabeça grande". Destravam com troféus, que hoje não dão nada além da peça no Hall.

**c) Dificuldade que sobe com o relógio**
- **Funciona assim:** o tempo de partida aumenta a vida e o dano dos inimigos sem parar ([wiki](https://riskofrain2.wiki.gg/wiki/Difficulty)).
- **Não copiar assim.** O GDD diz que a vida dos inimigos quase não sobe. Fica a versão do Ravenswatch, em que muda a sala e não o número.

### 7. Deep Rock Galactic

**a) Dez tipos de missão, com objetivo extra**
- **Funciona assim:** coletar, escoltar, salvar máquinas, caçar alvos, sabotar. Quase todas têm também um objetivo secundário ([wiki](https://deeprockgalactic.wiki.gg/wiki/Missions)).
- **Por que funciona [leitura minha]:** os mesmos inimigos e salas rendem partidas diferentes.
- **No GAS: três contratos no elevador.** Hoje o elevador mostra um destino. Passaria a mostrar três cartões, no mesmo mapa do grau:
  - **Caçar o vilão:** o de hoje.
  - **Tirar a testemunha:** achar um cientista e levá-lo vivo até em cima. Ele tem medo e trava no escuro.
  - **Apagar as provas:** quatro arquivos para queimar, um por ala. Cada fogo chama gente.
  - **Buscar amostra:** carregar um tonel de gás roxo. Quem leva não atira, e se cair ele vaza e muta quem pisar.
- O herói pode vir em todos, inclusive quando não precisa, e levar o crédito.

**b) Avisos e bônus de perigo**
- **Funciona assim:** a missão pode ter até dois avisos ruins, como pouco oxigênio ou inimigo de elite, e cada um aumenta o pagamento. Também existem bons, como corrida do ouro ([wiki](https://deeprockgalactic.wiki.gg/wiki/Missions)). Perigo, avisos, tamanho e complexidade somam num multiplicador ([wiki](https://deeprockgalactic.wiki.gg/wiki/Hazard_Bonus)).
- **No GAS:** o cartão mostra o contratempo já certo e o quanto paga a mais. Seis contratempos já existem no código; falta deixar escolher. Exemplo: "Metrô, alagado, +40%".

**c) Evento de máquina**
- **Funciona assim:** opcional, no máximo um por missão, três minutos no relógio, exigência que cresce com o número de jogadores ([wiki](https://deeprockgalactic.wiki.gg/wiki/Machine_Events)).
- **No GAS:** uma prensa antiga que faz cápsulas. O 4 segura a alavanca, o 3 lê a pressão, os outros trazem tambores enquanto chegam mutantes. No fim, uma peça de arma ou uma reação a mais.

### 8. Darkest Dungeon e XCOM 2: War of the Chosen

**a) Defeitos e manias**
- **Funciona assim:** recrutas já chegam com pelo menos uma mania boa e uma ruim, e ganham outras depois das expedições ([wiki](https://darkestdungeon.wiki.gg/wiki/Quirks)).
- **Por que funciona:** o estúdio diz que as falas de cada classe e a repetição das mesmas fraquezas criam uma história que se reconhece ([Game Developer](https://gamedeveloper.com/design/game-design-deep-dive-i-darkest-dungeon-s-i-affliction-system)).
- **No GAS: "Observação do RH".** Cada recruta chega com uma, escrita na ficha e visível no corpo: "ronca" (dormindo na base, acorda os outros), "mão leve" (acha mais dinheiro, some com parte), "medo de escuro" (erra mais no apagão), "fã do Shark" (melhor quando ele chega). No máximo uma boa e uma ruim. Nada de tirar o controle do jogador.

**b) Registro de quem morreu**
- **Funciona assim:** o cemitério guarda nome, nível, classe e como a pessoa morreu ([wiki](https://darkestdungeon.wiki.gg/wiki/Graveyard)).
- **No GAS: ficha no memorial.** O agente continua sem nome, como manda o GDD. A plaquinha diz o que o governo sabe: "4F, 3 missões, 27 finalizações. Comido." Ao lado, a foto da kill cam. O jogo já sabe quem matou, porque a kill cam depende disso; falta guardar.

**c) Laço entre dois soldados**
- **Funciona assim:** quem joga junto cria laço e ganha ação extra ([Gamepressure](https://www.gamepressure.com/xcom2/soldier-relations/z9a107)). Ser os dois únicos vivos, ou carregar o outro para fora, aumenta o laço na hora ([PCGamesN](https://www.pcgamesn.com/xcom-2/xcom-2-soldier-bonds-war-of-the-chosen)). Se um morre, o outro pode atacar sem controle ou fugir ([Wikipedia](https://en.wikipedia.org/wiki/XCOM_2:_War_of_the_Chosen)).
- **No GAS: "Dupla".** Quem levantou alguém em três missões vira dupla dele: levanta mais rápido e os dois batem o capacete na base. Se um morre, o outro ganha 10 segundos de fúria. Depois senta ao lado do banco vazio no bar.

**d) O inimigo que volta**
- **Funciona assim:** os Escolhidos ganham habilidades novas com o tempo, voltam mesmo derrotados e só morrem de vez quando a base deles cai ([Wikipedia](https://en.wikipedia.org/wiki/XCOM_2:_War_of_the_Chosen)).
- **No GAS: "O promovido".** O mutante que matou um agente seu volta na próxima missão como guarda, usando o capacete numerado dele. Vencê-lo devolve o capacete ao memorial. Junta morte cômica, memória e luta.

**e) Estresse que tira o controle**
- **Funciona assim:** acima de 100 de estresse, o herói costuma desobedecer e piorar o grupo ([wiki](https://darkestdungeon.wiki.gg/wiki/Stress)).
- **Não copiar.** O estúdio usa isso num jogo de turnos. Em tempo real, com fogo amigo, seria perder por um sorteio.

### 9. Dead Cells

**a) Baú amaldiçoado**
- **Funciona assim:** dá um prêmio melhor que o da fase, mas até matar 10 inimigos qualquer dano mata ([wiki](https://deadcells.wiki.gg/wiki/Cursed_chest)).
- **Por que funciona [leitura minha]:** o preço é claro, curto e depende só de jogar bem.
- **Contraponto lido:** uma crítica antiga dizia que o prêmio não valia o risco ([GameSkinny](https://www.gameskinny.com/zlrud/dead-cells-opening-the-cursed-chest-isnt-worth-it); só vi o resumo da busca). O prêmio precisa ser bom de verdade.
- **No GAS: "Tubo rachado".** Uma cápsula de gás do vilão. Quem respira recebe agora uma Reação do corpo e, até finalizar 6 mutantes, cai com qualquer golpe. Os outros têm que protegê-lo. Num jogo de equipe, o risco de um vira tarefa de todos.

**b) Porta com hora e porta sem dano**
- **Funciona assim:** a porta tranca se você demora; dentro há dinheiro e um altar com itens para escolher. Outra só abre para quem venceu o chefe sem apanhar ([wiki](https://deadcells.wiki.gg/wiki/Timed_door)).
- **No GAS:** o cofre do capanga vai queimando enquanto a luta dura: quanto mais rápido vencer, mais sobra. Sem trancar nada. O próprio autor do jogo diz que não é justo punir alguém por algo que ele não tinha como saber ([Game Developer](https://gamedeveloper.com/business/tuning-i-dead-cells-i-to-appeal-to-players-both-fast-and-slow)).

**c) Itens que dependem do estado do inimigo**
- **Funciona assim:** um item aplica veneno, óleo ou gelo, e outro bate mais em quem está assim ([wiki](https://deadcells.wiki.gg/wiki/Affixes)).
- **No GAS:** regra única, fácil de lembrar: **molhado + choque** e **gás + fogo**. Vale para equipe e inimigos. Serve de base para as receitas.

### 10. Castle Crashers (só combate e progressão)

**a) Bicho de estimação com função**
- **Funciona assim:** um bicho por vez, que luta junto, melhora atributo ou tem efeito próprio, como fazer o inimigo derrotado largar fruta ([Wikipedia](https://en.wikipedia.org/wiki/Castle_Crashers)).
- **No GAS: mascote da base.** Um por equipe: uma barata de máscara que acha baú, um rato que rouba a chave, um filhote de mutante que rosna para o Espreitador. Salvo em missão, mora no bar. É barato em humor e dá algo para colecionar.

**b) Amigos brigando pelo prêmio**
- **Funciona assim:** no fim, os jogadores lutam até a morte pelo beijo da princesa ([Wikipedia](https://en.wikipedia.org/wiki/Castle_Crashers)).
- **No GAS: briga pela foto.** Depois da vitória, 15 segundos para aparecer ao lado do herói na capa do jornal. Vale empurrão e coronhada, sem perda real. A foto vai para a parede do bar. Só no co-op.

**c) Golpes novos conforme sobe de nível**
- **Funciona assim:** alguns níveis abrem combinações novas de golpes ([Wikipedia](https://en.wikipedia.org/wiki/Castle_Crashers)).
- **No GAS:** o combo é um só para todos. Um golpe próprio por número, aberto no caminho dele, diferenciaria mais do que "mais dano".

---

## Quadro: eles têm, nós não temos

Falta: **alta** = muda o jogo; **média** = enriquece; **baixa** = enfeite ou depois.

| Tema | Eles têm | Nós | Falta |
| --- | --- | --- | --- |
| **Escolhas durante a missão** | Uma de três melhorias (Hades); uma de três peças (SYNTHETIK) | Só compra de consumo | **Alta** |
| | Porta mostra o prêmio (Hades) | Portas iguais; o mapa mostra só as salas | **Alta** |
| | Decidir quando enfrentar o chefe (Ravenswatch) | Pode explorar à vontade, sem custo | Média |
| **Combinações de poder** | Pares com efeito próprio (Gungeon); bênção dupla (Hades) | Quase nada: a Química do 5 barateia o gás. Poder, arma e equipamento não se tocam | **Alta** |
| | Estado do inimigo multiplica o dano (Dead Cells) | Só o alvo marcado, pela Marcação do 2 ou pela mira laser | **Alta** |
| **Armas** | Recarga com tempo certo, peças e versões (SYNTHETIK) | 3 armas fixas | Média |
| **Objetivos e missões** | Dez tipos, com objetivo extra (DRG); tomar, escoltar, resgatar (Helldivers) | Um tipo, três cenários, sem escolha | **Alta** |
| | Sair vivo é uma fase (Helldivers) | Acaba quando o vilão cai | Média |
| **Risco escolhido** | Chefe mais forte por mais prêmio (RoR2); baú amaldiçoado (Dead Cells); maldição (Gungeon); avisos que pagam (DRG) | Só o Devorador, e sem avisar | **Alta** |
| **Perda e memória** | Registro da morte e manias (Darkest Dungeon); laços e rival que volta (XCOM 2) | Um número no memorial | **Alta** |
| **Progressão permanente** | Castigos opcionais depois de vencer (Hades); regras malucas que se destravam (RoR2) | 13 troféus de vitrine; nada depois do Alpha | Média |
| **Comunicação e co-op** | Apoio pedido por código, sob fogo (Helldivers) | O 3 só liga para o herói no fim | Média |
| | Marcar qualquer recurso, com distância ([DRG](https://deeprockgalactic.wiki.gg/wiki/Laser_Pointer)) | Marca chão, inimigo e perigo. Falta baú, remédio e porta | Baixa |
| | Disputa boba entre amigos (Castle Crashers) | Só o fogo amigo | Baixa |
| **Salas e eventos** | Altares de troca (Gungeon); eventos de máquina (DRG); pedidos de moradores (Ravenswatch) | 7 módulos e 6 contratempos, quase todos obstáculo com prêmio em dinheiro | Média |

## O que NÃO vale copiar

| Ideia | De onde | Por que não |
| --- | --- | --- |
| Tirar o controle do personagem | Darkest Dungeon | Em tempo real e com fogo amigo, é perder por sorteio |
| Vida e dano do inimigo subindo com o relógio | Risk of Rain 2 | O GDD quer dificuldade por mistura de papéis, não por vida |
| Dezenas de itens que só somam número | gênero todo | O GDD manda ficar de fora |
| Centenas de combinações | Gungeon (cerca de 350 numa atualização) | Equipe pequena. Doze bem feitas aparecem mais |
| Arma que trava e esquenta | SYNTHETIK | Mais uma barra na tela |
| Vidas divididas pela equipe | Ravenswatch | O prazo que encolhe já faz isso |
| Tarefas semanais | [DRG](https://deeprockgalactic.wiki.gg/wiki/Assignments) | Pede manutenção constante e público online |
| Campanha mundial da comunidade | [Helldivers](https://store.steampowered.com/app/394510/HELLDIVERS_Dive_Harder_Edition/) | Precisa de servidor. O GAS não tem |
| Mais uma moeda ou barra de nível | gênero todo | Já há grau, pontos, treino, dinheiro e troféus |

## Se for fazer, em que ordem

1. **Reação do corpo** com 3 opções para cada um dos 8 poderes, e **duas regras de estado** (molhado + choque, gás + fogo). Sem isso, risco e portas não têm um prêmio que valha.
2. **Luz na porta** e **Interfone do capanga**. Usam salas e chefes que já existem.
3. **Ficha no memorial** e **Observação do RH**. É mais dado e texto curto do que sistema.
4. **Três contratos no elevador**, começando por "tirar a testemunha", porque refém e fuga pela porta já existem na luta final.
5. O resto depois de ver gente jogando.

**Regras do projeto que cada ideia tem que respeitar:** nada de círculo no chão; nada de texto explicando; sem "tem certeza?"; a escolha tem que caber no online, que hoje viaja só comandos (a loja já resolveu isso); números em `data/`.

## Decisões que são do dono

- A Reação do corpo escolhe **como** o poder muda. O poder continua sorteado. Está de acordo com o GDD?
- A missão pode continuar depois que o herói vence (Saída pelos fundos)?
- Pode existir missão sem vilão no fim?
- Os agentes não têm identidade. Uma ficha de números e manias fere isso ou reforça a piada?

## O que não consegui confirmar

- **Wikis do Fandom** (Hades, Helldivers, SYNTHETIK, Ravenswatch) recusaram a leitura. Usei outras páginas.
- **Hades II:** nenhuma página da mecânica abriu. Ficou de fora.
- **Bênção dupla do Hades:** confirmei a exigência dos dois deuses, sem exemplos.
- **Ravenswatch:** as páginas discordam. A Steam fala em 3 dias e 3 noites; o [COGconnected](https://cogconnected.com/review/ravenswatch-review/) diz 4 ciclos. Os 18 minutos aparecem nas duas análises.
- **Helldivers de 2015:** não achei página que explique como se traz de volta um morto, nem a arma recarregada por um amigo. As que li sobre isso eram do segundo jogo.
- **Risk of Rain 2:** a tabela lida lista as impressoras 3D, mas não explica a troca. Não usei.
- **Castle Crashers:** só a Wikipedia abriu. As análises recusaram. É a parte com fonte mais fraca.
- **XCOM 2:** cansaço dos soldados e cartazes apareceram só em resumo de busca. Não usei.
- **Dead Cells, Risk of Rain 2 e Hades (portas):** não achei o estúdio explicando o porquê dessas mecânicas. O "por que funciona" é leitura minha.
- **GAS:** li código e dados; não joguei nem rodei. Não sei se as ideias ficam divertidas; isso só com gente.
