# Decisões entre as lutas e as duas telas novas

Aprovado pelo dono em 25/12/2026: "Pode. Gostei das mudanças do que está simples. Pode fazer também."
O que ele viu: as duas telas (`docs/mecanicas/selecao.png`, `inventario.png`, `telas.md`) e as quatro mudanças abaixo.

**Por quê:** a luta já é funda; entre uma luta e outra não há decisão, e quase todo prêmio é um número maior. "Agente
descartável" e "herói rouba a glória" estão no texto e passam a ser regra.

**Fica de fora agora** (está em `docs/mecanicas/README.md`, o dono não pediu ainda): água com choque, gás com fogo, último
serviço do caído, interfone do capanga, tecla E de fábrica, apagão que desliga laser, alavanca na senha, nome da formação,
recarga no tempo certo, segunda tragada.

**Escolhas minhas, porque dependiam do dono e ele não falou:** o vilão continua no fim de toda missão; a missão continua
acabando quando ele cai; equipe toda morta continua voltando no mesmo grau. Nada disso muda.

## A peça comum: papel na bancada

Toda escolha nova é uma folha de papel presa com fita na bancada (`PaperScreen`): 2 a 4 folhas lado a lado, título, figura,
uma linha do que muda, e o carimbo bate na escolhida. Referência do carimbo: Papers, Please. O jogo para; no online a escolha
viaja como a da loja (`ShopCode`), e só quem é dono da escolha decide.

## 1. Gás

**Reação do corpo.** Caiu o capanga dos andares 1 e 2: cada pessoa, uma de cada vez, escolhe 1 de 3 mudanças para o poder
do agente que controla. O poder não muda. A mudança fica até o agente morrer. Cada poder tem 2 próprias, e há 3 gerais; a
oferta traz as próprias que faltam e completa com as gerais. Uma reação muda o que o poder faz, nunca só um número.

| Vale para | Reação | O que faz |
|---|---|---|
| todos | Arroto | quando o poder acaba, sai uma onda que derruba quem está em volta, aliado também |
| todos | Contágio | ao inalar, o aliado de pé mais perto (até 5 m) ganha o mesmo poder pela metade do tempo, de graça |
| todos | Vício | cada mutante morto a até 6 m com o poder ativo dá mais 1 segundo, até dobrar |
| Descarga | Corrente | o raio salta do primeiro para mais dois |
| Descarga | Para-raios | quem bate no agente leva um raio de volta |
| Arrasto | Amontoado | quem é puxado sai atordoado |
| Arrasto | Escudo de gente | tiro inimigo acerta quem foi puxado, não o agente |
| Sangria | Transfusão | o aliado mais ferido por perto recebe a mesma vida |
| Sangria | Gula | com a vida cheia, o que sobra devolve vida máxima que o gás levou, até 5% por uso |
| Névoa | Sósia | fica uma nuvem no lugar, e os inimigos atacam a nuvem |
| Névoa | Facada | o primeiro golpe saindo da névoa atordoa o alvo |
| Pulso | Eco | cada onda se repete no mesmo lugar meio segundo depois |
| Pulso | Rebatida | a onda devolve os tiros inimigos |
| Casca | Espinhos | quem bate de perto leva o dano que a casca segurou |
| Casca | Encontrão | esquivar com a casca derruba quem está no caminho |
| Rastro | Pavio | tiro ou granada acende o rastro inteiro, que explode |
| Rastro | Escorregão | mutante que corre pisando no rastro cai |
| Vulto | Ceifa | atravessar um inimigo renova a esquiva e marca; o próximo golpe nele derruba |
| Vulto | Atrás de você | esquivar perto de um inimigo termina nas costas dele |

Se um efeito da tabela não couber no motor do jogo, troca-se por outro da mesma ideia e isso se diz no relatório.

**É uma ordem.** Tecla G (controle: Marcar segurado + Gás). Com o 1 de pé, manda inalar o aliado para quem o jogador aponta;
sem mira, o mais perto. Quem paga a vida máxima é ele. Quem está caído, sem uso ou com o poder ativo não obedece (som de
recusa). O 1 aponta e o aliado obedece. Aliado controlado por outra pessoa também obedece.

**Névoa.** A atenção dos inimigos cai para 0,05 enquanto dura, no jogo de verdade, com a equipe junto.

## 2. Mortes: formulário de baixa

Na volta à base, um papel por morto da missão, com o número, as missões que serviu e do que morreu. Um dos três:

- **RECRUTA:** quem entra no lugar começa com 1 nível no caminho em que o morto era melhor. Morto sem nível: +1 ponto.
- **PENSÃO:** $30 mais $15 por missão servida, no máximo $120.
- **MEMORIAL:** nome e plaqueta no quadro. Na próxima missão, o primeiro agente que cair levanta sozinho, uma vez só. Dois
  mortos no Memorial não dão duas vezes.

Equipe inteira morta: um papel só para os cinco; o recruta é o do número do jogador, a pensão é a metade da soma e o
Memorial guarda os cinco. Fechar o jogo não perde o papel: ele espera na base. O quadro do Memorial mostra, ao chegar perto,
as últimas fichas: `4F, 3 missões. Comido.` Morte por número é guardada (as plaquetas da seleção usam).

## 3. Missão

**Três contratos.** Sair da base abre três papéis para a missão do grau. Cada um junta um serviço com um risco; os três
serviços aparecem sempre, com riscos diferentes. Voltar fecha sem escolher, e os três continuam os mesmos até a próxima
missão. O vilão está no fim de todos.

| Serviço | O que é | Prêmio |
|---|---|---|
| Caçada | derrubar o vilão, nada mais | $30 |
| Testemunha | há uma testemunha num canto do andar 2; soltar, levar viva ao elevador | $60 e 1 treino para cada um |
| Tonel | há um tonel de gás no andar 2; carregar até o elevador; quem carrega anda devagar e não luta | $40 e 1 uso de gás para cada um, na hora |

| Risco | O que muda | Paga |
|---|---|---|
| Rotina | nada | x1 |
| Casa cheia | os grupos de mutantes vêm um degrau mais fortes | x1,5 |
| Sem luz | o andar 1 começa apagado | x1,3 |
| Sem convênio | limpar sala e elevador curam a metade | x1,4 |

O prêmio do serviço só vem com a missão vencida. Perder a testemunha ou deixar o tonel não perde a missão.

**Luz na porta.** A porta de uma sala ainda fechada mostra o prêmio de lá: dinheiro, cura ou gás, por um símbolo e pela cor
(cinza claro, azul gelo, roxo). Limpar a sala entrega: $25 mais $10 por andar; cura de 40 para todos; 1 uso de gás para quem
tem menos. Gás aparece só em sala fora do caminho principal. Vermelho continua sendo porta trancada.

## 4. O herói e a glória

Se o último golpe no vilão foi da equipe, o herói se ofende e aparece um papel com duas folhas:

- **ASSINAR:** foi ele. Bônus do herói (Shark $60, Quickstep $50, Meteoro $90) e a tela diz que ele salvou o dia.
- **A VERDADE:** foi a equipe. Multa de $40 (leva o que houver, se faltar). Cada sobrevivente ganha 1 ponto de caminho, a
  tela mostra a equipe, e esse herói não atende na próxima missão.

Se o último golpe foi do herói, nada muda. Se os outros heróis estiverem trancados pelo grau, sempre sobra um que atende.

## 5. As duas telas

Como em `docs/mecanicas/telas.md`, caminhos A e A. Seleção depois de "Jogar" e no armário; inventário na tecla I.
Falta desenhar e entra agora: 20:9 com toque, 4:3, e a vaga de canto de quem aperta START com o jogo andando.
