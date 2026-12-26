# Acabamento: salas, corpos, HUD, tiro final e sons de interface

Data: 24/12/2026. Estado: **aprovado pelo dono em 24/12/2026**.

Marcas usadas aqui: **[dono]** = o dono decidiu. **[proposta]** = escolha do Claude, o dono pode trocar.

Amostras de antes e depois, com os sons para ouvir: https://claude.ai/artifact/3fY5URX5kAbAMzoAyxBGDm (privada do dono). Os scripts que geraram as amostras estão em `2026-12-24-acabamento-amostras.zip`, nesta pasta.

## Por que mudar

O dono listou o que não passa no teste de qualidade: texturas simples, sons de interface que doem, finalização que devia ser tiro, HUD ruim e confusa, "ruído ruim", salas genéricas, piso do bar estranho e personagens estranhos.

- **[dono]** Nada é corrigido por palpite: cada mudança segue um jogo ou site real.
- **[dono]** Pode baixar do Poly Haven e usar as peças do kit de fábrica do Kenney.
- **[dono]** Amostra do agente 1 e do Brutamontes antes de refazer todos os corpos.

O piso e a decoração do bar saíram deste documento: o dono já mandou construir, junto com a base (`2026-12-24-base-gas-design.md`).

## 1. Salas

**Hoje.** Um material de chão e um de parede para tudo, a mesma mancha repetida, sete modelos para vestir todas as salas, caixas e camas em vermelho (cor de perigo) e o pontilhado de `bunker_solid.gdshader` cobrindo os agentes quando uma parede some.

**Referências.**

| Fonte | O que veio dela |
|---|---|
| [Ruiner](https://store.steampowered.com/app/464060) | Letra e número pintados no chão, grades, canos, uma cor de luz por lugar |
| [Hades, por Ed Gorinstein](https://threadreaderapp.com/thread/1311777010239193088) | Peça de destaque por sala; objeto que importa na luta é óbvio; proteção inteira segura tiro, meia proteção só segura passagem |
| [Shadowrun Hong Kong](https://store.steampowered.com/app/346940) | Parede do fundo inteira, parede da frente cortada, topo escuro |
| [Mapa novo do League of Legends](https://www.pcgamesn.com/how-riots-summoners-rift-update-is-improving-clarity-in-league-of-legends) | Chão calmo para o personagem aparecer |

**Regras.**

- **[proposta]** Cada tipo de sala tem um marco (fornalha, esteiras, tanques), uma cor de luz e o nome pintado no chão, junto do número do andar e da seta da saída.
- **[proposta]** Chão, parede e metal com cor, relevo e brilho. Contato escuro embaixo de móvel e parede.
- Vermelho, roxo de gás, azul de cura e amarelo de dano não entram em móvel nem em luz de sala.
- **[proposta]** Parede da frente sempre baixa (0,42 m) e escura. O pontilhado sai.
- **[proposta]** Parede do fundo inteira só na sala onde está o agente desta tela. Nas outras ela também fica baixa, senão a parede da vizinha cobriria quem está encostado na divisa (cada sala tem o próprio anel de parede, então há duas lado a lado). A troca leva 0,2 s. **Não testado: é a primeira tarefa da construção.**
- Colisão, caminhos, proteções e portas ficam iguais aos de hoje. Toda peça que segura tiro tem pelo menos 1 m de altura, para ninguém confundir com meia proteção.
- **[proposta]** Primeiro os três andares do bunker (limpo, alagado, carne). Laboratório e metrô seguem a mesma regra depois que o bunker estiver aprovado em jogo. **[dono]** Bunker aprovado em 25/12/2026.

**Caminhos considerados.**

| Caminho | Troca |
|---|---|
| Só trocar a textura | Rápido, mas os cubos continuam iguais em toda sala |
| **Mesma planta, material novo e marco por sala** (recomendado) | Muda a cara sem mexer na luta nem nos testes de caminho |
| Salas novas feitas à mão | Mais bonito, mas refaz equilíbrio, caminhos e sorteio |

**Pronto quando.** Teste compara caixas de colisão e mapa de caminhos de cada planta com os de hoje; teste recusa cor reservada nos materiais de sala; fotos das 16 plantas; tempo por quadro numa luta cheia não pior que o de hoje. Medido na amostra, com a sala parada: 114 a 140 chamadas de desenho e 68 a 74 mil triângulos.

## 2. Corpos

**Hoje.** Tom médio de pé, perna, tronco e cabeça do agente: 41, 39, 39 e 41 (de 0 a 255). Sem relevo e com o mesmo brilho em tudo. A forma é boa.

**Referência.** [Guia de personagens do Dota 2, da Valve](https://help.steampowered.com/en/faqs/view/0688-7692-4D5A-1935): pé escuro e cabeça clara, cada peça com tom próprio, áreas de descanso, detalhe miúdo vira ruído, brilho por material, teste em cinza e na câmera do jogo.

**Regras.**

- Agentes continuam só de preto. Tecido, borracha, metal e vidro se separam por tom e por brilho. Na amostra: 19, 31, 35 e 40.
- O Brutamontes sai do rosa e vai para osso, roxo de hematoma e mãos escuras, como `references/monstros_criaturas.png`.
- Agentes 1, 3 e 5 dividem corpo e textura; 2 e 4 têm malha própria e ainda não foram feitos.
- **[proposta]** Capacete e visor refletem um céu usado só para reflexo, sem mudar a luz da sala.

**Caminhos considerados.** Material repetido em tempo real (não segue as peças do uniforme); **textura própria por corpo, feita no Blender** (recomendado, custo de desenho igual ao de hoje); gerar os modelos de novo no Tripo (gasta crédito e a forma já está boa).

**Pronto quando.** Medida automática por corpo: pé mais escuro que a cabeça em pelo menos 15 pontos, na câmera do jogo; relevo e brilho presentes em todos; foto de cada um no chão novo.

## 3. HUD

**Hoje.** Vida, gás, formação e equipe no alto à esquerda, munição embaixo no meio, dinheiro e mapa no alto à direita. Palavras sem contexto (Leque, Corpo denso, Pistola). A vida do jogador não tem número.

**Referências.** [Helldivers](https://store.steampowered.com/app/394510): um cartão por jogador na base da tela, com faixa, número, munição e silhueta da arma. [Hades](https://store.steampowered.com/app/1145360): vida em número, embaixo à esquerda. [Deep Rock Galactic](https://deeprockgalactic.wiki.gg/wiki/HUD): equipe com nome e vida num grupo só.

**Onde fica cada informação.**

| Informação | Hoje | Proposta |
|---|---|---|
| Vida do jogador | Barra sem número | Seu cartão: número, barra e a parte que o gás tirou |
| Número e grau | Placa ao lado da vida | Seu cartão, grande |
| Usos do gás e poder | Alto à esquerda | Seu cartão: cápsulas e "?" até revelar |
| Doença do gás | Palavra vermelha | Seu cartão, etiqueta vermelha ao lado das cápsulas |
| Tipo de corpo | "Corpo denso" na tela | Menu, na ficha do agente |
| Arma e munição | Palavra e número no meio | Silhueta e número no seu cartão; reserva quando existir |
| Vida dos aliados | Quadrado que enche | Barra no cartão de cada um |
| Aliado caído | Quadrado vermelho | Cartão vermelho com os segundos que restam |
| Cura do 5 | Barra sem rótulo | Cruz azul no cartão do 5: acende quando pronta e enche enquanto espera |
| Ordem e formação | Duas palavras soltas | Uma etiqueta: ordem escrita, formação desenhada (apagada quando desfeita) |
| Trocar de agente por toque | Tocar no quadrado | Tocar no cartão |
| Dinheiro, mapa e andar | Alto da tela | Alto da tela, menores |

- **[proposta]** Com controles de toque na tela, os cartões vão para o alto, porque a base é dos direcionais. Falta desenhar essa versão.
- No co-op, a cor de cada jogador continua na faixa do cartão que ele comanda.

**Caminhos considerados.** Arrumar os painéis de hoje no lugar (a informação continua espalhada); **cartões na base** (recomendado); tudo em volta do personagem (some no meio da luta com cinco agentes).

**Pronto quando.** Um teste por linha da tabela; nada se sobrepõe em 1280×720, 1920×1080 e 2400×1080; foto em luta, com aliado caído, com vida baixa e no co-op.

## 4. Finalização

**Hoje.** O agente armado termina a luta com uma coronhada.

**Referências.** [Empire of Sin](https://store.steampowered.com/app/604540): de pé sobre o caído, arma apontada. Doom: dois tempos ([Shacknews](https://www.shacknews.com/article/99662/stairway-to-badass-the-making-and-remaking-of-doom?page=3)) e centenas de milissegundos, para o jogador não parar ([Bethesda](https://bethesda.net/en-AU/news/the-guts-and-gore-of-doom-glory-kills)).

- **[dono]** A finalização é um tiro.
- **[dono]** O tiro é com o monstro deitado (24/12/2026, depois de ver a amostra, em que ele se erguia de joelhos).
- **[proposta]** O agente para de pé ao lado do tronco, aponta para baixo, atira no quadro 26, e o corpo dá um tranco. Vindo dos pés, ele fica do lado em que a câmera mostra os dois: atrás do corpo baixo, na frente do corpo alto.
- **[proposta]** O mutante tomba para longe do golpe, e a marca, a contagem e o alcance vão junto com o corpo.
- **[proposta]** Continuam os 42 quadros (0,7 s) e todas as regras de `2026-12-24-luta-finalizacao-design.md`.
- **[proposta]** Usa a arma que o agente carrega, com o som e o clarão dela. Não gasta munição e funciona com a arma vazia.
- **[proposta]** "Coronhada" vira uma animação vendida no bar, como as outras finalizações.

**Caminhos considerados.** **Montar com as animações que já existem** (recomendado: a amostra saiu assim); animar uma por arma no Blender (melhor depois, como cosmético caro).

**Pronto quando.** Os testes atuais de finalização continuam passando sem mudar nenhum número; teste novo confere que o pente não muda e que o som é o da arma; fotos com pistola, fuzil e rifle de precisão.

## 5. Sons de interface

**Hoje.** Medido no volume do jogo. "Sentido" é o volume com o peso do ouvido, em dB; mais perto de zero é mais forte. O tiro da pistola do jogador fica perto de −28.

| Som | Hoje, sentido | Hoje, energia entre 2 e 5 kHz | Proposta, sentido |
|---|---|---|---|
| Senha certa | −12,7 | 98% | −31 |
| Comprar | −13,1 | 30% | −31 |
| Dar ordem | −13,9 | 94% | −37 |
| Porta | −21,0 | 4% (93% acima de 5 kHz) | −29 |
| Tecla da senha e marcador | −25,8 | 66% | −34 |
| Senha errada | −28,5 | 12% | −33 |
| Confirmar | −29,3 | 20% | −34 |
| Voltar | −31,6 | 1% | −36 |
| Mover | −33,1 | 20% (64% acima de 5 kHz) | −40 |

**Referências.** [Oblivion e Fallout 3](https://gamedeveloper.com/audio/the-sound-design-behind-bethesda-s-i-oblivion-i-and-i-fallout-3-i-): o som da interface sai do mundo do jogo. [Curvas de volume do ouvido](https://en.wikipedia.org/wiki/Equal-loudness_contour): maior sensibilidade entre 2 e 5 kHz. [Boas práticas de som de interface](https://sfxengine.com/blog/best-practices-for-game-ui-sounds): curto, baixo e com pequena variação. [Regra 105 do Xbox](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/105): volume separado por tipo de som.

- **[proposta]** Nove sons refeitos com batidas gravadas em madeira, lata e metal (Kenney Impact Sounds, CC0).
- **[proposta]** Nenhum som de interface passa do tiro do jogador.
- **[proposta]** Canal próprio "Interface" em `audio/buses.tres`, com controle de volume nas opções.

**Caminhos considerados.** Baixar o volume dos atuais (o apito fica, só que fraco); **refazer com gravações reais** (recomendado); comprar ou gerar (custo, e a biblioteca grátis já resolve).

**Pronto quando.** A medida entra em `tools/make_audio.py` e reprova som de interface acima de −29 ou com mais de 10% da energia acima de 2 kHz. O dono ouviu e aprovou: os sons foram medidos, não ouvidos, e podem ficar abafados em caixa pequena. Se ficarem, sobe a parte entre 800 e 1500 Hz.

## Ordem de construção [proposta]

1. Sons e finalização: pequenos, e o dono sente no primeiro minuto.
2. HUD.
3. Corpos: 2 e 4, depois os outros mutantes.
4. Salas, começando pela regra da parede entre vizinhas.

Cada etapa fecha com `tools/check.ps1` completo, fotos olhadas, `docs/ajustes.md` e `docs/assets.md` em dia.

## Texturas usadas nas amostras

Poly Haven, CC0, 1K: `concrete_floor_worn_001`, `concrete_wall_008`, `dirty_concrete`, `metal_plate_02`, `painted_concrete_02`, `painted_metal_shutter` (salas); `wood_floor`, `herringbone_parquet`, `floor_tiles_06` (bar); `rough_linen`, `fabric_leather_01` (mapas de altura) e `painted_concrete_02` (corpos).

## Em aberto

- "O ruído está ruim": entendido como o pontilhado sobre os agentes e as manchas repetidas. Se era o chiado do som ambiente, ele entra na etapa 1.
