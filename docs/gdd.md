# GAS - Grupamento Anti-Supers: GDD

Dec 21, 2026 · @Kikuchi

## Visão geral

GAS é um action RPG roguelike em 3D isométrico, para PC e celular, em que você é um agente descartável do Grupamento Anti-Supers: investiga ameaças, sobrevive a elas e abre caminho para que um herói licenciado leve a glória. O objetivo de longo prazo é subir da equipe F até o Esquadrão Alpha (A), jogando com o número que escolheu.

**Pilares**

1. **Humano contra o impossível.** O agente luta com treino, armas e equipamento. O gás é o botão de pânico, raro e caro.
2. **Morrer faz parte.** Toda morte é substituída por um recruta novo, e a morte é um espetáculo (kill cam).
3. **Cada run é diferente.** O gás reage ao corpo do agente e sorteia poderes, e a loja da run muda o build.
4. **Brutal e engraçado ao mesmo tempo.** Gore cômico e agentes chibi caricatos diante de monstros e vilões realistas e sombrios.
5. **Solo ou em equipe.** Um agente jogável com aliados de IA, ou co-op de até 5 jogadores, local e online.

**Fora do escopo por enquanto:** monetização, modo competitivo, mapas gerados por usuários.

**Regra de tom do jogo (decidida):** o jogo não faz babysitting. Sem telas de confirmação do tipo “tem certeza?”, sem avisos, sem pop-ups explicativos e sem tutorial em texto longo. O jogador joga e descobre. Se uma situação tem consequência (o herói não pode ser chamado, por exemplo), o jogo mostra o resultado e segue.

## Mundo e lore

O governo controla toda a população de supers. Os heróis licenciados são celebridades, praticamente uma Liga da Justiça. Todo super sem licença é tratado como terrorista. Como há poucos heróis no mundo, o GAS existe para investigar e fazer o reconhecimento de campo, e só chama um herói quando o vilão foi achado e a situação exige. O herói pega o holofote e derrota o vilão.

Os agentes abrem mão da identidade, usam máscara de gás e passam a ser chamados pelo número e pelo grau da equipe. O trabalho é letal e todo agente é substituível.

| Equipe | Papel | Ameaça |
| --- | --- | --- |
| A | Equipe principal, lidera as missões mais perigosas | Máxima |
| B a E | Equipes intermediárias | Decrescente |
| F | Porta de entrada: toda run começa aqui, com o número que o jogador escolheu | Mínima |

Cada equipe tem 5 agentes, numerados de 1 a 5. O 1 é o líder (1A, 1B...). A letra é a equipe, de F até A, e o número é o papel fixo (decidido). Quando um agente morre, o recruta novo entra na equipe da run atual, no mesmo número. O agente sobe de F até A mantendo o número que escolheu.

## Loop da run e progressão até o 1A

Uma run é a escalada completa, feita de várias missões seguidas. Em cada missão o agente entra numa área, investiga, enfrenta ameaças menores, acha o vilão e chama o herói. A missão termina quando o herói derrota o vilão ou quando toda a equipe morre. Se um agente morre antes, o 5 pode levantá-lo; se não der, um recruta ocupa o número na missão seguinte.

1. O jogador recebe um recruta (ou assume o agente atual da equipe) e escolhe uma missão do seu grau.
2. Durante a missão, coleta recursos e dinheiro, faz compras no estilo roguelike e usa o gás em momentos extremos.
3. Ao achar o vilão, o 3 chama um herói licenciado, que é controlado pela IA e luta enquanto os agentes continuam em campo.
4. Se a equipe vence e cumpre a exigência do grau, ela sobe de grau (seção Subir de grau). Quando o agente morre, vem a kill cam e um recruta novo ocupa o lugar (decidido: no mesmo número e na equipe da run atual).

**Meta-progressão (proposta):** a escada de F até A é o fio condutor. O grau sobe por vilões derrotados, com exigência crescente a cada grau (seção Subir de grau), e a dificuldade das missões cresce junto. O jogo é “vencido” ao chegar ao Esquadrão Alpha. Decidido com você: a run é a escalada inteira, da equipe F até a morte (ou até chegar ao Esquadrão Alpha). Ao morrer, o agente perde o poder e o nível da run, mas dinheiro e equipamento ficam para o próximo recruta, junto com os heróis desbloqueados.

**Em aberto:** quantas missões por grau, quanto dinheiro e equipamento passa para o próximo recruta. Proposta inicial para testar no protótipo: parte do dinheiro (por exemplo, metade) e uma ou duas peças de equipamento escolhidas, para a morte não ser nem fácil demais nem punitiva demais. A run longa tem ponto de salvamento entre missões.

## Sistema do gás

Existe um único gás. Cada corpo reage de um jeito, e o poder que o agente ganha é temporário, sorteado e vem com consequências.

- **Tipo do corpo:** cada recruta tem um tipo (proposta: sorteado ao nascer o recruta). O tipo define o conjunto de poderes que o gás pode dar e os efeitos colaterais prováveis.
- **Poder sorteado:** a cada run, o gás libera um poder dentro do que o corpo permite. O mesmo agente pode ter poderes diferentes em runs diferentes.
- **Custo:** cada uso de gás consome de forma permanente (durante a run) uma parte da vida máxima, mostrada numa barra própria, e pode deixar o agente doente.
- **Raridade:** o gás é limitado. Os agentes treinam como humanos e só usam o gás em momentos extremos.

**Em aberto (balanceamento):** quantos usos por run, quanto de vida máxima cada uso custa, se o poder é sorteado a cada run ou a cada uso, se a perda de vida máxima vale só na run ou também entre runs, quais doenças existem e como a loja pode recarregar ou reduzir esse custo.

## Números, especializações e equipamentos

Além do gás, o agente se define pelo número que joga e pelo equipamento que compra. O número da equipe é a classe e é fixo ao papel: o 5 é sempre o médico, o 2 sempre o sniper, e assim por diante. Cada número tem mecânicas que só ele tem. Cada número (1 a 5) é desbloqueado ao longo do jogo e o jogador escolhe qual número vai jogar. O objetivo final é chegar ao Esquadrão Alpha (equipe A).

**Esquadrão Alpha (referência de personagens enviada por você). A coluna do meio é o papel fixo de cada número; o que cada um faz no jogo está na seção seguinte:**

| Posição | Papel | Visual de referência |
| --- | --- | --- |
| 1 | Líder | Binóculos no peito, postura de comando |
| 2 | Sniper | Rede de camuflagem (ghillie) e rifle com luneta |
| 3 | Comunicador | Rádio grande nas costas com antena e microfone no ombro |
| 4 | Fuzileiro | Rifle de assalto com mira |
| 5 | Médico | Maleta médica e tesoura no colete |

Os outros esquadrões (B a F) usam os mesmos números e a mesma lógica de kits. Todos têm capacete com o número, máscara de gás com lentes redondas, patch do grau (A) e a placa GAS no peito. Cada classe se reconhece pela silhueta (o objeto grande), não pelo detalhe, o que ajuda no celular.

- **Escolha do número (proposta):** o jogador escolhe o número que vai jogar entre os desbloqueados. O número define o papel, as mecânicas exclusivas e o estilo de jogo, e os aliados de IA assumem os outros números.
- **Especializações:** cada número tem cerca de 3 caminhos de habilidades, e o jogador escolhe em qual investir ao subir de nível. As habilidades exclusivas (como os reforços do 3) são compradas dentro desses caminhos. Exemplo: o 2 pode ir para furtividade ou para tiro a longa distância. O número de caminhos é aproximado, a confirmar.
- **Equipamentos e melhorias:** comprados na loja da run e entre runs. Cada apetrecho tem uma função e uma mecânica própria, não só mais dano.
- **Exemplos já citados por você:** ghillie que deixa invisível, câmera de visão noturna, mira laser, armas de choque.
- **Regra de design (proposta):** cada apetrecho muda como se joga (invisibilidade muda a abordagem, visão noturna muda a leitura do mapa). Se for só número maior, fica de fora.
- **Ponto de salvamento:** como a run é longa, o jogo salva entre missões e permite sair e voltar, sobretudo no celular. Ao morrer, o salvamento da run é apagado e só o que passa para o próximo recruta é mantido.

**Em aberto:** Decidido: o kit fica com o jogador. Ele joga com o número que quiser (entre os desbloqueados) e chega à elite com ele; a posição na hierarquia (como 2A ou 1A) é só status e dificuldade das missões, não muda o kit. Falta definir como cada número é desbloqueado e quantas especializações cada um tem no lançamento.

## Mecânicas exclusivas de cada número

O que separa os números são as mecânicas. Se uma coisa só um número faz, a equipe precisa dele, e isso vale também para o jogador e para os aliados de IA. Os itens abaixo são o que você descreveu; o que é ideia minha está marcado como proposta. Os cinco números são obrigatórios: toda equipe tem do 1 ao 5, e no co-op cada jogador escolhe um número e a IA preenche os que sobram. Armas: o 1, o 3 e o 5 têm armas básicas, como pistola; o 2 e o 4 têm as armas exclusivas descritas abaixo.

- **1, o líder:** coordena a equipe. Dá bônus aos outros e escolhe a formação do grupo (abaixo). Se o líder é controlado pela IA, a IA escolhe a formação; se é o jogador, ele escolhe e define como os aliados entram e andam.
- **2, o sniper:** campo de visão maior e tiro de longa distância. Só ele usa o rifle de precisão.
- **3, o comunicador:** reconhecimento do local e contato com a base. Só ele pode chamar o herói. Chamar reforços é uma habilidade que o 3 compra, não vem de base: uma vez por missão, manda um recruta para o lugar de um agente morto, e ao subir de nível o número de chamadas aumenta (decidido).
- **4, o fuzileiro:** só ele usa rifles de assalto, com mais dano a média distância.
- **5, o médico:** só ele cura, levanta aliados caídos e estabiliza.

**Habilidades de base (todos os números):** além dos caminhos de cada número, todos evoluem os mesmos atributos: mais dano, mais vida, mais velocidade de movimento e mais tolerância ao gás. Efeito da tolerância ao gás (proposta): reduz a perda de vida máxima a cada uso do gás. O poder sorteado pelo gás continua existindo em cima de tudo isso: muda a cada run, depende do tipo de corpo e não é comprado.

### Formações do líder

O líder escolhe uma formação para a equipe, como nos jogos de futebol (4-4-2, contra-ataque, ataque). Cada formação dá bônus diferentes enquanto o grupo a mantém. Exemplos que você deu (anotei “enquanto estiverem em formação”; confirmado por você):

| Formação | Como o grupo se posiciona | Bônus |
| --- | --- | --- |
| Em linha reta | Todos andando alinhados | Mais velocidade de movimento |
| Retranca | Grupo fechado, defensivo | O médico cura mais rápido |
| Em leque | Grupo aberto, cobrindo área | Mais campo de visão, pelo reconhecimento da área |

- **Proposta:** a formação só vale enquanto o grupo está junto e na posição; se a equipe se espalha ou o líder cai, o bônus some. Isso evita que a formação seja só um botão de bônus permanente.
- **Proposta:** mais formações (ataque, contra-ataque, emboscada) são desbloqueáveis (decidido por você); a loja melhorar as existentes é proposta minha.
- **Para testar no protótipo:** se escolher a formação no celular é rápido o bastante no meio da ação.
- **Em co-op:** um jogador no número 1 escolhe a formação; os outros jogadores seguem como querem, e os bônus valem para quem estiver na posição.

**Em aberto:** Decidido: todos os agentes do GAS são descartáveis, são só números. Quando um número morre, o 5 pode revivê-lo (levantá-lo) durante a missão. Se não der tempo, um recruta ocupa aquele número na missão seguinte. Tempo para levantar (decidido): o aliado caído pode ser levantado em até 60 segundos na primeira queda. A cada nova queda do mesmo agente, o tempo cai pela metade (60, 30, 15 e assim por diante). O tempo mínimo é 3 segundos (decidido). Item de emergência: o item que chama o herói sem o 3 existe no mundo do jogo, mas ainda não pode ser comprado e não será feito agora; preço e mecânica ficam para uma etapa futura. Se o 5 e o 3 morrerem juntos, nada muda: a missão segue até todo mundo morrer. Se o herói pode ser chamado, o jogador chama; se não pode, continua jogando sem ele. Sem tela de escolha e sem explicação (decidido).

### Jogando solo: a equipe é sua

Quem joga sozinho comanda os cinco agentes, não só um. Decidido por você: o jogador solo mexe nas builds da própria equipe e alterna entre quem controla durante o combate.

- **Trocar de agente (decidido):** a qualquer momento da missão, o jogador assume outro número que esteja de pé. Quem ele deixa passa para a IA.
- **Quando o controlado cai (proposta):** o controle passa sozinho para outro agente de pé. O 5 fica por último, para seguir livre e levantar os outros.
- **Builds da equipe (decidido):** cada número guarda o próprio corpo, poder, doença e melhorias entre missões. O que se compra na loja vale para quem está sendo controlado. O dinheiro é da equipe.
- **Quem não foi salvo:** perde a build e volta como recruta. Se a equipe inteira cai, só metade do dinheiro passa adiante.
- **Aliados previsíveis (decidido):** sem ordem, a IA fica no lugar da formação e atira dali. Ela não sai atrás de inimigo por conta própria.

Ordens para os aliados (proposta):

| Ordem | O que os aliados fazem |
| --- | --- |
| Focar | Todos atacam o inimigo marcado, até ele cair |
| Avançar | Saem da formação e vão até os inimigos |
| Recuar | Voltam para perto do jogador, com o grupo fechado |
| Defender | Seguram o lugar onde a ordem foi dada, mesmo se o jogador sair |

As ordens passam pela voz do 1: com ele no chão, ninguém obedece. Por isso as quatro ordens deixam de ser compradas no caminho Comando do 1, que passa a melhorar a obediência e a resposta dos aliados.

**Em aberto:** no co-op, falta definir se o jogador pode assumir um agente da IA.

## Caminhos de habilidade por número (rascunho)

Tudo aqui é proposta minha, a partir do que você descreveu para cada número. Cada número tem 3 caminhos; o jogador escolhe em qual investir ao subir de nível. As habilidades de base (dano, vida, velocidade, tolerância ao gás) ficam fora desta tabela.

**Como se escolhe (proposta, em teste no protótipo):**

- **Pontos:** todo recruta chega com 1 ponto. Cada missão vencida dá mais 1 a cada agente que voltou.
- **Onde:** no vestiário do clube. O jogador vira cada número e gasta o ponto dele na base do caminho. O jogador solo monta assim a equipe inteira.
- **Níveis:** cada caminho tem 3. Dá para concentrar os pontos ou misturar.
- **Perda:** quem não foi salvo perde os pontos e os caminhos, e o recruta recomeça com 1 ponto.

**Efeito de cada caminho no protótipo (proposta):** é uma primeira versão da tabela mais abaixo. O que depende do bunker (mapa, câmeras, armadilhas, chamada do herói) entra com a missão completa.

| Número | Caminho | Efeito no protótipo |
| --- | --- | --- |
| 1 | Formação | Bônus da formação maiores |
| 1 | Comando | Sob ordem, os aliados atiram mais e erram menos |
| 1 | Moral | Uma ordem ou um golpe pesado do 1 aumenta o dano da equipe por 5 s |
| 2 | Furtividade | Some depois de 2 s sem lutar, e o tiro escondido fere mais |
| 2 | Longo alcance | O tiro atravessa inimigos |
| 2 | Marcação | O alvo atingido sofre mais dano de todos por 5 s |
| 3 | Reconhecimento | Vê mais longe e mostra onde a próxima onda entra |
| 3 | Base | Suprimento de vida e balas para quem está perto |
| 3 | Interferência | Sobrecarga que paralisa um grupo de inimigos |
| 4 | Pressão | Os tiros deixam o inimigo lento |
| 4 | Dano | Granada em área, que também fere aliados |
| 4 | Linha de frente | Mais vida, e os inimigos preferem atacar o 4 |
| 5 | Cura | Cura maior e em área; no nível 3, cura doença |
| 5 | Reanimação | Levanta mais rápido e com mais vida |
| 5 | Química | O gás custa menos vida máxima a toda a equipe |

| Número | Caminho | O que faz |
| --- | --- | --- |
| 1 | Formação | Mais formações, bônus maiores, troca de formação mais rápida |
| 1 | Comando | Ordens diretas aos aliados de IA (focar alvo, avançar, recuar, defender) e aliados que obedecem melhor |
| 1 | Moral | Buffs de dano, resistência e tolerância ao gás para a equipe, com duração maior |
| 2 | Furtividade | Ghillie que deixa invisível por mais tempo, tiro silencioso que não alerta inimigos |
| 2 | Longo alcance | Campo de visão maior, tiro perfurante, mais dano por distância |
| 2 | Marcação | Marca alvos para os aliados acertarem mais, revela pontos fracos |
| 3 | Reconhecimento | Revela inimigos e armadilhas, mostra mais do mapa, acha pistas mais rápido |
| 3 | Base | Reforços (mais chamadas por missão), chamada do herói mais rápida, ressuprimento |
| 3 | Interferência | Corta a comunicação inimiga, distrai inimigos, invade câmeras e torres |
| 4 | Pressão | Rajada e supressão que atrasa e segura os inimigos |
| 4 | Dano | Munição especial, granadas, mais dano a média distância |
| 4 | Linha de frente | Cobertura, escudo, mais vida e provocação de inimigos |
| 5 | Cura | Cura em área, cura mais rápida, cura as doenças do gás |
| 5 | Reanimação | Levanta mais rápido, aliado levantado com mais vida, mais tempo para levantar |
| 5 | Química | Reduz o custo do gás dos aliados, antídotos, estimulantes temporários |

**Pontos de atenção:**

- O 1, o 3 e o 5 começam com arma básica (pistola). Decidido: cada um deles tem um caminho com tempero ofensivo, para dar para jogar solo. Proposta de como: o Moral do 1 inclui um golpe de comando, a Interferência do 3 inclui um drone de ataque ou sobrecarga elétrica, e a Química do 5 inclui uma granada de gás.
- Os caminhos do 5 mexem no sistema do gás (cura de doenças, custo do gás). Isso amarra o médico à ideia central do jogo.
- Os caminhos do 3 dependem de as mecânicas de reconhecimento, câmeras e torres existirem nas missões.

## Primeira missão: o bunker

A primeira missão da run é a invasão de um bunker, inspirada nos bunkers de Last Day on Earth. O foco é exploração.

**Decidido por você:**

- O mapa é estreito e longo, com cara de labirinto: vários corredores e várias salas espalhadas.
- Três andares, ligados por um elevador.
- Cada andar é um mapa grande, feito para explorar, com inimigos espalhados e escondidos entre as salas.
- Para descer, a equipe enfrenta um capanga do vilão e supera um bloqueio que o vilão deixou (ver estrutura dos andares).
- Há um quebra-cabeça para achar a senha.

**Estrutura dos andares na primeira missão (o vilão foge para baixo):**

| Andar | Objetivo | Chefe |
| --- | --- | --- |
| 1 | Deduzir a senha pelas pistas do ambiente e abrir o elevador | Capanga pequeno do vilão, que guarda a sala do elevador |
| 2 | O vilão destruiu o elevador atrás dele; a equipe acha outro jeito de descer (escada de serviço, duto ou elevador de carga). Contratempo sorteado na run | Capanga médio, mais ameaçador |
| 3 | Encurralar o vilão no fundo do bunker, com outro bloqueio sorteado, e chamar o herói | O vilão (luta final com o herói) |

- **Pistas da senha:** no ambiente, sem texto dizendo a senha: marcas na parede, um rádio, corpos. O jogador observa, junta e deduz, sem tela explicando.
- **Exploração:** salas fechadas com itens e dinheiro, atalhos que abrem para o elevador, inimigos escondidos em salas laterais.
- **Mapa no celular:** com mapa grande e labirinto, o jogador precisa de um minimapa que preenche conforme explora, senão se perde.
- **Câmera isométrica:** paredes altas escondem o que está atrás; as paredes entre a câmera e o agente ficam transparentes.
- **Desempenho:** só as salas próximas ficam ativas; o resto fica desligado.

**Estrutura dos andares (decidida):**

- **Montagem:** as salas são feitas à mão. A ordem e as ligações entre elas variam a cada run, guiadas por um esquema da missão que garante que o andar sempre dá para terminar (por exemplo, a senha nunca fica atrás de uma porta que só ela abre). O gerador mexe o mínimo possível; o desenho das salas é nosso.
- **Forma:** ramificado com atalhos. Há um caminho principal e ramos opcionais cheios de loot; atalhos escondidos abrem de volta para o elevador e o hub do andar, e o jogador sente que descobriu o bunker.
- **Senha por pistas no ambiente:** sem texto dizendo a senha. O jogador observa e deduz (marcas na parede, rádio, corpos). Poucas pistas, bem colocadas: pistas demais espalhadas perdem o significado.
- **Identidade dos andares:** o mesmo bunker degradando. Limpo e organizado no andar 1, inundado e quebrado no meio, tomado por carne e crescimento no fundo, o que combina com as referências dos monstros.
- **Contratempos (decidido):** o vilão age durante a missão. O vilão foge para baixo, sempre um andar à frente, e destrói o caminho atrás dele. Os chefes dos andares são capangas dele e, no fim, ele é encurralado. A cada run, cada andar sorteia um contratempo (corte de luz, alarme, gás vazando, porta trancada). Exemplo: corte de luz, com a equipe religando a energia. Isso também dá uso à visão noturna.

**Lista inicial de contratempos (proposta):** cada um é obra do vilão, aparece no mundo sem texto explicando (luz piscando, sirene, vapores, água no chão) e muda como o andar é jogado.

| Contratempo | O que acontece | Como se resolve | Quem ajuda |
| --- | --- | --- | --- |
| Corte de luz | O andar fica escuro, visão curta, inimigos aproveitam | Religar os geradores numa sala guardada | Visão noturna (equipamento), 3 revela salas |
| Alarme | Ondas de inimigos chegam até o alarme ser desligado | Desligar o painel ou sair da área | 3 (Interferência) desativa o painel |
| Gás tóxico | Trechos do mapa com veneno no ar que machuca quem entra (não é o gás dos poderes; a confirmar) | Fechar a válvula ou atravessar rápido | Tolerância ao gás reduz o dano, 5 (Química) dá antídoto |
| Porta trancada | A rota principal fecha | Achar o cartão com um inimigo, invadir o painel ou usar um atalho | 3 invade, 2 vê o outro lado |
| Alagamento | Corredores cheios de água, movimento lento e choque se a energia está ligada | Achar a bomba ou a válvula | Armas de choque viram arma e perigo ao mesmo tempo |
| Sala lacrada | Ao entrar, a sala fecha até a equipe vencer a onda | Vencer a onda | 1 (Formação), 4 (Pressão) |
| Torres e câmeras | Detectam a equipe e ativam o alarme | Destruir ou desativar antes de ser visto | 2 (Furtividade, Marcação), 3 (Interferência) |
| Desabamento | Um trecho do caminho cai | Achar a rota alternativa, que passa por salas novas | 3 (Reconhecimento) mostra a rota |

- **Sorteio (proposta):** 1 contratempo por andar nos andares 1 e 2, e 2 no andar 3. Combinações só nos andares fundos, para o início ser aprendível sem texto.
- **Regra:** nenhum contratempo pode bloquear a missão sem solução. Se o número que resolveria está morto, existe outra saída mais cara (um item, um atalho, mais inimigos).
- **Ligação com o resto:** os caminhos de habilidade (3 invade, 2 marca, 5 dá antídoto) passam a ter uso concreto, e os equipamentos (visão noturna, arma de choque) também.

**Em aberto:** como o 2, o 3 e os outros números ajudam no mapa (o 3 revela salas, o 2 enxerga mais longe).

## Módulos de equipe (proposta, ideia sua)

Inspirado no jogo em que um jogador vê a bomba e os outros têm o manual: cada número vê ou faz algo que os outros não conseguem, e a equipe precisa se comunicar para passar. Isso faz cada número ser importante além do combate.

| Módulo | O que cada número vê ou faz |
| --- | --- |
| Sala no escuro | Só o 3 enxerga (visão noturna, sensores). Ele guia os outros, que andam quase cegos, para chegar ao painel ou ao gerador. |
| Corredor de lasers | O 2 enxerga o padrão de longe e avisa o ritmo. O 1 mantém a equipe em fila. Quem anda sem ouvir o 2 dispara o alarme. |
| Cofre ou bomba | O 3 lê o painel e o diagrama; quem tem as mãos no painel (o 4) segue as instruções. O 1 controla o tempo. |
| Ferido crítico | Só o 5 lê os sinais vitais e sabe o que fazer. Os outros trazem os insumos que ele pedir. |
| Porta pesada | O 4 segura a porta ou o escudo enquanto os outros passam, na ordem que o 1 definir. |
| Atmosfera tóxica | O 5 lê a concentração do gás, o 3 mapeia a ventilação, o 2 enxerga a válvula. A equipe fecha na ordem certa. |

- **Regra de design:** cada módulo exige pelo menos dois números, e todo número tem papel central em pelo menos um módulo. Nenhum módulo é só um botão que um número aperta: a informação é que fica espalhada.
- **Sem texto explicando:** o módulo se ensina pelo ambiente, como o resto do jogo.
- **Comunicação:** no co-op, voz entre os jogadores (a definir se o jogo traz voz ou usa a do sistema) e marcadores rápidos no mapa (apontar, marcar, perigo). No celular, os marcadores são obrigatórios.
- **Com aliados de IA:** quando o número que sabe a parte é IA, ela faz a parte dela sozinha, mas mais devagar e com mais erro. Assim o módulo funciona solo, e jogar com humanos em cada número fica melhor.
- **Também vira equipamento:** cada número pode ter ferramentas que mudam o módulo (o 3 com sensor melhor, o 5 com scanner), ligando com a loja.
- **Em aberto:** quantos módulos existem no lançamento, se ficam fixos por andar ou sorteados, e a velocidade e o erro da IA em cada módulo. Decidido: no solo, a IA faz a parte dela sozinha enquanto o jogador cuida de outra coisa, como defender a equipe de inimigos. O módulo corre em paralelo com o combate, o que dá pressão sem virar um minijogo parado.

## Combate, controles e câmera

O jogo é um action RPG em tempo real com elementos táticos, visto de cima em câmera isométrica. Tudo abaixo é proposta minha, a ser validada num protótipo.

- **Controles no celular:** analogíco virtual para mover, botão de ataque, botão de habilidade/equipamento e botão de gás, com mira automática no alvo mais próximo.
- **Controles no PC e no controle:** teclado e mouse, ou gamepad, com os mesmos comandos.
- **Combate humano:** ataque corpo a corpo ou à distância conforme a arma, esquiva e uso de equipamento. O agente evolui de forma “humana”, com mais vida, precisão e técnica.
- **Parte tática:** os aliados de IA seguem a formação e as ordens do 1 (líder). Quando o jogador é o 1, ele dá as ordens (caminho Comando); quando não é, o líder de IA decide. O jogador não controla os outros diretamente.
- **Investigação:** antes da luta contra o vilão, a missão tem fases de reconhecimento (achar pistas, eliminar capangas, achar o esconderijo).

## Inimigos: papéis, mutação e mini-chefes

Cada mutante tem um papel e obriga a equipe a responder de um jeito diferente. O jogo é difícil porque os papéis se protegem, não porque os inimigos têm vida demais.

**Decidido pelo dono do projeto (22/12/2026):**

- Todo inimigo comum é desafiador pelo seu papel: atirador, controlador de grupo, tanque e outros.
- Mutantes podem sofrer uma mutação extra durante a missão, por exemplo ao tocar o gás de um agente.
- Quando um agente que usou gás cai e é levantado, o gás nele reseta e deixa uma pequena nuvem no lugar.
- A câmera pode parar por um instante e focar o monstro rugindo enquanto ele muda.
- Um tipo de mutante mata e devora os próprios aliados até virar mini-chefe.
- Os mini-chefes são difíceis no estilo Dark Souls.

Os números e detalhes abaixo são propostas, a testar em cubos.

### Papéis

| Papel | O que faz | O que exige da equipe | Como se vence | Entrada |
| --- | --- | --- | --- | --- |
| Perseguidor | Corre até o alvo, golpe de perto e bote | Não ficar parado | Combo, ou esquiva e contra-ataque | Já existe |
| Investida | Dispara em linha reta | Sair da linha na hora certa | Esquivar e bater enquanto ele se recupera, ou fazê-lo acertar outro mutante | Já existe |
| Tanque | Lento, protege quem está atrás e bloqueia tiros pela frente | Dividir a atenção dele | Um agente atrai, outro bate pelo lado ou por trás | Já existe como bruto; falta o bloqueio |
| Atirador | Mantém distância, mira com linha visível e atira forte; muda de lugar depois de atirar | Usar cobertura | Quebrar a linha de visão e avançar, ou tiro do 2 | Primeira run |
| Controlador de grupo | Fraco de dano; prende, puxa ou deixa lento quem está junto | Espalhar a equipe e soltar o preso | Matar primeiro; acertá-lo solta o preso | Primeira run |
| Suporte | Levanta mutantes caídos e protege os vivos | Trocar de alvo no meio da luta | Interromper o ritual com qualquer golpe pesado | Depois |
| Espreitador | Espera escondido e ataca o agente mais isolado | Andar junto e olhar os cantos | O 3 revela, o 2 enxerga antes | Depois |
| Devorador | Come os próprios aliados e cresce | Decidir quem morre primeiro | Ver Devorador, abaixo | Primeira run, como mini-chefe |

Os cinco primeiros são os 4 a 5 tipos de monstro previstos na primeira run.

**Regras de grupo:**

- **Mistura:** todo grupo tem pelo menos dois papéis que se cobrem, como tanque na frente de atirador. Grupos de 4 a 7, em vez de hordas grandes.
- **Aprender antes de misturar:** cada papel aparece primeiro sozinho ou com perseguidores.
- **Dificuldade por grau:** graus altos trazem combinações piores e mais mutações. A vida dos inimigos quase não sobe.
- **Ataques por vez:** no máximo 2 golpes comuns ao mesmo tempo em cada agente. Tiro e controle contam nesse limite.
- **Leitura:** cada papel tem silhueta própria. Golpe comum avisa pela pose; golpe grande marca o chão.
- **Fogo amigo entre mutantes:** a investida e o golpe do tanque ferem outros mutantes.

**Em teste no protótipo (proposta):**

- **Proteção:** controlador e atirador se escondem atrás do tanque.
- **Preso vira alvo:** os mutantes preferem atacar quem está preso. O preso não anda nem esquiva, mas ainda atira e pode se soltar acertando o controlador.
- **Soltar é decisão do jogador:** a IA não socorre um preso sozinha. O jogador manda focar o controlador ou assume outro agente.
- **Reforço pelas costas:** quando metade do grupo cai, uma marca no chão avisa e uma segunda leva entra pelo lado oposto.

### Mutação pelo gás

O gás que dá poder ao agente também fortalece o mutante, então salvar alguém tem um custo.

1. Um agente que usou gás na missão cai.
2. O 5 o levanta. O poder ativo e a doença acabam; a vida máxima gasta não volta.
3. Sai do corpo uma nuvem roxa de 2 m de raio, que dura 8 segundos.
4. Cada mutante que pisa nela tem 50% de chance de mudar, uma vez por nuvem.
5. Ele para, ruge e se deforma por 1,2 segundo, recebendo 50% mais dano. Um golpe pesado cancela a mutação.
6. Se terminar, ele fica mais forte até morrer.

| Papel | Mutação | O que muda na luta |
| --- | --- | --- |
| Perseguidor | Frenético | Mais rápido, e o golpe vira sequência de três |
| Investida | Ricochete | Bate na parede e investe de novo |
| Tanque | Casca fechada | Bloqueia também pelos lados; só as costas ficam abertas |
| Atirador | Olho duplo | Dois tiros seguidos, o segundo atrasado |
| Controlador de grupo | Raízes | Prende dois agentes ao mesmo tempo |

- **Limites:** uma mutação por mutante e no máximo dois mutados vivos por sala.
- **Sem perseguir a nuvem:** os mutantes não vão até ela de propósito. A equipe pode puxar a luta para longe.
- **Foco da câmera:** 0,8 segundo, com o jogo inteiro parado, para ninguém apanhar sem ver. Só na primeira mutação de cada sala; nas outras, bastam o rugido e o brilho roxo. No co-op online o jogo não para, só o som e o brilho avisam.
- **Sem texto:** nenhum aviso explica a regra. O rugido e a cor roxa ensinam.
- **Gás tóxico dos contratempos:** é veneno simples e não causa mutação.

### Devorador

O Devorador começa como um mutante comum e vira mini-chefe se a equipe deixar.

1. **Fome:** quando há um mutante ferido por perto, ele larga a equipe e ataca o próprio grupo. Só aparece em grupos com pelo menos três outros mutantes.
2. **Refeição:** leva 3 segundos para devorar cada um. Um golpe pesado interrompe.
3. **Crescimento:** cada refeição cura, aumenta o corpo e dá um traço do papel comido. Comeu um atirador, cospe de longe; comeu um tanque, ganha bloqueio na frente.
4. **Mini-chefe:** com três refeições, a câmera foca o rugido e ele vira mini-chefe.

A equipe escolhe: gastar tudo nele cedo, matar os outros antes que ele coma, ou deixá-lo crescer pela recompensa maior. Aparece no máximo um por andar.

**Em teste no protótipo (proposta):**

- **Entrada:** na última onda da missão, no lugar de outro inimigo.
- **Presa:** qualquer mutante com menos de 90% da vida. Matar a presa durante a refeição também deixa o Devorador sem nada.
- **Traços:** perseguidor dá velocidade; investida dá a investida; tanque dá a placa; atirador dá um cuspe em área; controlador faz o acerto deixar lento.
- **Recompensa:** ele guarda o dobro do dinheiro de cada presa e solta mais 60 se cair como mini-chefe.

### Mini-chefes

O mini-chefe vence quem aperta botão sem olhar e perde para quem aprende o ritmo dele.

- **Aviso justo:** todo golpe tem sinal legível. Do começo do sinal ao fim do golpe passam no mínimo 0,34 segundo; os golpes fortes levam 0,8 ou mais.
- **Ritmo que engana:** pelo menos um golpe atrasado e uma sequência com final variável, para punir a esquiva no susto.
- **Janela de punição:** todo golpe forte termina em pelo menos 0,5 segundo de abertura.
- **Postura:** golpes pesados e pelas costas enchem uma barra de postura. Cheia, ele cai de joelhos por 3 segundos.
- **Pune descuido:** avança em quem recarrega, cura ou levanta um aliado na frente dele.
- **Segunda fase:** com metade da vida, muda o conjunto de golpes, não só a velocidade.
- **Duração:** 60 a 90 segundos de luta. Se passar disso, tira-se vida dele.
- **Golpe mortal:** o mais forte derruba com um acerto quem está com menos de 60% da vida.

| Mini-chefe | Onde | O que ele cobra |
| --- | --- | --- |
| Capanga pequeno | Fim do andar 1 | Esquiva no tempo certo e uso de cobertura |
| Capanga médio | Fim do andar 2 | Equipe espalhada; mistura tanque e controle de grupo |
| Devorador crescido | Qualquer andar, se a equipe deixar | Escolha de alvo durante a luta anterior |

### O que veio da pesquisa

| Referência | O que o GAS aproveita | Fonte |
| --- | --- | --- |
| Jogos de ação corpo a corpo | Todo ataque tem sinal, golpes fortes têm sinal mais claro, e só o grupo próximo ataca, sem ser ao mesmo tempo | [Game Developer](https://gamedeveloper.com/design/enemy-design-and-enemy-ai-for-melee-combat-systems) |
| Death of a Wish | Cada inimigo pune um hábito; golpe que pune jogo passivo tem preparação e recuperação longas | [Game Developer](https://www.gamedeveloper.com/design/enemy-design-in-death-of-a-wish) |
| Dark Souls 3 | Cinco fases do ataque; sinal mais golpe duram ao menos 340 ms | [Game Developer](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3) |
| Resident Evil (remake) | Zumbi não queimado volta mais forte: resolver agora ou pagar depois | A conferir |
| Borderlands 2 | O Goliath ataca os aliados e sobe de nível a cada morte | A conferir |
| Dead Space | O Infector transforma corpos em inimigos e vira o alvo urgente | A conferir |

“A conferir” quer dizer que só o resumo da busca foi lido, porque a página não abriu.

**Em aberto:**

- Se os poderes de gás dos agentes que deixam rastro ou névoa também causam mutação. Proposta: não, para usar o gás não ser sempre um erro.
- Se o gás do cenário (canos, cápsulas quebradas) também causa mutação.
- Se o reset do gás também sorteia outro poder. Proposta: não.
- A recompensa por matar mutados e o Devorador crescido.

## Heróis licenciados e luta final

Os heróis licenciados são celebridades e funcionam como progressão: o jogador os desbloqueia ao longo do jogo e escolhe qual chamar quando acha o vilão. Só o 3 (comunicador) pode fazer a chamada.

- Na luta final, o herói chamado é controlado pela IA (decidido, no lugar da ideia antiga de o jogador assumir o herói), com poderes fortes e fixos, ao contrário do gás aleatório. O jogador continua com o próprio agente.
- Cada herói muda a luta contra o chefe, com um estilo de jogo próprio.
- No co-op, todos os jogadores seguem com seus agentes durante a luta, e o herói é da IA.
- O herói “pega o holofote”: a cena final mostra o herói como estrela, enquanto o agente fica nos bastidores.

**Em aberto:** quantos heróis existem, como cada um é desbloqueado e se a escolha do herói depende do tipo de vilão.

## Co-op local e online

O jogo suporta de 1 a 5 jogadores. Os slots vagos da equipe são preenchidos por agentes de IA.

- **Arquitetura (decisão minha):** um jogador hospeda a partida e os outros entram por código de sala. A IA dos aliados e o combate rodam no host. Sem servidor dedicado. A conexão pela internet precisa de um serviço de retransmissão (relay), e a escolha e o custo dele estão na aba Produção e ferramentas.
- **Co-op local:** no PC, vários controles na mesma tela; em celulares, na mesma rede Wi-Fi (a definir). Um celular sozinho não comporta vários jogadores com toque. Usa a mesma base de código do online.
- **Para isso funcionar:** a lógica do jogo (combate, IA, regras do gás) fica separada da parte visual desde o início. Adicionar multiplayer depois, em cima de um jogo solo pronto, custa muito mais.
- **Limite aceito:** se o host cair, a partida cai, e a proteção contra trapaça é fraca. Num co-op entre amigos isso é aceitável.

## Direção de arte, tom e kill cam

**Estilo:** 3D em câmera isométrica: agentes chibi e cartunescos, contra monstros e vilões realistas e sombrios. Cores vibrantes ficam para efeitos, interface e heróis. Referências de tom citadas: Super Meat Boy, Castle Crashers e Happy Tree Friends.

**Contraste central:** os agentes do GAS usam só preto, chibi, com máscara de gás, num visual imponente e sombrio, parecido com o Darth Vader. Monstros e vilões são realistas, grotescos e muito maiores, em tons terrosos, e o ambiente do bunker é degradado. O agente pequeno e preto diante do grotesco gigante cria o humor e deixa o agente fácil de achar na tela.

- **Agentes:** (referência enviada: cinco chibis pretos com capacete numerado, máscara de gás de lentes grandes e redondas, patch do grau e placa GAS) silhueta forte, cabeça grande (chibi), detalhes na máscara e no equipamento. A identificação é o número e o grau pintados no uniforme (1A, 5F), já que ninguém tem rosto.
- **Supers e vilões:** dois grupos, com referências enviadas por você. Monstros: grotescos, sem rosto humano, criaturas altas e magras de ossos à mostra, com muitos membros, ou massas de carne com bocas e rostos. Vilões: mais humanizados, pessoas com rosto expressivo e roupas surradas e rasgadas, com partes do corpo deformadas (braço gigante, tentáculos, bocas na carne); um deles usa máscara com mangueiras. A paleta das referências é terrosa (roxo, oliva e bege) e bem menos vibrante que o resto do jogo. Decidido: monstros e vilões ficam realistas e sombrios, em contraste com os agentes chibi. A ideia que o jogo passa é que os agentes são formiguinhas diante do que enfrentam. Escala (proposta): monstros e vilões bem maiores que os agentes.
- **Heróis licenciados:** cara de celebridade, brilhantes e exagerados.

**Gore e kill cam:** o gore é explicitamente cômico. Quando o agente é surpreendido ou chega ao fim da vida, entra uma kill cam (inspirada nas animações de morte de Among Us) em que ele morre de formas diferentes e engraçadas, com as entranhas à mostra, conforme quem o matou. Cada tipo de inimigo que mata tem a sua kill cam; na primeira versão, uma ou duas.

**Padrões de qualidade (decidido):** todo personagem, animação, efeito, kill cam e tela segue as regras e passa pelo portão de qualidade da aba “Qualidade e referências”, com checagens medidas e referências de jogos parecidos.

**Em aberto:** conferir a regra de classificação etária de cada loja antes de publicar (o gore já está decidido, com opção de reduzir).

## Motor, arquitetura e pipeline de assets

**Motor: Godot 4.8 (motor, decisão minha; versão, decisão sua).** Cenas, scripts e configurações são arquivos de texto, o que permite que a IA escreva e corrija o projeto inteiro sem depender do editor. O jogo pode rodar sem interface para testes automáticos, importa modelos 3D no formato GLB e exporta para PC e Android no lançamento; iOS fica para depois, pois costuma exigir um Mac e conta de desenvolvedor da Apple. O Unity foi descartado porque exige muito mais trabalho manual no editor.

**Arquitetura:**

- A lógica (combate, IA, gás, loja) fica separada da apresentação, para o multiplayer e para os testes.
- Dados do jogo (poderes, inimigos, itens, missões) ficam em arquivos de dados, não no código, para balancear sem reprogramar.
- Os poderes do gás são módulos independentes, para sortear e combinar.

**Pipeline de personagens com Tripo3D:** o Tripo3D gera modelos 3D, não sprites, por isso o jogo é 3D. Fluxo proposto: gerar o modelo, exportar em GLB, importar no Godot e aplicar esqueleto e animações. O estilo chibi com poucos detalhes de textura facilita a geração e mantém o jogo leve no celular. Origem dos assets (decidido): primeiro os assets prontos do Kenney, depois o Tripo3D, depois o Blender para ajustes (detalhes e licenças na aba Produção e ferramentas). O código roda no computador do dono do projeto, e as chaves de API ficam só em variável de ambiente.

**A verificar no protótipo:** quais das 10 animações do jogo o Tripo3D cobre (a API faz rigging e até 5 animações por lote, ver aba Produção e ferramentas) e quanto precisa ser feito à mão. As animações de kill cam são o ponto mais trabalhoso.

## Escopo por etapas e pontos em aberto

1. **Protótipo:** um agente-cubo, uma sala, combate básico, um inimigo. Valida a câmera, os controles e os 60 quadros por segundo no celular. O personagem real do Tripo3D e o pipeline de assets vêm logo depois (ordem completa e portas na aba Produção e ferramentas).
2. **Solo jogável:** o bunker de 3 andares com gás sorteado, barra de vida máxima, loja, aliados de IA, herói na luta final e a primeira kill cam.
3. **Escada de equipes:** progressão de F a A, recrutas, várias missões e vários heróis.
4. **Co-op local.**
5. **Co-op online.**
6. **Acabamento:** áudio, kill cams extras, equilíbrio e publicação nas lojas.

**Pontos em aberto:**

- Os requisitos de cada grau acima do D, como cada número é desbloqueado.
- Números do gás: usos por run, custo na vida máxima, doenças possíveis.
- Quantidade de heróis e a forma de desbloqueá-los. Já definidos: Shark, Quickstep e o Meteoro (este bloqueado até mais para frente). O comportamento de cada um está na seção Comportamento dos heróis.
- Gore decidido: entranhas à mostra, o que provavelmente leva a classificação 17+ nas lojas. Decidido: haverá uma opção nas configurações para reduzir o gore (cortar as entranhas, manter o tom cômico), e a arte e as kill cams já nascem com as duas versões. Falta conferir a regra de classificação etária de cada loja antes de publicar.
- Quais animações o Tripo3D cobre e quanto fica à mão (teste no primeiro personagem real).
- Nome e identidade visual do jogo e do logo.

Também em aberto, vindos das decisões mais recentes:

- Equilíbrio: velocidade e erro da IA nos módulos de equipe, quanto dinheiro e equipamento passa para a próxima run.
- Módulos de equipe: quantos existem e se ficam fixos ou sorteados em cada andar.
- Hierarquia: a letra é a equipe e o número é o papel (decidido). Decidido: o recruta que substitui um agente morto entra na equipe da run atual, no mesmo número (F se a run está na F, C se está na C). É quase um respawn do agente do jogador, porque os agentes não têm identidade e ele quase não sente diferença.
- Gases: confirmar que o gás tóxico dos contratempos é veneno simples, e o efeito da tolerância ao gás.
- Voz: chat de voz próprio ou o do sistema, no co-op e nos módulos.
- Celular de teste e orçamento de desempenho (números na aba Qualidade e referências, ainda em branco).

## Primeiros heróis da União Terra (decidido)

Os heróis licenciados formam a **União Terra**. Todos são celebridades. Os três primeiros, com imagem de referência enviada pelo dono do projeto (a imagem fica como referência para o Tripo3D):

- **Shark:** tem poderes de tubarão. Na referência: traje azul com barbatanas, capuz de tubarão de boca aberta emoldurando o rosto, ombreiras douradas e cinto com âncora.
- **Meteoro:** quase um Superman, mas orbita a Terra e desce como um meteoro. Na referência: corpo enorme e musculoso, afro, traje laranja, roxo e dourado, estrela no peito com um cometa.
- **Quickstep:** velocista. Na referência: traje preto com listras verde-limão e ciano, óculos-visor, tênis esportivos, pose de joinha.

**Estilo:** altos, proporção realista estilizada e cores saturadas, bem maiores que os agentes chibi pretos. Isso reforça a ideia dos agentes como formiguinhas e faz a chegada do herói ser o momento de maior cor da missão.

**Pontos a resolver com a aba Qualidade:**

- Decidido: o gás dos poderes é roxo, e o verde-limão do Quickstep fica livre. O traje do Meteoro também tem roxo, então o roxo do gás precisa ser distinguível dele e testado.
- Cada herói precisa de silhueta própria vista de cima (capuz com barbatanas, corpo largo com cometa, corpo fino em movimento), para ser reconhecido no isométrico.
- Cada herói serve a uma leitura da missão pelo jogador de quem chama (decidido): o Shark é mais eficiente na água; o Quickstep rende mais quando há reféns, mas também combate; o Meteoro é um nível acima, bloqueado no início e desbloqueável mais para frente, com a descrição de que ele resolve tudo. O Meteoro é uma piada: ele cai como meteoro e mata todo mundo, o vilão e os jogadores, e a run termina. Todos os heróis são controlados pela IA. Os detalhes do Shark e do Quickstep estão na seção abaixo.

## Fogo amigo (decidido)

O GAS tem fogo amigo, no estilo Helldivers: ligado em tudo, com o laser de mira mostrando a intenção de quem atira. Vale para o jogador, a IA aliada e o co-op. Detalhes de dano e o que a IA faz para não atingir o jogador ficam para o protótipo.

## Subir de grau (decidido)

A equipe sobe de grau por vilões derrotados, e a exigência cresce de forma exponencial a cada grau.

- **F para E:** terminar uma missão.
- **E para D:** terminar uma missão sem nenhuma baixa na equipe, mais outros requisitos a definir.
- **Graus seguintes:** requisitos cada vez mais difíceis, a pensar depois.

A ideia é que cada grau peça mais que o anterior, então chegar ao Alpha exige uma run muito bem jogada.

## Comportamento dos heróis (decidido)

Todos os heróis são controlados pela IA. Cada um tem papéis circunstanciais: age conforme o que a cena oferece.

**Shark**

- Onde há água, ele pula na água o tempo todo, some e reaparece mais ou menos a cada 2 segundos, saltando de um lado para o outro como um golfinho, atacando e causando dano ao monstro a cada salto.
- Depois de alguns ataques, ou quando acumula alguma coisa, ele gruda no vilão e o deixa atordoado por um tempo, como se estivesse mordendo.
- Fora da água, ele ataca só de vez em quando.

**Quickstep**

- Prioriza sempre o resgate de civis. Sem civis, resgata os jogadores.
- Quando um jogador está prestes a tomar um golpe, corre até ele, tira o jogador de lá e o puxa para fora do perigo. Nesse momento a câmera trava e a imagem fica em preto e branco. Depois entra em recarga de 10 segundos.
- Também combate quando não há ninguém para salvar.

**Meteoro**

- Bloqueado no início. A piada é que ele resolve tudo: cai como meteoro e mata o vilão e os jogadores, e a run acaba.

**A definir:** como o jogador percebe que o salto do Shark é um ataque (o aviso e o dano precisam ser legíveis nas regras da aba Qualidade). Valores iniciais (decididos, a ajustar no protótipo): o Shark morde o vilão a cada 5 saltos e o atordoa por 4 segundos, sem poder atordoá-lo de novo nos 15 segundos seguintes; o Quickstep recarrega em 10 segundos.

## Meta: a primeira run de 30 minutos (proposta)

A primeira run completa é a missão F para E: o bunker de 3 andares, de ponta a ponta, mais a luta final com o herói. Alvo de duração: 30 minutos ou mais, jogando solo com a IA nos outros números.

**O que precisa existir:**

- **Agentes:** os 5 números jogáveis ou controlados pela IA, cada um com a pistola ou arma exclusiva e uma habilidade que o torna útil. Sem caminhos de habilidade ainda: só o básico (dano, vida, velocidade, tolerância ao gás).
- **Gás:** o sistema completo (barra de vida máxima, doença, poder sorteado por tipo de corpo) com cerca de 8 poderes e 3 tipos de corpo.
- **Bunker:** 3 andares com cerca de 10 salas feitas à mão por andar, com ordem e ligações sorteadas, elevador, senha por pistas do ambiente e a identidade que degrada (limpo, alagado, carne).
- **Inimigos:** 4 a 5 tipos de monstro, 3 capangas (um por andar) e o vilão.
- **Contratempos:** pelo menos 4 dos 8 (corte de luz, alarme, porta trancada, alagamento).
- **Módulos de equipe:** 2 a 3 (sala no escuro, ferido crítico, porta pesada), com a IA fazendo a parte dos números ausentes.
- **Heróis:** Shark e Quickstep. O alagamento do andar 2 serve de palco para o Shark. Meteoro fica bloqueado.
- **Kill cams:** 3 a 5, mais o gore com a opção de reduzir.
- **Mortes e retorno:** reviver, recruta no lugar e o que fica de uma run para a outra (dinheiro e equipamento), mais uma loja com poucos itens.
- **Controles:** PC e Android, mira automática no celular, e as regras de leitura da aba Qualidade (inclusive o teste dos agentes pretos no andar 3).

**Escopo (decidido pelo dono do projeto): nada sai do jogo. A lista acima é o mínimo que a primeira run precisa ter, e o que antes eu chamei de «fora» continua no jogo, entrando depois, sem pressa:** co-op, subida de grau além de E, Meteoro, caminhos de habilidade e mais de uma missão. A qualidade do que existe vem antes de acrescentar o próximo item. A ordem de construção fica na aba Produção e ferramentas, na seção de primeiros passos.

**Ordem:** segue as portas da aba de produção. O protótipo de combate com cubos precisa ser divertido antes de qualquer arte real. Se o combate não segurar 10 minutos, nada acima salva os 30.

## Imagens de referência (onde estão os arquivos)

Todas as descrições de personagens deste documento vêm de imagens geradas pelo dono do projeto. As imagens ficam como arquivos na pasta `references/` do projeto, e este texto descreve cada uma, mas o arquivo manda:

- Agentes 1 a 5 (chibi, pretos, máscara de gás): `references/agentes_1_a_5_chibi.png`
- Vilões e capangas (humanos deformados pelo gás): `references/viloes_humanos_mutados.png`
- Monstros comuns: `references/monstros_criaturas.png`
- Heróis da União Terra (Shark, Meteoro, Quickstep): `references/herois_uniao_terra.png`

A tabela completa, as regras de uso pela IA e o uso com o Tripo estão na aba Produção e ferramentas, na seção Imagens de referência (arquivos do projeto).
