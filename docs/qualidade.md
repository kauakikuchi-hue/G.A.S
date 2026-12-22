# Padrões de qualidade: animação, efeitos, câmera, interface e gore

Esta aba vale para tudo que a IA gerar ou montar no jogo. Ela existe porque a IA não consegue julgar sozinha o que é excelente. Por isso cada regra aqui vem com uma checagem que dá para medir (contagem de frames, captura de tela em zoom real, teste de silhueta) e com referências de jogos e estudos parecidos. Onde a regra é decisão minha, está marcada como **proposta**, para testar no protótipo. Os números de tempo e de orçamento só viram regra depois de testados num celular de verdade.

## Como a IA usa esta aba

1. Antes de criar qualquer personagem, animação, efeito ou tela, ler a seção da área e a lista de checagem dela.
2. Depois de criar, gravar um clipe curto ou capturar uma imagem no zoom real do jogo e passar pela checagem. Quem aprova é o dono do projeto, a partir do clipe e da checagem.
3. Se uma regra aqui briga com o GDD, vale o GDD, e a IA avisa na hora.
4. Nada entra no jogo sem passar pela checagem da sua área. Efeito bonito em captura parada e feio em movimento conta como reprovado.

## Princípio central: legibilidade primeiro

O guia de VFX do League of Legends coloca a mesma ordem para todo efeito: gameplay, valor (claro e escuro), cor, forma e tempo. A importância de cada elemento se controla por tamanho, forma, tempo, valor, saturação e opacidade, e o efeito que mais importa para o jogo recebe o maior contraste. Fonte: [guia de VFX do LoL](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/) e [PDF público](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf). O Hades segue a mesma linha: a leitura do inimigo depende de pose, tempo e silhueta, e não de detalhe pequeno ([análise da direção de arte](https://geekchamp.com/the-art-of-hades-showcases-the-talent-that-went-into-this-beautifully-vibrant-game/)).

Aviso real: até o Hades recebe crítica de legibilidade. Há uma [review no OpenCritic](https://opencritic.com/kyotofu/review/10181/hades) que aponta esse problema, e um post chamado [Hades II Has a Legibility Problem](https://nex-3.com/tag/hades). Quem tem a melhor referência do gênero também erra nisso, então a checagem de legibilidade é obrigatória para o GAS.

### Risco específico do GAS: agente preto em bunker escuro

Os agentes são todos pretos e os monstros e vilões usam paleta terrosa e escura, num bunker que degrada andar por andar. Preto sobre fundo escuro some, ainda mais com o corte de luz. Propostas para testar:

- Contorno fino e claro nos agentes (cor da equipe, ou branco quente), mais grosso que o dos inimigos.
- Luz de borda (rim light) sempre ligada nos agentes, mesmo no escuro.
- Patch do grau e número no capacete com cor viva, o único ponto de cor forte do agente.
- Chão claro ou com marca de cor sob o agente do jogador (anel ou sombra colorida), para achar o personagem em meio à multidão.
- Teste obrigatório: captura do andar 3 (o mais escuro) com 5 agentes e 6 inimigos em cena, no zoom real. Se não der para apontar cada agente em dois segundos, reprova.

Referência de apoio: [legibilidade de personagens em Team Fortress 2 e Overwatch](https://medium.com/@xavierck/character-readability-in-team-fortress-2-and-overwatch-68c41d454465) (silhueta, paleta e manchas de cor) e [Guacamelee](https://gamedeveloper.com/art/creating-terrifying-memorable-2d-monsters) (silhuetas e cores distintas por inimigo, visual que combina com o ataque, poucos tipos de inimigo de uma vez).

## Game feel e impacto de golpe

Um estudo com 16 jogos de ação (a partir de comentários da Steam) apontou três coisas que mais pesam na sensação de impacto: hit stop, coerência de som e controle de câmera. Faltar cuidado em qualquer uma delas ficou ligado a avaliação ruim. É correlação, com amostra pequena, mas bate com o que os praticantes dizem. Fonte: [Lin et al., What Features Influence Impact Feel?](https://faculty.washington.edu/zkwen/articles/lin22features.pdf). Os 19 itens do estudo servem de lista de checagem: efeito de ataque, efeito pós-golpe, efeito de câmera, hit stop, câmera lenta, efeito no ponto de impacto, controle de câmera, flash de cor, troca de animação, som da arma, som do personagem, coerência de som, diferença entre golpe leve e pesado e interface.

| Elemento | Regra | Checagem | Referência |
| --- | --- | --- | --- |
| Hit stop | Congelar atacante e alvo por um instante no contato. Golpe leve curto, golpe pesado mais longo. Faixa inicial (proposta), a 60 quadros por segundo: golpe leve de 2 a 4 quadros (33 a 67 ms) e pesado de 6 a 10 (100 a 167 ms). Acima de 20 quadros parece bug. | Medir em frames. Golpe pesado dura mais que o leve. Nenhum hit stop faz o jogo parecer lento. | [Godot 4 hit stop e screen shake](https://dev.to/saltmire/godot-4-screen-shake-and-hit-stop-in-one-script-11eh); o estudo cita Guilty Gear Xrd com 7 frames no golpe leve e cerca de 10 no pesado |
| Tremor de câmera | Curto, direcional, assenta rápido. Duração de 0,1 a 0,3 s. Elevar o trauma ao quadrado faz golpe fraco quase não mexer e golpe forte chutar forte. | O tremor nunca atrapalha a leitura do inimigo nem a mira no celular. Existe opção para reduzir. | [itch.io: juice com efeitos simples](https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects), mesmo post do dev.to acima |
| Flash no alvo | O alvo muda de aparência por um instante quando leva dano, para o acerto ser claro na hora. | Todo inimigo pisca no frame do acerto. Cor do flash igual para todo dano do jogador. | lista de práticas de [juice de combate corpo a corpo](https://uk.linkedin.com/in/nadiia-h) |
| Reação do alvo | A reação segue direção e força do golpe e o peso do alvo. Monstro enorme reage menos que um capanga. | Três intensidades de reação por inimigo: leve, média, pesada. | prática citada nos posts de juice (hit reactions) |
| Efeito no ponto de contato | Faíscas, poeira ou sangue nascem onde o golpe encosta e combinam com a superfície. | Capturar o frame do acerto e achar o efeito no ponto de contato. | prática citada nos posts de juice (impact VFX) |
| Câmera dedicada | Os três beat ’em ups mais bem avaliados do estudo usavam controle de câmera dedicado; os dois pior avaliados só seguiam o personagem. | A câmera reage a golpe forte, a kill cam e à luta final, e volta ao normal. | [Lin et al.](https://faculty.washington.edu/zkwen/articles/lin22features.pdf) |
| Vibração | No celular e no controle, vibração curta que acompanha peso e hora do golpe. | Opção para desligar. | prática citada nos posts de juice (haptics) |

**Limite do juice:** efeito demais esconde a regra do jogo. Uma pesquisa sobre game feel nota que tela cheia de partículas balançando dificulta aprender o que tem importância mecânica ([arXiv 2011.09201](https://ar5iv.arxiv.org/html/2011.09201)). Regra do GAS: o efeito que informa (golpe do jogador, dano recebido, aviso de ataque inimigo) sempre se sobrepõe ao efeito que enfeita.

## Animação

### Princípios e o que muda em jogo

Os 12 princípios (esticar e achatar, antecipação, encenação, pose a pose, continuidade e sobreposição, entrada e saída suaves, arcos, ação secundária, tempo, exagero, desenho sólido e apelo) valem para 3D. Fonte: [Thomas e Johnston resumidos](https://www.taylorfrancis.com/books/9781315105871/chapters/10.1201/b22299-3) e [os princípios em jogos](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games) (Jonathan Cooper, Game Anim).

O ponto de atrito, segundo Cooper: em jogo, designers pedem o mínimo de antecipação e animadores pedem o máximo; e uma continuidade longa demais antes de devolver o controle deixa o personagem sem resposta. Resolver assim (proposta): o jogador pode cancelar a continuidade com um novo comando, e a antecipação do jogador é curta, enquanto a do inimigo é longa e legível. A mesma linha aparece em [Adding Weight to Your Game Design: Anticipation](https://gamedeveloper.com/design/adding-weight-to-your-game-design-part-2-anticipation): a antecipação aparece mais nos ataques inimigos, e é nela que o jogador decide o que fazer.

| Princípio | Regra no GAS | Checagem |
| --- | --- | --- |
| Antecipação | Agente: curta (poucos frames), para responder ao toque. Inimigo comum: leitura clara, mais longa. Chefe: longa e exagerada, com pose que mude a silhueta. | Pausar no frame de antecipação do inimigo e saber qual ataque vem, só pela silhueta. |
| Continuidade | A arma ou o corpo seguem o movimento e assentam. O jogador pode cancelar a recuperação com esquiva ou novo ataque. | O personagem nunca fica preso depois do golpe sem poder agir (exceto golpe pesado, de propósito). |
| Tempo e peso | Quanto mais lento o movimento, mais frames. Golpe pesado tem antecipação e recuperação maiores. | Cada ataque tem tabela de frames: antecipação, ativo, recuperação. |
| Esticar e achatar | Mais forte em monstros e vilões (corpo mole, carne) e leve nos agentes. Aqui o exagero é parte do humor. | Em 3D realista o modelo não deforma muito; a pose e a silhueta imitam o efeito. |
| Ação secundária | Equipamento, antena do 3, mangueiras da máscara, tecido rasgado dos vilões se movem atrasados e assentam. | Parar o personagem de repente e ver as partes soltas continuarem e voltarem. |
| Exagero | Morte, golpe forte e reação de susto ficam acima do real. Gore cômico pede exagero maior que o gore sério. | Comparar com a seção de gore. |
| Apelo | Cada agente precisa ser reconhecido pela silhueta do objeto grande (rádio do 3, ghillie do 2). | Teste de silhueta em preto sólido: dá para dizer qual é qual? |

### Locomoção e erros comuns

- **Pé deslizando:** é o erro mais comum quando se reaproveita animação em outro corpo (retargeting). A Epic descreve que ocorre quando pernas e postura entre origem e destino são muito diferentes, e a correção é prender o pé no chão enquanto não deve se mover ([doc da Epic](https://dev.epicgames.com/documentation/en-us/unreal-engine/fix-foot-sliding-with-ik-retargeter-in-unreal-engine)). A Unity registra o mesmo problema ([issue tracker](https://issuetracker.unity3d.com/issues/feet-slide-and-misalign-when-playing-retargeted-animations)). Regra: a velocidade da animação é amarrada à velocidade real de movimento do agente; teste correndo em círculo, parando e arrancando, com o chão quadriculado.
- **Proporção chibi atrapalha retargeting:** cabeça grande e perna curta fogem do esqueleto humano padrão. Proposta: testar a animação pronta (Mixamo ou similar) num agente chibi antes de gerar os cinco, e preparar animações próprias para correr, atacar e cair.
- **Animações obrigatórias por agente (proposta):** parado, andar, correr, esquiva, ataque corpo a corpo, ataque à distância, levar dano leve e pesado, cair, ser levantado, morrer. Mais as da classe: o 5 curando, o 3 chamando o herói, o 1 dando ordem.
- **Aliados de IA:** as animações de módulo (hackear, ler painel, estabilizar ferido) precisam ser claras de longe, porque o jogador vê o aliado fazendo a parte dele.
- **Rig vindo do Tripo3D:** o rigging e a animação automáticos precisam de teste antes de virar pipeline (ponto já em aberto no GDD). Critério de aprovação: o esqueleto dobra sem estourar a malha nos ombros, joelhos e pescoço, nos 10 movimentos acima.

## Efeitos visuais (VFX)

Regras de forma, cor, valor e tempo, tiradas dos guias de VFX do [League of Legends](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/), do [VFX Apprentice](https://www.vfxapprentice.com/blog/five-artistic-principles-gaming-vfx), da [Creative Assembly](https://creative-assembly.com/node/4446) e da análise de [God of War Ragnarök e Halo Infinite](https://gamedeveloper.com/design/vfx-as-game-design-tools-the-ludology-of-vfx-in-god-of-war-ragnarok-and-halo-infinite).

| Regra | Como aplicar no GAS | Checagem |
| --- | --- | --- |
| Gameplay primeiro | Todo efeito informa algo: dano, perigo, cura, reação do gás, alvo marcado. Efeito só de enfeite fica baixo e discreto. | Para cada efeito, escrever em uma frase o que ele diz ao jogador. Sem frase, corta. |
| Hierarquia por importância | Primário: alto contraste, silhueta clara, opacidade alta, movimento forte. Secundário: menor, mais transparente, borda suave. | Fotografar a tela em zoom real: o olho vai para o efeito primário primeiro? |
| Evitar 0% e 100% de valor | O LoL recomenda fugir de preto e branco puros, que se confundem com o cenário e a interface. | Conferir o histograma da captura: nada útil em preto ou branco total. |
| Escala com a importância | Golpe comum pequeno, habilidade da classe média, gole de gás e luta com herói grandes e saturados. | Três níveis (comum, forte, clímax) com tamanho e brilho crescentes. |
| Forma comunica função | Pontiagudo e afiado indica dano; redondo indica escudo, cura e proteção ([pixune](https://pixune.com/?p=71742)). | Mostrar o contorno do efeito em preto sólido: dá para saber se é dano ou cura? |
| Cor com significado fixo | Um código de cores único (decidido: o gás é roxo): vermelho é perigo inimigo, roxo é gás dos poderes, azul-gelo é cura e tecnologia, amarelo-quente é dano do jogador. A cor nunca muda de papel. Atenção: o traje do Meteoro tem roxo, então o roxo do gás precisa ser distinguível dele (mais saturado, translúcido, com brilho) e testado na luta final. | Tabela de cores no projeto; todo efeito novo cita qual cor usa. |
| Telegrafar ataque | O aviso de ataque inimigo aparece em cor que contrasta com o chão e dura o suficiente. Famílias de ataque (pressão leve, punhão pesado, área, armadilha de mobilidade) têm formas próprias e consistentes. | Testar no zoom real, com minions, efeitos e interface na tela, como recomenda a [auditoria de telegraph](https://gamineai.com/blog/enemy-telegraph-shape-language-top-down-boss-fights-fast-visual-consistency-audit-2026). |
| Estilo coerente | O VFX segue o estilo do jogo: formas grandes e simples, bordas duras, poucas camadas ([como o VFX Apprentice descreve](https://www.vfxapprentice.com/blog/creating-vfx-style-guides-for-games)). Para o impacto de quadrinhos, formas simples, traço e padrão ([caso HAWKED](https://gamedeveloper.com/art/how-to-create-comic-book-style-vfx-for-games-like-in-hawked)). | Um efeito de cada tipo ao lado da arte final antes de aprovar o resto. |
| Ligado ao andar | O mesmo efeito muda de tom conforme o andar do bunker (limpo, inundado, tomado por carne). | Mesma cena em três andares com o mesmo efeito: ainda lê bem? |

**Falhas já conhecidas (cuidado):** efeito lindo em captura e confuso em movimento; partícula de baixa qualidade, que denuncia o jogo ([Wayline](https://www.wayline.io/blog/making-combat-feel-impactful)); camadas de transparência que enchem a tela e derrubam o desempenho no celular (ver a seção de desempenho).

## Estilo de renderização: cartoon e contorno

- **Sombreamento em faixas (cel shading):** em Godot é barato. Um relato no fórum diz que o sombreamento em rampa é essencialmente grátis ([Godot Forums](https://godotforums.org/d/29160-anime-shader-in-godot-4-0-wip)). Há shaders prontos, como o [Complete Cel Shader](https://godotshaders.com/shader/complete-cel-shader-for-godot-4/) (várias luzes, contorno, normal map). Um comentário nessa página relata materiais cinza no celular, então a regra é testar o shader escolhido no aparelho alvo antes de montar o jogo em cima dele.
- **Contorno:** há dois caminhos. Malha duplicada com normais invertidas dá contorno consistente em cada modelo; pós-processamento por profundidade e normais poupa desempenho ([resumo no foro3d](https://foro3d.com/en/2026/january/creating-toon-visual-styles-in-godot-engine.html)). O pós-processamento oficial (CompositorEffect) roda no RenderingDevice, então exige Forward+ ou Mobile e afeta só câmera 3D ([post no fórum](https://forum.godotengine.org/t/free-halftone-paper-finish-and-mesh-outline-shaders-for-godot-4-mit-compatibility-2d-and-3d-web-demo/145189)). Proposta: malha invertida nos personagens (contorno mais grosso nos agentes, mais fino nos inimigos) e decidir o pós-processamento do cenário depois do teste no celular.
- **Cuidado com o visual barato:** a equipe do Blender Studio nota que cel shading direto na geometria 3D pode parecer barato e expor que é 3D; eles geram normais simplificadas para limpar as sombras ([blog do Blender Studio](https://studio.blender.org/blog/cartoon-character-shading-with-geometry-nodes)). Regra: as sombras do agente chibi seguem formas grandes e simples, sem manchas pequenas.
- **Dois mundos de estilo:** agentes chibi cartunescos e monstros realistas e escuros vivem na mesma cena. Proposta: mesma iluminação e mesmo contorno para unir os dois, e o grotesco ganha textura e detalhe, sem ficar à parte do cenário. Teste: captura com um agente ao lado de um monstro e do cenário; se parecem três jogos diferentes, reprova.
- **Escolher o renderizador cedo:** Mobile e Compatibility mudam o que os shaders e o pós-processamento podem fazer. Decidir no protótipo, com o celular de teste, antes de produzir os shaders finais.

## Câmera isométrica e leitura da cena

- **Câmera orbitando e muitos inimigos exigem leitura quase instantânea** ([diretor de arte de Arkheron](https://creativebloq.com/features/arkherons-art-director-explains-why-making-a-beautiful-game-is-sometimes-about-knowing-what-to-leave-out)). No GAS a câmera é fixa, o que ajuda, mas a escala varia muito (agentes minúsculos, monstros gigantes). Regra (proposta): o enquadramento mostra o monstro grande inteiro sem tirar o agente de vista; no corpo a corpo com o chefe a câmera afasta suavemente.
- **Separar inimigos e objetos interativos do fundo** por forma, contorno, paleta ou material ([Maintaining visual clarity](https://www.safaribooksonline.com/library/view/practical-game-design/9781787121799/70f58e7c-c175-4440-9fbd-699d3929eb16.xhtml)). Objeto interativo (painel, válvula, cofre) brilha ou pulsa de leve, com cor própria que o resto do cenário não usa.
- **Redução de confusão:** esconder o que não ajuda na interface ([How to reduce visual confusion](https://gamedeveloper.com/design/how-to-reduce-visual-confusion-in-your-game)).
- **Parede entre câmera e agente** fica transparente (já no GDD). Checagem: percorrer o andar inteiro e anotar cada ponto onde algo importante fica escondido.
- **Legibilidade de dificuldade:** o chefe precisa parecer justo. Regra de Death’s Gambit (GDC): legibilidade é o que faz a luta parecer justa ([Designing for Difficulty: Readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs)).

## Personagens (modelos do Tripo3D)

- **Proporção:** chibi tem cabeça de um terço a metade da altura ([Adobe, o que é chibi](https://www.adobe.com/uk/products/firefly/discover/chibi.html)). Para personagem de jogo mobile que ainda precisa de poses e roupas legíveis, a faixa de 2,5 a 3 cabeças aparece em [guia da pixune](https://pixune.com/blog/chibi-art-style/). Proposta para os agentes: cerca de 2,5 cabeças, para sobrar corpo para o equipamento (rádio, rifle, maleta) e a animação de perna e braço.
- **Consistência:** a mesma proporção em todo agente e toda animação. Mudar a proporção entre cenas faz o personagem parecer errado ([Unity](https://unity.com/blog/design-recognizable-video-game-characters)). Fixar um modelo de referência (a imagem do Esquadrão Alpha) e comparar cada modelo novo sobre ela.
- **Roteiro de geração no Tripo:** o próprio Tripo recomenda definir proporção, membros, roupa e paleta antes, gerar uma imagem de referência limpa, refinar e só depois converter, revisando de vários ângulos ([Tripo: chibi 3D](https://www.tripo3d.ai/blog/how-to-create-chibi-style-3d-characters)). Checar também pescoço e ombro, espessura da mão e separação entre cabelo, membros e roupa.
- **Modelos de monstros e vilões:** escala bem maior que a do agente; muitos membros e partes deformadas custam vértices e rig. Cada monstro tem um “ponto de leitura” no ataque (um braço enorme, uma boca) que a animação exagera.
- **Teste de silhueta:** em preto sólido, a 100 pixels de altura, cada agente e cada tipo de inimigo se distingue dos outros.

## Gore cômico e kill cam

Referências para acertar o tom (nenhuma copiada, só aprendizado):

- Gore funciona como entretenimento quando é tão exagerado que perde o chão da realidade e não parece cruel ([Sumo Digital, gore para jogos rápidos](https://www.sumo-digital.com/?p=96626)). Mortal Kombat X mira violência de quadrinho e desenho, e a equipe quer que o jogador se encolha e depois ria ([Engadget](https://engadget.com/2015/04/14/mortal-kombat-x-the-comedy-of-violence)).
- Gore morno decepciona. Um jogador na Steam reclama de um jogo cartunesco com sangue neon e osso aparecendo, que parece “seguro e meio provocador” ([discussão do Friends vs Friends](https://steamcommunity.com/app/1785150/discussions/0/3812907489630540925)). Outro comentarista na mesma discussão lembra que Happy Tree Friends vive de choque, o que mostra que ponto de partida e público definem o nível certo.
- Variedade vende a morte: em Killing Floor quase nenhuma morte se repete, por causa da variedade de animação e de sistemas de sangue ([PC Gamer](https://pcgamer.com/the-dark-art-of-creating-gorgeous-death-animations)). Em Doom, as mortes e as glory kills carregam a personalidade do jogo, com alto custo de produção.
- Contraste de cor ajuda: Nidhogg 2 junta personagens feios e gore cômico a fundos muito trabalhados ([PC Gamer](https://pcgamer.com/nidhogg-2-is-one-of-the-years-best-looking-games)); o sangue com cor fora do comum (rosa) ajuda a manter o tom leve. Proposta: o sangue e as entranhas dos agentes usam uma cor e um brilho que combinam com o tom cômico, e o grotesco dos monstros segue a paleta terrosa.
- Gore também diz algo da história e do mundo ([Game Developer](https://gamedeveloper.com/design/effective-ways-to-use-gore-in-your-game)).

**Regras do GAS (proposta):**

1. A kill cam tem três tempos: surpresa (antecipação), a ação em si, e a reação cômica (o resto do corpo, o capacete rolando). A duração total fica curta para não quebrar o ritmo da run, e o jogador pode pular com um toque.
2. Cada tipo de inimigo que mata tem sua morte, e uma morte nunca se repete em sequência.
3. O gore reduzido (opção das configurações) mantém o tempo, a pose e o humor, e só troca as entranhas por um efeito de desenho (estrelas, fumaça, confete escuro). Os dois modos passam pelo mesmo teste de leitura.
4. O agente é anônimo. A graça vem da fisicalidade (o capacete, a placa, a postura), nunca de rosto. Sem close em sofrimento de um rosto.

## Áudio

- **Camadas no impacto:** um ataque agudo no começo, um corpo mais pesado e uma cauda curta dão caráter ao golpe (lista de práticas de juice, post de som). O [Splice](https://splice.com/blog/design-weapon-sound-video-games/) divide o som de arma em mecânica, graves, detalhe próximo, detalhe distante e cauda.
- **Coerência entre som e imagem:** atraso entre o visual e o áudio faz o golpe parecer artificial, e música monótona e poucos efeitos geram reclamação ([Lin et al.](https://faculty.washington.edu/zkwen/articles/lin22features.pdf)). Checagem: o som sai no mesmo frame do hit stop.
- **Prioridade de mixagem:** dano recebido e acerto do jogador têm a prioridade mais alta, a parte expressiva do som a mais baixa em combate, e a morte de um inimigo pode abaixar a mixagem inteira por um instante ([protótipo de mixagem para mobile](https://gamedeveloper.com/audio/sound-of-mobile-shooter-games)). Limitar vozes simultâneas, porque cada som ativo custa CPU ([Splice, mixagem dinâmica](https://splice.com/blog/dynamic-game-audio-mix/)).
- **Humor também no som:** a morte cômica tem som próprio (som de desenho misturado ao de carne), e o 3 no rádio fala em código curto, sem diálogo longo. Sem narração explicativa, de acordo com a regra de tom.
- **Música em estados:** menu, exploração, combate e luta final, com transição suave. Cada andar do bunker tem som de ambiente próprio (zumbido, água, carne).

## Interface e controles no celular

- A Epic recomenda projetar o HUD desde o zero para o celular, com poucos toques simultâneos, analógico dinâmico que aparece onde o dedo toca, botões principais ao alcance do polegar e interface simples ([Epic: projetando para mobile](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite)).
- Zona do polegar: segurando com uma mão, a zona confortável é pequena; num levantamento citado, 67% usavam o polegar direito e 33% o esquerdo ([Game Developer](https://gamedeveloper.com/design/how-to-design-for-thumbs-in-the-era-of-huge-screens)). Regra: layout espelhável para canhotos e posição dos botões ajustável.
- Áreas seguras: conteúdo importante fora de cantos arredondados e recortes, mas o jogo ocupa a tela toda ([Apple](https://developer.apple.com/videos/play/meet-with-apple/243)).
- **Botões do GAS:** módulo, formar, chamar herói, gás, equipamento, esquiva e ataque disputam o polegar. Proposta: no máximo quatro botões fixos na tela (ataque, esquiva, habilidade, gás); o resto vira gesto, botão contextual (aparece perto do objeto) ou roda rápida. Conferir se o líder consegue trocar de formação no meio da luta (já está como ponto de teste).
- Sem texto explicando (regra de tom). A interface ensina pelo que se vê: ícone, cor, animação, som.
- **Voz e marcadores** de equipe nos módulos precisam funcionar com uma mão só (apontar, marcar, perigo).

## Desempenho e orçamento

A Godot descreve em seus documentos que objetos transparentes são desenhados de trás para frente e que a transparência come a capacidade de preenchimento de pixels; que menos materiais diferentes deixam a renderização mais rápida; que ler texturas gasta energia, um problema no celular; e que GPUs de celular sofrem com uma tela cheia de trabalho concentrado ([otimização 3D](https://docs.godotengine.org/en/4.8/tutorials/performance/optimizing_3d_performance.html), [otimização de GPU](https://docs.godotengine.org/en/stable/tutorials/optimization/gpu_optimization.html)). Consequências para o GAS:

- Partículas grandes e sobrepostas (gás, sangue, fumaça) são o maior risco de queda de quadros. Regra: poucas partículas grandes, bem desenhadas, em vez de muitas pequenas empilhadas; limite de partículas por efeito e por cena, medido no celular.
- Reutilizar materiais e shaders: os cinco agentes compartilham o mesmo shader e a mesma rampa de sombra, mudando só a textura.
- Os números de orçamento (polígonos por personagem, partículas, chamadas de desenho, memória de áudio) ficam em branco até o protótipo medir o celular de teste. A IA mede com o profiler da Godot e registra o resultado aqui.
- Efeitos têm três níveis de qualidade nas configurações (alto, médio, baixo), e o gore reduzido também alivia o custo.
- Fazer a checagem com cinco agentes, muitos inimigos, gás e uma kill cam ao mesmo tempo, que é o pior caso do jogo.

## Portão de qualidade (checklist por tipo de entrega)

Cada entrega passa por todos os itens da sua linha antes de entrar no jogo. Quem aprova é o dono do projeto, olhando o clipe e a lista. Reprovou em qualquer item, volta.

| Entrega | Itens obrigatórios |
| --- | --- |
| Personagem | Silhueta em preto sólido distingue de todos os outros; proporção igual à referência; esqueleto dobra sem estourar a malha nas 10 animações; contorno e luz de borda visíveis no andar mais escuro; materiais e shader reaproveitados. |
| Animação | Tabela de frames (antecipação, ativo, recuperação); sem pé deslizando em correr, parar e virar; cancelável onde o jogador espera; ação secundária nas partes soltas; leitura pausando no frame de antecipação. |
| Golpe e impacto | Hit stop medido; tremor de câmera sob o limite; flash no alvo; efeito no ponto de contato; som no mesmo frame; três intensidades de reação. |
| Efeito (VFX) | Uma frase do que ele informa; cor da tabela; forma coerente com a função; hierarquia primário e secundário; sem preto ou branco puro; limite de partículas respeitado no celular. |
| Inimigo e chefe | Telegraph legível no zoom real com a tela cheia; ataque identificável só pela silhueta; escala e enquadramento da câmera testados; reação ao dano proporcional ao peso. |
| Kill cam | Três tempos; pode pular; a versão de gore reduzido tem o mesmo tempo e humor; sem repetir morte seguida; som próprio. |
| Tela e interface | Máximo de botões fixos respeitado; tudo na zona do polegar; áreas seguras; nenhum texto explicativo; layout espelhável. |
| Cena de andar | Contratempo lê sem texto; objeto interativo se destaca; agente achado em dois segundos no pior caso; desempenho aceitável no celular de teste. |

## Processo para chegar à excelência (proposta)

1. **Quadro de referência por área:** antes de produzir, o dono do projeto e a IA reunem dois ou três jogos de referência por área (golpe, animação, efeitos, gore, interface) e anotam o que cada um faz bem e o que não vamos copiar. As referências desta aba são o ponto de partida.
2. **Fatia vertical primeiro:** um agente, um inimigo e uma sala, com polimento completo (hit stop, efeitos, som, kill cam) antes de produzir em massa. Se o golpe não está bom aqui, não estará bom no resto. Isso vem depois do protótipo de cubos e do primeiro personagem real, na ordem da aba Produção e ferramentas.
3. **Clipe e checagem em cada entrega:** a IA entrega um clipe curto no zoom real e a linha do portão de qualidade preenchida. O dono do projeto aprova ou aponta o item que falhou, e a IA corrige só aquele ponto.
4. **Teste no aparelho:** todo ciclo de polimento roda no celular de teste, nunca só no editor.
5. **Registro de ajustes:** cada número ajustado (hit stop, tremor, tempo de antecipação) vai para um arquivo de dados com a data e o motivo, para balancear sem mexer no código (já está no GDD).
6. **Menos, melhor:** o estudo de game feel e a prática de VFX concordam que mais efeito não é mais qualidade. Quando duas coisas competem pela atenção, uma sai.

## Quadro de referência: jogos escolhidos (decidido)

Cada jogo entra por um motivo. Abaixo, o que levar para o GAS, o aviso que a pesquisa trouxe e as fontes. A IA consulta esta lista antes de criar algo da área correspondente. Nenhum jogo é copiado: o que se leva é o princípio.

| Jogo | Área | O que levar para o GAS | Aviso da pesquisa | Fontes |
| --- | --- | --- | --- | --- |
| Helldivers (o primeiro, isométrico) | Escala, co-op, humor com morte | Soldados pequenos contra ameaças enormes. O fogo amigo fica sempre ligado e vira fonte de risadas. As armas mostram um laser verde de mira, que avisa o aliado da intenção do jogador. Co-op local e online para até 4. | Um review diz que o jogo parece injusto jogando sozinho, porque não foi pensado para isso. O GAS tem modo solo com IA, então precisa compensar. | [Wikipedia](https://www.wikipedia.org/wiki/Helldivers), [PC Gamer sobre fogo amigo](https://www.pcgamer.com/au/helldivers-2-friendly-fire/), [GamesRadar](https://gamesradar.com/helldivers-2-lights-the-way-for-aaa-by-rejecting-its-norms), [Giant Bomb](https://Giantbomb.com/helldivers/3030-43613/user-reviews/2200-28165/) |
| Deep Rock Galactic | Classes que se completam | Cada classe tem habilidades únicas que incentivam cooperar, e qualquer composição de equipe precisa de todas. | A Game Informer diz que jogar sozinho, com um drone de IA, é bem menos divertido. Quando cada jogador escolhe sem conversar, a equipe repete papéis e deixa lacunas. | [DualShockers](https://www.dualshockers.com/deep-rock-galactic-how-play-gunner/), [Game Rant](https://gamerant.com/deep-rock-galactic-interview-season-1-co-op-design-battle-pass-progression/), [Game Informer](https://www.gameinformer.com/review/deep-rock-galactic/deep-rock-galactic-review-off-to-work-we-go), [GameBrief](https://www.gamebrief.net/blog/drg-rogue-core-co-op-team-builds-2026) |
| Hades | Leitura de combate, aviso de ataque, estrutura de run | A leitura do inimigo depende de pose, tempo e silhueta. Salas menores no começo do bioma e maiores no fim acompanham o aumento da dificuldade. O som informa sem sobrecarregar. | Jogadores do Hades II reclamam que não fica claro o raio do ataque pela animação, e uma análise conta cinco animações diferentes de dano numa luta de chefe. | [Kotaku sobre nível](https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545), [Steam: clareza do golpe](https://steamcommunity.com/app/1145350/discussions/0/591769824782233841), [nex-3](https://nex-3.com/blog/hades-ii-has-a-legibility-problem/), [Game Developer: telegraph](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing), [Tech4Gamers](https://tech4gamers.com/game-dev-students-should-analyze-hades-for-design-lessons/) |
| Dead Cells | Sensação de golpe | A referência de feedback da equipe são jogos de luta (Street Fighter 4, BlazBlue, Mark of the Wolves): muitas partículas, frames parados e câmera lenta. Tremor de tela, ruído do golpe e animações expressivas funcionam juntos. Truques escondidos fazem a morte parecer justa. | Cada arma precisa parecer diferente das outras. Muitas armas parecidas não interessavam à equipe. | [Game Developer: 50 armas](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive), [Entertainium](https://entertainium.co/2018/10/19/dead-cells-is-great-because-it-feels-great/), [80.lv](https://80.lv/articles/dead-cells-hidden-tricks-that-make-the-game-feel-fair) |
| Soul Knight | Roguelike no celular | Mira automática, esquiva, tiro e habilidade com poucos toques, suporte a controle e multiplayer. | Avaliações na loja reclamam da mira manual e de salas em que o jogador leva dano forte assim que entra. Evitar as duas coisas. Classificação 9+ por violência leve de desenho, bem abaixo do GAS. | [App Store](https://apps.apple.com/gb/app/id1184159988), [avaliações](https://apps.apple.com/ca/app/soul-knight/id1184159988?uo=4) |
| Brawl Stars | Leitura e controle no celular | A equipe dedicou muito protótipo para deixar os controles simples e adequados ao toque. Cada personagem comunica papel, silhueta, personalidade e função quase na hora. Mapas pequenos e fáceis de navegar. Layout de botões customizável. | Críticas apontam dedos cobrindo a ação e informação importante, efeitos difíceis de diferenciar de um ataque normal e mira imprecisa. | [GDC Vault](https://gdcvault.com/browse/gdc-19/play/1025751), [gamedev.net](https://gamedev.net/news/4113/), [Pratt IxD](https://ixd.prattsi.org/2025/02/design-critique-brawl-stars/), [Deconstructor of Fun](https://www.deconstructoroffun.com/blog/2017/6/22/brawl-stars-can-supercell-do-it-again), [Flaregames](https://medium.com/flaregames-blog/brawl-stars-deep-dive-an-analysis-of-supercells-soft-launched-shooter-e787d3deb5d5) |
| Castle Crashers | Tom, morte cômica, chefes | Estilo e humor cartunesco. Mortes e reações engraçadas, como o choque que revela o esqueleto. | Esta rodada não achou críticas ao jogo. A confirmar jogando. | [GamesRadar: hands-on](https://gamesradar.com/castle-crashers-hands-on), [Game Developer: dicas de chefe](https://gamedeveloper.com/design/opinion-boss-design---tips-from-a-combat-designer) |
| Happy Tree Friends | Nível do exagero | Referência de tom citada por você. Serve para medir até onde vai o gore cômico. | A pesquisa não achou análise de design dele. Fica só como referência de tom, a confirmar. | sem fonte nesta rodada |
| Nidhogg 2 | Gore cômico, cor e animação | Personagens feios e gore cômico sobre fundos muito trabalhados; animação exagerada, como a pisada em quem caiu. O estilo nasceu para dar mais coisas ao espectador. | A mudança de estilo dividiu os fãs no anúncio. Um estilo ousado diz respeito a gosto, e o GAS aceita esse risco. | [PC Gamer](https://pcgamer.com/nidhogg-2-is-one-of-the-years-best-looking-games), [Game Informer](https://gameinformer.com/games/nidhogg_2/b/pc/archive/2016/12/04/nidhogg-2s-gameplay-justifies-its-art-style), [VideoGamer](https://www.videogamer.com/news/nidhogg-2s-new-art-style-has-divided-fans), [Game Developer](https://gamedeveloper.com/design/why-i-nidhogg-2-i-ditches-the-minimalism-of-the-original) |
| Among Us | Kill cam | Só a ideia da animação curta e legível de morte, como você citou. Não foi pesquisado a fundo. | A confirmar na produção: duração e repetição em runs longas. | sem fonte nova nesta rodada |
| Keep Talking and Nobody Explodes | Módulos de equipe | O coração do jogo é a comunicação entre jogadores; os puzzles foram refinados dentro e fora do jogo para manter todo mundo falando, com tensão e erros engraçados. O manual de papel funciona como interface dentro do mundo. Pergunta de projeto: o que este módulo faz o jogador explicar? | O jogo foi pensado para dois jogadores com informação separada. Um módulo do GAS com IA no lugar do humano perde essa tensão. | [GDC Vault](https://gdcvault.com/play/1023113/contactUs), [Game Developer](https://gamedeveloper.com/design/finding-the-fun-in-bomb-defusal-with-i-keep-talking-and-nobody-explodes-i-), [podcast](https://podcastaddict.com/games-every-designer-should-play/episode/209479055), [Epic: We Were Here Forever](https://store.epicgames.com/news/we-were-here-forever-turns-brave-adventurers-into-voices-in-the-dark) |
| Overcooked | Comunicação sob pressão | A planta de cada nível incentiva conversar e dividir tarefas. Cronômetro e incentivos mantêm a equipe junta. | O vídeo do Game Maker’s Toolkit explica que o design assimétrico não funcionaria no Overcooked, porque o jogo precisa se ajustar sozinho ao número de jogadores. O GAS tem papéis fixos e mesmo assim precisa funcionar solo, o que pede atenção. | [Superjump](https://superjumpmagazine.com/overcooked-how-design-creates-teamwork), [transcrição do GMTK](https://amara.org/subtitles/1kyGmzeQjsv6/en/3/download/How%20Overcookeds%20Kitchens%20Force%20You%20to%20Communicate%20%20Game%20Makers%20Toolkit.en.sbv), [Game Developer](https://gamedeveloper.com/design/road-to-the-igf-ghost-town-games-i-overcooked-i-) |
| Last Day on Earth | Bunker e exploração | O elevador não abre sem o código, e o código vem de soldados mortos, de rádio ou da comunidade. Os andares mais fundos são mais perigosos. Num dos bunkers a radiação reduz a vida máxima e não dá para curar, à semelhança do custo do gás no GAS. O progresso fica salvo até o reset. | O código muda por período e é compartilhado fora do jogo. No GAS a senha vem só de pistas do ambiente. | [Gaming on Phone](https://gamingonphone.com/guides/last-day-on-earth-bunker-alfa-guide), [Wiki: Bunker Bravo](https://last-day-on-earth-survival.fandom.com/wiki/Bunker_Bravo), [Gamepedia](https://lastdayonearthsurvival.gamepedia.com/File:169_normal_3.png) |
| League of Legends (e Wild Rift) | Efeitos | O guia público de VFX do LoL: gameplay, valor, cor, forma e tempo. | Foi escrito para o jogo de PC. O Wild Rift não foi pesquisado, e os efeitos dele valem como referência visual a ser conferida jogando. | [guia](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/) |

### Perguntas que o quadro levantou

1. **Solo e módulos:** Helldivers, Deep Rock Galactic e Overcooked deixam claro que jogo feito em torno de papéis e comunicação rende menos sozinho. A decisão de que a IA faz a parte dela no módulo ajuda, mas o solo vai precisar de teste próprio (medir no protótipo).
2. **Fogo amigo:** o Helldivers mostra que fogo amigo sempre ligado dá humor e responsabilidade, com o laser de mira como aviso. Decidido: o GAS tem fogo amigo. Leitura adotada: ligado em tudo (tiros, granadas, gás), com o laser de mira como aviso para o aliado. O alcance exato dos danos fica para o protótipo.
3. **Classificação etária:** Soul Knight, a referência de celular, tem 9+. O GAS tende a ir para 17+ pelo gore, o que muda a vitrine e o público. A opção de reduzir gore existe para isso, e vale confirmar se ela muda a classificação em cada loja.

## Em aberto desta aba

- Escolher o celular de teste (modelo e faixa de preço) para medir o desempenho.
- Definir o limite de partículas, vértices e chamadas de desenho depois da primeira medição.
- Confirmar o método de contorno e o renderizador (Mobile ou Compatibility) no protótipo.
- Confirmar com o dono do projeto se algum jogo do quadro de referência deve entrar ou sair, e pesquisar o Wild Rift e o Among Us a fundo.
- Confirmar a duração máxima da kill cam e se ela pode ser pulada nos modos de co-op.
- A pesquisa aqui usa fontes públicas de blog, fórum e documentação; algumas são opinião de praticantes e não estudo. Os números dependem de teste.

## Regras por área: fazer e não fazer (1ª versão)

Cada regra vem de fonte pesquisada ou está marcada como **proposta do GAS** (ideia nossa, a testar). Números são ponto de partida, sempre a validar no celular de teste. A IA segue estas regras ao criar e revisa cada entrega contra elas.

### Golpe e impacto

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Dar atenção dedicada a três coisas juntas: hit stop, som coerente e câmera. Faltar uma delas estraga a sensação de impacto. | Entregar um golpe só com dano e animação. | [Lin et al.](https://arxiv.org/abs/2208.06155) |
| Hit stop por peso: golpe leve de 2 a 4 frames parados, golpe pesado de 6 a 10. | Passar de 20 frames, que parece bug. | [Gamineai](https://gamineai.com/blog/pixel-art-combat-fx-hitstop-smear-frames-impact-timing-2026), [Game Juice](https://gamejuice.pages.dev/articles/hit-stop-frame-trick) |
| Pular o hit stop em dano contínuo (veneno, gás), senão o jogo engasga. | Congelar em todo tick de dano. | [Getly](https://www.getly.store/store/procedural-pixel-works-mwgcav1z/posts/game-feel-in-godot-4-hit-stop-screen-shake-and-impact-sprites-in-60-lines) |
| Tremor com intensidade ao quadrado e decaimento rápido. Chute curto e direcional da câmera. | Usar tremor para esconder golpe fraco. | [DEV](https://dev.to/saltmire/godot-4-screen-shake-and-hit-stop-in-one-script-11eh), [Gamineai](https://gamineai.com/blog/pixel-art-combat-fx-hitstop-smear-frames-impact-timing-2026) |
| Reação do alvo proporcional à direção, força e peso do ataque. Efeito de contato no ponto real do golpe. Flash no alvo para confirmar o acerto. | Efeito genérico que não depende de onde nem no quê bateu. | LinkedIn: [reações](https://il.linkedin.com/in/ganor-shai), [contato](https://br.linkedin.com/in/m-clara-volpato), [flash](https://uk.linkedin.com/in/nadiia-h) |
| Som em camadas: ataque seco, corpo pesado e cauda curta. | Um único som por arma. | [LinkedIn](https://co.linkedin.com/in/lobsang-s) |
| **Proposta do GAS (co-op):** hit stop local, só em quem bate e em quem apanha, nunca no tempo global do jogo. | Congelar a partida inteira por causa de um golpe de um jogador. | Decidir quais relógios continuam: [Seeles](https://www.seeles.ai/game-glossary/hit-stop-freeze-frame) |

### Animação

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Para cada ataque do jogador, definir em frames: início, ativo, recuperação e a partir de qual frame dá para cancelar. | Deixar a duração da animação decidir sozinha quando o jogador volta a agir. | [Aztez](https://aztez.com/blog/2012/05/24/the-amalur-problem/), [Game Developer: cancelamento](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design) |
| Preparação curta nos ataques do jogador e preparação longa e legível nos ataques inimigos, porque ela é o aviso. | Dar ao inimigo a mesma preparação curta do jogador. | [Game Developer: 12 princípios](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games) |
| Permitir cancelar a recuperação com esquiva ou outro ataque, para o controle ficar responsivo. | Animação de ataque tão longa que o inimigo acerta o jogador sem ele poder fazer nada. | [Psyche devlog](https://sadogrestudios.itch.io/psyche/devlog/650253/how-to-make-the-controller-feel-more-responsive) |
| Seguimento do golpe (follow-through) e movimento secundário em capa, equipamento e partes soltas. | Parar todas as peças ao mesmo tempo no fim do golpe. | LinkedIn: [follow-through](https://br.linkedin.com/in/m-clara-volpato), [secundário](https://co.linkedin.com/in/lobsang-s) |
| **Proposta do GAS:** todo ataque de monstro e vilão tem um quadro de aviso com pose própria e nunca vira ataque sem aviso, salvo emboscada marcada como tal. | Ataque instantâneo de chefe. | Princípio de [telegraph](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing) |

### Efeitos e avisos de ataque

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Aviso como forma limpa no chão: contorno brilhante, preenchimento que mostra o tempo restante e golpe final marcante. | Aviso só com a animação do inimigo, sem marca no chão. | [Mythforge](https://forums.unrealengine.com/t/mythforge-games-boss-aoe-indicators-vfx/2861377) |
| Contorno fino da área real do golpe, em cores diferentes para efeito inimigo e do jogador. | Efeito seu e efeito inimigo parecidos. | [Path of Exile](https://www.pathofexile.com/forum/view-thread/3598854) |
| Um formato e uma família de cor por tipo de ataque, conferidos no zoom real, com lacaios e efeitos na tela. | Aviso que fica claro só em close. | [Gamineai: auditoria](https://gamineai.com/blog/enemy-telegraph-shape-language-top-down-boss-fights-fast-visual-consistency-audit-2026) |
| Contraste alto no aviso de área. | Aviso de baixo contraste que o jogador só nota tarde demais. | [Last Epoch](https://forum.lastepoch.com/t/visual-cues-for-enemy-attacks-are-too-dull/58166) |
| Efeitos dos aliados com prioridade visual menor. Mais saturação e contraste apenas no que pede foco. | Efeito aliado cobrindo o chão onde o dano inimigo vai cair. | [Ashes of Creation](https://forums.ashesofcreation.com/discussion/60690), [guia de VFX do LoL](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf) |
| **Proposta do GAS:** o dano só vale quando o aviso termina, e o aviso dura o mesmo tempo para o mesmo tipo de ataque. | Dano que acontece antes ou depois do que o aviso mostrou. | Referência de [MMOs](https://consolegameswiki.com/wiki/AoE) |
| Fogo amigo com laser de mira como aviso. | Fogo amigo sem sinal de quem vai atirar para onde. | [PC Gamer](https://www.pcgamer.com/au/helldivers-2-friendly-fire/) |
| Cores fixas: vermelho é perigo inimigo, roxo é gás dos poderes, azul-gelo é cura e tecnologia, amarelo é dano do jogador. | Reusar uma cor de papel em outro efeito. | Decidido neste doc |

### Gore e kill cam

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Limite de decalques de sangue por qualidade, apagando o mais antigo ao chegar no limite. | Deixar o sangue acumular sem teto. | [Pixel Tail](https://forums.pixeltailgames.com/t/limiting-blood/31881), [Epic: Let Them Come](https://www.unrealengine.com/tech-blog/optimizing-blood-and-vfx-systems-in-ue5-for-let-them-come-onslaught) |
| Evitar decalques sobrepostos na mesma área quando muitos inimigos morrem juntos. | Matar um grupo e empilhar dezenas de decalques. | [Epic: Let Them Come](https://www.unrealengine.com/tech-blog/optimizing-blood-and-vfx-systems-in-ue5-for-let-them-come-onslaught) |
| Desmembramento simples: buraco por shader, tampa de carne para fechar o buraco e pedaços genéricos que simulam o corte. Reaproveitar objetos (pooling). | Sistema de corte realista por malha, caro para celular. | [Gutbox](https://luzemrik.itch.io/gutbox/devlog/475023/some-info-on-the-gore-tech) |
| Desligar decalques e detalhes caros para objetos distantes. A taxa de quadros vem primeiro. | Trocar fluidez por mais gore. | [Unity: Projekt Z](https://unity.com/en/resources/314-arts-projekt-z-beyond-order) |
| **Proposta do GAS:** o gore nunca esconde aviso de ataque nem a silhueta dos agentes. Sangue no chão tem prioridade visual menor que o aviso. | Sangue vermelho competindo com o aviso vermelho de perigo. | Conflito com o código de cor acima: a resolver no protótipo |

### Interface e controles no celular

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| No máximo 5 a 6 controles visíveis ao mesmo tempo. | Encher a tela de botões. | [Epic](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite?lang=en-US) |
| Pensar no gesto natural para cada ação. | Traduzir o layout de controle de console para botões virtuais. | [Epic](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite?lang=en-US) |
| Direcional virtual que aparece onde o polegar encosta. Tocar em objetos para selecionar em vez de criar botão de seleção. | Direcional fixo que o jogador precisa procurar. | [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/game-controls.md) |
| Botões com área de toque a partir de 44 pontos. | Botão pequeno demais para o dedo. | [Packt](https://packtpub.com/en-br/product/mastering-ui-development-with-unity-9781803235394/chapter/chapter-2-designing-mobile-user-interfaces-3/section/recommended-button-sizes-ch03lvl1sec12) |
| Feedback na tela quando a ação é registrada, sem vibração depender de tudo. | Botão sem resposta visual ao toque. | [Game Developer](https://gamedeveloper.com/design/what-are-the-top-ten-features-for-mobile-games-) |
| Layout dos botões ajustável. Informação importante fora do lugar onde os dedos cobrem a ação. | Dedos tapando a ação ou o aviso de ataque. | [Pratt IxD](https://ixd.prattsi.org/2025/02/design-critique-brawl-stars/), [Deconstructor of Fun](https://www.deconstructoroffun.com/blog/2017/6/22/brawl-stars-can-supercell-do-it-again) |

### Em aberto desta seção

- Cada número acima de frames e pontos é ponto de partida e precisa de teste no celular escolhido.
- Conflito a resolver: sangue vermelho e aviso de perigo vermelho. Opções para testar: sangue mais escuro e fosco, ou aviso com contorno claro.
- A pesquisa de animação e efeitos veio mais de jogos 2D e de MMOs. Precisa de validação em 3D isométrico no protótipo.

## Regras por área, parte 2: áudio, câmera e leitura dos agentes (1ª versão)

Mesma regra da parte 1: fonte pesquisada ou **proposta do GAS** a testar.

### Áudio

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Misturar para a leitura da ação: o jogador entende o que acontece e decide a tempo. | Mixar só pelo gosto e deixar o jogo difícil de ler. | [A Sound Effect](https://www.asoundeffect.com/game-audio-mixing-demystified/) |
| Prioridade alta para sons de dano recebido e de acerto. Prioridade baixa para o som expressivo durante a luta. | Som de ambiente ou de efeito bonito cobrindo o aviso de perigo. | [Game Developer: shooters mobile](https://gamedeveloper.com/audio/sound-of-mobile-shooter-games) |
| Testar a mixagem no celular. Alto-falantes de celular têm problema com som pesado de grave, então os sons importantes precisam ser ouvidos no aparelho. | Aprovar o som só no fone ou no computador do estúdio. | [Mighty Bear](https://medium.com/mighty-bear-games/quick-tips-for-mobile-game-audio-success-eac6b5f38bd9) |
| Som do golpe em camadas: ataque seco, corpo pesado e cauda curta. | Um som único por arma. | [LinkedIn](https://co.linkedin.com/in/lobsang-s) |
| Música baixa quando entra efeito importante (ducking). | Música no mesmo volume durante avisos e falas. | [Game Developer: ducking](https://gamedeveloper.com/audio/bonus-feature-game-audio-theory-ducking-) |
| **Proposta do GAS:** cada aviso de ataque tem som próprio e curto, sempre o mesmo para o mesmo tipo de ataque, para o jogador reconhecer de ouvido. | Som de aviso que muda a cada vez. | A testar |
| **Proposta do GAS (co-op):** a voz dos jogadores tem prioridade máxima, porque os módulos de equipe dependem de conversa. A música abaixa quando alguém fala. | Efeito ou música engolindo a voz. | A testar |
| **Proposta do GAS:** a mixagem precisa funcionar com o som baixo, porque muita gente joga no celular com o volume baixo. | Deixar uma informação essencial só no áudio. | A testar |

### Câmera isométrica e leitura da cena

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Ângulo da câmera na faixa de 30 a 45 graus de inclinação como ponto de partida, buscando equilíbrio entre clareza e imersão. | Escolher o ângulo sem testar com personagens e monstros reais. | [Fórum Unreal](https://forums.unrealengine.com/t/experimenting-with-an-isometric-look-in-the-last-knight-of-camelot/2363862.md) |
| Cada objeto com silhueta reconhecível e só o detalhe que a distância da câmera permite ver. | Detalhe fino que some no zoom do jogo. | [Game Developer: Schim](https://www.gamedeveloper.com/art/considering-light-and-shadow-in-spirited-platformer-schim) |
| Em visão de cima, ombros, tamanho da cabeça e a pegada no chão pesam mais que o rosto. | Depender da expressão do rosto para reconhecer o inimigo. | [Game Tyrant](https://gametyrant.com/news/why-great-video-game-monsters-are-recognizable-at-a-glance) |
| Monstro projetado em relação ao cenário: figura pálida em ambiente escuro, forma vertical em nível de arquitetura baixa e horizontal. | Monstro da mesma cor e forma do fundo. | [Game Tyrant](https://gametyrant.com/news/why-great-video-game-monsters-are-recognizable-at-a-glance) |
| Teste do aperto de olhos (squint test): desfocando a imagem, a silhueta ainda tem que ser reconhecida. | Aprovar o personagem só em tela cheia e parado. | [Cursa](https://cursa.app/en/page/blender-basics-for-animation-lights-for-readable-animation-and-simple-materials) |
| Quando uma parede cobre o jogador, esmaecer ou furar só o que realmente bloqueia a visão, com tempo de abertura e fechamento suaves. | Esmaecer toda parede que chega perto, o que causa piscar constante. | [Fab: oclusão](https://www.fab.com/listings/85dec8b5-d27d-41b3-8dcd-e4e2591464e9) |
| Silhueta colorida atrás de paredes, com cor por tipo: por exemplo laranja para inimigos, azul para o jogador, verde para itens. | Um único contorno para tudo. | [GameMaker](https://gamemaker.io/en/blog/silhouettes) |

### Agentes pretos no bunker escuro

Este é o maior risco de leitura do GAS: agentes todos pretos, de máscara, num bunker escuro, e no andar 3 o cenário fica escuro e orgânico.

| Fazer | Não fazer | Fonte |
| --- | --- | --- |
| Luz de recorte (rim light) para separar a silhueta do fundo, principalmente em cenários escuros onde a forma se perde. | Confiar só na luz ambiente do bunker. | [80.lv](https://80.lv/articles/lighting-in-3d-art-why-it-matters-how-to-improve-it/) |
| Contorno claro nos agentes, em mundo e não só em tela, com opção de contorno claro e escuro. | Contorno igual ao cenário. | [Red Blob Games](https://www.redblobgames.com/x/1942-isometric/) |
| Cada jogador com mais de um jeito de se reconhecer: marcador acima da cabeça e círculo no chão embaixo. Os dois se complementam. | Uma única pista visual que o jogador pode perder. | [Package Party](https://pandaqi.itch.io/package-party/devlog/105418/14-players-and-how-they-want-to-see-themselves) |
| **Proposta do GAS:** número e nota (por exemplo 3B) em placa clara no capacete e nas costas, e anel colorido no chão em cada agente. O agente do jogador tem anel diferente dos outros. | Reconhecer os agentes só pelo preto. | A testar |
| **Proposta do GAS:** lanterna ou luz no próprio agente, que vira parte do visual e ajuda a leitura nos andares escuros. | Andar 3 escuro sem fonte de luz perto dos agentes. | A testar |
| **Proposta do GAS:** teste de captura obrigatório no andar 3 em tela de celular: achar cada agente em 2 segundos. | Dar o andar como pronto sem esse teste. | A testar |

### Em aberto desta parte

- Quanta luz de recorte e contorno o estilo suporta antes de os agentes deixarem de parecer só pretos.
- Se o anel no chão convive com os avisos de ataque no chão. Testar juntos.
- Valores de ângulo de câmera e volume de cada camada de som, a definir no protótipo e no celular de teste.
