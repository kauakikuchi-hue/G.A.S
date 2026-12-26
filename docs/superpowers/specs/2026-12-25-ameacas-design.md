# Ameaças: movimento, laser, avisos e comportamento

Data: 25/12/2026. Estado: **em construção**. O dono mandou corrigir; o que muda regra ou número de luta está marcado e traz o valor antigo ao lado.

Marcas usadas aqui: **[dono]** = o dono decidiu. **[proposta]** = escolha do Claude, o dono pode trocar.

## Hoje

O dono: "eles estão andando de braços abertos", "a animação não tá natural", o tiro à distância é uma "listra feia" que "não dá pra saber o que é", e os avisos precisam ser refeitos, com foco também na inteligência deles.

Medido no jogo, com cada tipo andando na velocidade máxima (0° = braço pendurado, 90° = braço em T):

| Tipo | Braço aberto | Passos por segundo | Vezes que a animação é acelerada |
|---|---|---|---|
| Perseguidor | 35° | 5,0 | 3,4 |
| Espreitador | 35° | 6,4 | 4,3 |
| Investida | patas | 5,9 | 2,9 |
| Brutamontes | 55° | 4,3 | 3,7 |
| Atirador | patas | 3,6 | 1,9 |
| Suporte | patas | 3,1 | 1,6 |
| Controlador | 27° | 3,7 | 2,7 |
| Devorador | patas | 12,5 | 6,6 |
| Capanga pequeno | 55° | 3,6 | 2,6 |
| Capanga grande | 55° | 2,4 | 2,1 |
| Vilões | 24° | 2,4 a 3,3 | 1,8 a 2,5 |

- **A causa dos braços abertos é o estilo, não o esqueleto.** O corpo vem da Tripo em T (90°) e o gerador põe a mão num ponto fixo ao lado do corpo. Esse ponto está escrito em `estilos.py`: 0,75 braço para fora e 0,55 para baixo dá 54°, e o jogo mediu 55°. O andar balança a mão para a frente e para trás, mas nunca a traz para dentro.
- **O passo é curto demais.** Existe uma animação de andar por corpo, feita para uma velocidade 2 a 6 vezes menor que a real. Para o pé não deslizar, o jogo a acelera. O resultado é um corpo de 2 m dando passinhos de rato.
- **Bando em sincronia.** Dois iguais têm sempre a mesma fase: a animação começa do zero em todos.
- **De lado e de costas o pé desliza.** Só existe o andar para a frente, e quem ronda o alvo anda de lado.
- **O laser nasce no chão.** Sai de um ponto fixo a 0,5 m do pé do Atirador, e não do corpo, e é uma tira lisa deitada.
- **Todos esperam a vez do mesmo jeito:** girando em volta do alvo. Antes de ver alguém, ficam parados.

## Referências

| Assunto | De onde | O que foi usado |
|---|---|---|
| Andar à toa antes de ver alguém | [Left 4 Dead, palestra da Valve](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) | Infectado comum vaga "em transe" até um sobrevivente o alertar |
| Corpo que conta quem é | [Guia dos infectados de Left 4 Dead 2](https://steamcommunity.com/sharedfiles/filedetails?id=833513976) | Charger: um braço enorme e o outro mole. Hunter: agacha antes do bote. Jockey: corcunda e inquieto. Smoker: fica longe |
| Investida que se paga | [Left 4 Dead 2](https://en.wikipedia.org/wiki/Left_4_Dead_2) | O Charger fica tonto quando bate na parede |
| Corrida e sincronia | [Dying Light: The Beast](https://gamingbolt.com/dying-light-the-beast-develops-outlines-improvements-to-volatiles-for-more-terrifying-nights) | A Techland refez o andar e o ciclo de corrida dos Voláteis, e diz no próprio diário que diminuiu a sincronia entre eles |
| Volátil | [Wiki de Dying Light](https://dyinglight.wiki.gg/wiki/Volatile) | Caça em grupo, muito rápido, perde tempo em curva fechada, salta de longe |
| Quanto acelerar uma animação | [Epic, animação do Lyra](https://www.unrealengine.com/tech-blog/adapting-lyra-animation-to-your-ue5-game) | No máximo 15 a 20% para mais ou para menos |
| Passada e tamanho | [Heglund e Taylor](https://cob.silverchair.com/jeb/article-split/138/1/301/5532/Speed-Stride-Frequency-and-Energy-Cost-Per-Stride) | Bicho grande dá menos passos por segundo que bicho pequeno |
| Muitas patas | [Marcha de aranhas](https://pmc.ncbi.nlm.nih.gov/articles/PMC3689776) | Patas vizinhas alternadas, cada par um pouco atrasado |
| Cercar | [Darktide e Vermintide, diário da Fatshark](https://forums.fatsharkgames.com/t/darktide-101-enemy-design-and-prototyping-dev-blog/98452) | Vagas em volta do jogador espalham o bando; quem atira guarda distância; especialista tem comportamento simples de ler |
| Esperar a vez | [Círculo de batalha](https://code.tutsplus.com/battle-circle-ai-let-your-player-feel-like-theyre-fighting-lots-of-enemies--gamedev-13535t) | Sem vaga, o inimigo se move e não atropela os outros |
| Mira do laser | [Tiro instantâneo justo](https://critpoints.net/2016/08/08/hitscan-solutions-and-drawbacks/) | A mira a laser antes do tiro (Uncharted, Vanquish) e o sinal claro antes do raio (Half-Life) |
| Carga do tiro | [Ataques e avisos](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing) | Partículas juntando na arma, som que sobe e clarão antes de sair |
| Marca do tamanho certo | [Clareza em League of Legends](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) | O desenho tem de bater com a área de dano; o que é perigoso é o mais claro da tela; o resto quieto |
| Camadas do feixe | [Feixe de energia passo a passo, Real Time VFX](https://realtimevfx.com/t/breakdown-stylized-energy-beam/21866) | Partículas para dentro na carga, um feixe firme e outro solto por cima, ruído correndo e recortando, estrela na ponta |
| Carga e estouro | [Canhão de pulso passo a passo, Real Time VFX](https://realtimevfx.com/t/step-by-step-vfx-breakdown-pulse-cannon-effect/3161) | Riscos puxados para a boca da arma e o clarão no chão |
| Desenho do efeito | [Fogo e fumaça do RiME, por Simon Trümpler](https://simonschreibt.de/gat/stylized-vfx-in-rime/) | Forma feita no shader, ruído que rasga a borda, some se desfazendo. Nenhuma figura pronta |
| Setas na faixa | [Marcas de Final Fantasy XIV](https://consolegameswiki.com/wiki/AoE) | Setas mostram para onde o golpe vai |

A palestra da Valve e o guia não descrevem o andar do Tank nem do Charger. O jeito de cada corpo saiu do modelo e de `references/monstros_criaturas.png`.

## Regras

### Movimento

- **[dono]** Nada de braços abertos. Cada corpo anda conforme a anatomia dele.
- Andando, nenhum braço passa de 20° para fora, em média.
- Cada corpo ganha andares feitos para a velocidade em que o jogo o move: um lento, para vagar e rondar, e um rápido, para perseguir. Na velocidade máxima a animação roda a 1,0.
- O pé de apoio não desliza mais que 15% da velocidade do corpo, para a frente, de lado ou de costas.
- Dois iguais nunca começam no mesmo ponto do ciclo.
- Rondando, o quadril vira para onde ele anda, e o tronco e a cabeça continuam no alvo. Aranha e Investida andam de lado, como caranguejo.
- O corpo desenhado vira aos poucos; a regra da luta continua usando a direção de antes.

| Corpo | Jeito |
|---|---|
| Perseguidor | Corrida curvada, tronco quase deitado, garras compridas varrendo perto do chão. Vagando, arrasta uma perna |
| Espreitador | Mesmo corpo, de quatro: rasteja rondando e galopa para atacar |
| Investida | Caranguejo baixo e pesado, patas batendo em ordem |
| Brutamontes | Pesado, gingando atrás da placa, o braço grande pendurado na frente |
| Atirador | Aranha de patas altas, corpo quase parado, para a mira |
| Suporte | A mesma aranha, lenta, erguendo muito as patas |
| Controlador | Alto e mole: tronco caído, braços de peso morto, cabeça balançando atrasada |
| Devorador | Barriga no chão, anda gingando; com fome, galopa |
| Capanga pequeno | Homem forte, corrida de verdade, ombro mutante pesando para um lado |
| Capanga grande | Escudo na esquerda, braço gigante pendurado, passo longo e manco |
| Cobaia Zero | Pisa duro, ombros balançando, braços de lado |
| Doutor | Reto, passo longo e quieto, quase sem mexer os braços |
| Matriarca | Passo firme, quadril marcado, braço mutante mais pesado que o outro |

**[proposta]** Velocidades mais separadas entre os tipos, em metros por segundo:

| Tipo | Antes | Depois |
|---|---|---|
| Perseguidor | 5,2 | 5,6 |
| Investida | 4,6 | 4,2 |
| Brutamontes | 3,0 | 2,6 |
| Controlador | 3,4 | 2,8 |
| Suporte | 3,0 | 2,8 |
| Devorador | 4,4 | 3,6 (com fome continua ×1,6) |
| Capanga grande | 4,0 | 3,5 |

Espreitador 6,0, Atirador 3,2, Capanga pequeno 5,0 e os vilões não mudam. **[proposta]** Dentro do mesmo tipo, cada um é até 6% mais lento ou mais rápido, para o bando se desfazer.

### Laser do Atirador

Os tempos não mudam: 72 quadros de aviso, com os últimos 22 travados.

1. **Carga.** Um brilho cresce nos olhos dele, com riscos entrando.
2. **Mira.** Um fio fino sai dos olhos e anda até o alvo, com um ponto onde encosta.
3. **Travou.** O fio para de seguir, engrossa e pisca, e duas linhas fecham em cima dele. É a hora de sair do lugar.
4. **Tiro.** Feixe grosso, miolo branco e borda vermelha, com a energia correndo por dentro.
5. **Impacto.** Estouro e brasas onde bateu.
6. **Rastro.** O feixe se rasga em pedaços e some em um quarto de segundo.

O feixe fica sempre de frente para a câmera e deixa um reflexo vermelho no chão. Sai do corpo e acaba onde o tiro bate.

### Avisos no chão

- **Borda igual à área de dano.** É a parte mais clara. Por fora dela, uma sombra fina a separa de qualquer piso.
- **Tempo.** O vermelho cresce do centro para a borda (ou da origem para o fim, na faixa). Encostou, o golpe caiu. No fim a borda clareia.
- **Faixa:** setas correndo para onde o golpe vai.
- **Alvo único:** quatro cantos que fecham em volta do alvo, e não uma cruz.
- Vermelho em todos. Golpe comum continua sem marcar o chão antes de cair.

### Comportamento

- **[dono]** Cada tipo com o seu. No máximo 3 comuns atacando juntos (4 e 5 nos graus altos), como hoje.
- **Antes de ver alguém [proposta]:** mutantes e capangas vagam devagar em volta do lugar, e um em cada três dorme parado. Vagar não chega a 1,6 m do ponto onde nasceu. Os vilões esperam parados.
- **Ao notar [proposta]:** quem dormia leva de 6 a 24 quadros para reagir, virado para a equipe. Hoje a sala inteira sai no mesmo quadro.

| Tipo | Chega | Espera a vez |
|---|---|---|
| Perseguidor | Abre em leque, para chegar por lados diferentes | Cerca: vai para o lado mais vazio em volta do alvo, com ameaças de bote |
| Investida | Reto | Toma distância e fica de frente, para ter espaço de correr |
| Brutamontes e Capanga grande | Reto e devagar | Não ronda: avança de placa erguida e fica entre a equipe e os frágeis |
| Capanga pequeno | Dá a volta até as costas do alvo, por no máximo 2,5 s, e depois vai reto | Vai para as costas do alvo |
| Espreitador | Ronda invisível | Depois do bote, foge na velocidade máxima e recomeça |
| Controlador e Atirador | Guardam distância | Atrás do tanque, se houver, como hoje |
| Suporte e Devorador | Como hoje | Como hoje |

Toda decisão usa só o relógio da partida, a posição de quem está na luta e a ordem em que nasceu. Nenhum sorteio novo.

## Caminhos considerados

1. **Refazer os andares no gerador, um por velocidade (escolhido).** O esqueleto e as peças já existem, e a passada sai da velocidade real.
2. **Só baixar os braços nos números atuais.** Resolve a queixa principal, mas deixa os passinhos de rato e o bando em sincronia.
3. **Brutamontes andando com a mão no chão, como gorila.** Testado e descartado: o braço dele tem 0,7 m e não alcança o chão sem o corpo sentar.
4. **Esticar o passo no jogo (stride warping).** A Epic avisa que passa do natural acima de 20%, e aqui a diferença é de 2 a 6 vezes.
5. **Animações prontas da internet.** Os corpos de muitas patas não têm nenhuma, e nada pode ser baixado nesta etapa.

Para o laser: uma luz de verdade no feixe foi descartada pelo peso no celular. O reflexo no chão faz o mesmo papel.

## Pronto quando

1. Braço no andar: até 20° em média em todos os corpos de dois pés.
2. Pé de apoio: desliza até 15% da velocidade, para a frente e rondando.
3. Animação no máximo 20% acelerada ou atrasada na velocidade máxima.
4. Dois iguais, lado a lado, com fases diferentes.
5. O laser começa no corpo do Atirador e acaba onde bate.
6. A borda do aviso é a área do golpe, nem mais nem menos.
7. Cada comportamento tem teste.
8. Tempo de quadro em luta cheia igual ao de antes.
9. Robô: mesmas partidas, antes e depois, com a mesma dificuldade e nenhuma travada.
10. Online: duas pontas com briga e somas iguais.

A sensação só o dono pode julgar.
