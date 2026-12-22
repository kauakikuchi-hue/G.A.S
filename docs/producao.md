# Produção e ferramentas

## Resumo e decisões-chave

A base é Godot 4.8, GDScript, testes automáticos e um arquivo de regras para a IA. A ordem é: regras e esqueleto do projeto, protótipo de combate com cubos, um personagem do Tripo3D animado, e só depois o resto. Pesquisa feita em 21/12/2026.

- **Versão do Godot (decisão sua):** usar a 4.8 (estável desde 10/12/2026). Os servidores MCP pesquisados já listam suporte à 4.8, e o guia oficial de migração diz que a maioria dos projetos da 4.7 migra com segurança. O requisito de .NET 10 vale só para C#, que não usamos. Fixar a versão exata no projeto (por exemplo 4.8.x) e só atualizar entre etapas, nunca no meio de uma.
- **Linguagem:** GDScript. É a nativa, a IA escreve mais rápido e não exige .NET.
- **Ponte entre a IA e o editor:** um servidor MCP para o Godot, para a IA enxergar a cena, rodar o jogo e testar.
- **Testes:** GUT ou gdUnit4, rodando sem interface.
- **Personagens:** o que o Kenney não tiver sai do Tripo3D (modelo, esqueleto e animações básicas), com ajustes no Blender e retargeting no Godot. Cenário e props vêm do Kenney (ver Origem dos assets).
- **Imagem e conceito:** Codex com geração de imagem, para arte conceitual, ícones e interface. Não para sprites animados.
- **Regra de ouro:** cada tarefa dada à IA leva objetivo, restrições, formato de entrega e critério de pronto. Quanto mais isso está escrito, menos ajuste você precisa fazer.

## Ferramentas: o que usar, para quê e quando

Tudo que entra no projeto tem um motivo e uma hora certa. O que não está na tabela fica de fora por enquanto.

| Ferramenta | Para quê | Quando entra |
| --- | --- | --- |
| Godot 4.8.x | Motor do jogo: cenas, física, exportação para PC e Android | Dia 1 |
| GDScript | Linguagem do jogo; a IA edita arquivos de texto direto | Dia 1 |
| Git (GitHub) | Histórico e volta atrás quando a IA estragar algo | Dia 1 |
| AGENTS.md e CLAUDE.md | Regras do projeto lidas pela IA a cada sessão | Dia 1 |
| Servidor MCP do Godot | A IA inspeciona cenas, edita nós e roda o jogo no editor | Depois do esqueleto do projeto |
| GUT ou gdUnit4 | Testes automáticos das regras (gás, dano, loja) sem abrir janela | Junto com a primeira regra de jogo |
| Tripo3D | Gera modelo 3D, esqueleto e animações básicas dos personagens. Você vai fornecer a chave de API, para a IA gerar pela linha de comando. Confirmado: a API cobre modelo, textura, esqueleto e animação e inclui uso comercial (ver Fatos confirmados). | Protótipo do primeiro personagem |
| Blender | Corrigir malha, pesos e escala quando o Tripo errar | Só se necessário |
| Codex com geração de imagem | Arte conceitual, ícones, interface, referência para o Tripo | Antes de gerar cada personagem |
| Mixamo ou biblioteca de animações | Complementar animações que o Tripo não tem, via retargeting do Godot | Depois do primeiro personagem animado |
| Rede do Godot (ENet) mais retransmissor | Co-op online com o host como servidor | Só na etapa do online |

**Decisões sobre o servidor MCP:** existem vários (godot-ai, godot-mcp e outros). Eles mudam rápido, então a escolha final fica para o dia em que o projeto existir. O critério: funcionar com o Claude Code e o Codex, rodar o jogo e devolver erros, e ter manutenção recente. O godot-ai pede Godot 4.7 ou mais novo e já foi usado pelos autores com a 4.8; outros plugins listam suporte até a 4.8 (um deles ainda como beta). Confirmar no dia 1 qual funciona melhor.

**Co-op online:** o plano é o host como servidor com retransmissor (relay). O Godot sozinho não faz atravessar o roteador (NAT punch-through) de forma nativa segundo fontes da comunidade (a confirmar na 4.8), então a conexão precisa de um serviço de apoio. Opções para escolher na hora: um relay comunitário, um serviço hospedado como o GD-Sync (plano grátis limitado a 4 jogadores por sala) ou WebRTC com código de sala. Como o co-op vai até 5 jogadores, o plano grátis do GD-Sync não serve sozinho.

## Ordem de construção com portas de validação

A lógica da ordem: primeiro prova-se que o jogo é divertido com arte feia (protótipo), depois que dá para produzir com a arte e o fluxo reais (fatia vertical). Pular o protótipo é como times gastam meses polindo algo que nunca foi divertido. Cada etapa tem uma porta: só se passa para a próxima quando a porta está verde.

1. **Base do projeto.** Repositório no Git, AGENTS.md, pastas, projeto Godot que abre, um teste de exemplo passando e um APK vazio instalado no celular. *Porta:* o APK abre no celular e os testes rodam por comando, sem abrir janela. Descobrir problema de exportação agora custa pouco; no fim custa muito.
2. **Protótipo de combate com cubos.** Um agente (cubo), câmera isométrica, controles de toque e de teclado, um inimigo, ataque, dano e morte. *Porta:* é divertido por 10 minutos e roda a 60 quadros por segundo no celular.
3. **Núcleo de regras e dados.** Gás, poderes sorteados, barra de vida máxima, tipo de corpo, loja e aliados de IA, tudo em arquivos de dados e com testes. A lógica fica separada da parte visual (isso prepara o co-op). *Porta:* as regras passam nos testes e dá para trocar números sem mexer no código.
4. **Primeiro personagem real.** O fluxo inteiro do Tripo3D até o jogo: conceito, modelo, esqueleto, animações, importação e retargeting no Godot. *Porta:* um agente com máscara andando, atacando e morrendo no celular, sem travar.
5. **Fatia vertical solo.** Uma missão completa: investigação, gás, loja, aliados de IA, herói na luta final e uma kill cam. *Porta:* dá para jogar do começo ao fim e amigos entendem sem explicação.
6. **Escada de equipes e conteúdo.** Recrutas, graus F a A, mais missões, inimigos e heróis.
7. **Co-op local**, depois **co-op online.** O online só entra com o solo e o local funcionando.
8. **Acabamento.** Áudio, mais kill cams, equilíbrio, política de privacidade e publicação.

**Regra para não se perder:** nunca duas etapas ao mesmo tempo. Se algo novo surgir no meio, vai para a lista de ideias e espera a etapa certa. Esta lista tem 8 itens. A lista Primeiros passos, em ordem, mais abaixo, detalha os mesmos passos em 11 (os itens 1 a 3 dela correspondem ao item 1 daqui, o 4 ao 2, o 5 ao 3, o 6 ao 4, o 7 e o 8 ao 5, o 9 ao 6, o 10 ao 7 e o 11 ao 8). O Passo a passo (Etapas 0 a 6) detalha os itens 1 a 4 dessa lista de 11.

## Pipeline de personagens e regras de animação

O fluxo é sempre o mesmo, para todo personagem, para a IA não improvisar:

1. **Conceito:** imagem de corpo inteiro em T-pose ou A-pose, fundo liso, luz difusa, vista frontal (gerada no Codex ou enviada por você).
2. **Modelo:** imagem para 3D no Tripo, pedindo estilo chibi, baixa contagem de polígonos, malha limpa, uma peça só e simetria.
3. **Verificação de rig e esqueleto automático:** o Tripo recomenda rodar a checagem de compatibilidade antes. O tipo de esqueleto pode ser bipede, quadrúpede, ave, serpente, aquático e outros (tem para criaturas).
4. **Animações base:** o Tripo aplica até 5 animações predefinidas (como andar, correr, pular), com opção de animação no lugar (sem sair do lugar). Exportar em GLB.
5. **Importação no Godot:** configurar o mapa de ossos (BoneMap) com o perfil humanoide, que permite compartilhar animações entre personagens. O mapeamento automático usa o nome dos ossos, então nomes comuns em inglês ajudam.
6. **Biblioteca de animações compartilhada:** as animações ficam numa biblioteca única, e todo agente humanoide usa a mesma.

**Regras de animação (proposta minha, para validar no primeiro personagem):**

- Todo agente humanoide usa o mesmo esqueleto e a mesma biblioteca. Assim, 30 agentes não exigem 30 conjuntos de animações.
- Conjunto mínimo por agente (os 10 da aba Qualidade e referências): parado, andar, correr, esquiva, ataque corpo a corpo, ataque à distância, levar dano (leve e pesado), cair, ser levantado e morrer. Mais usar gás e as animações da classe.
- Nomes em letras minúsculas com sublinhado (ex.: `idle`, `run`, `attack_basic`). Animações de movimento sempre no lugar, e o movimento vem do código.
- Animações de ataque e de gás têm marcas de tempo no código (início do golpe, momento do dano, fim), para o dano acertar no quadro certo.
- Cada animação tem duração e se repete ou não: movimento repete, ataque e morte não.

**Kill cam:** o Tripo não traz animações de morte engraçadas por inimigo. A proposta é montar a kill cam com o corpo do agente virando boneco físico (ragdoll), mais efeitos de partícula e pedaços de gore cartunesco, mais uma animação curta do inimigo que matou. Isso reduz muito o trabalho de animar à mão. A confirmar no protótipo.

**Limite conhecido:** o Tripo promete malha limpa, mas pode precisar de correção no Blender (pesos, escala, orientação dos ossos). A decisão de quando parar de corrigir e regerar o modelo fica para o primeiro personagem.

## Codex e geração de imagem: onde cada IA entra

O Codex tem geração de imagem embutida, baseada no GPT Image. Como o GAS é 3D, o uso certo é criar as imagens que alimentam o Tripo3D e o visual do jogo, não sprites animados. A comunidade relata que o GPT Image não é consistente o bastante para sprite sheets, e que gerar quadro a quadro funciona melhor do que a folha inteira de uma vez.

| Tarefa | Quem faz | Por quê |
| --- | --- | --- |
| Conceito e vista frontal em T-pose dos personagens | Codex (imagem) | Vira a imagem de entrada do Tripo3D |
| Estilo visual, paleta, referências de humor | Codex (imagem) | Itera rápido até você aprovar o look |
| Ícones de itens, poderes, interface e logo | Codex (imagem) | Imagem 2D estática, o ponto forte |
| Modelo 3D, esqueleto e animações base | Tripo3D | Gera o personagem jogável |
| Código do jogo (GDScript), testes, cenas | Claude ou Codex, um por tarefa | Os dois leem o mesmo AGENTS.md |
| Decisões de design e documentação (GDD) | Claude, com você | Onde a conversa e a pesquisa ficam |

**Regras para usar duas IAs sem bagunça (proposta):**

- Um único arquivo de regras, o AGENTS.md. O Claude Code lê o CLAUDE.md, então esse arquivo só aponta para o AGENTS.md, e as duas IAs seguem as mesmas regras.
- Uma IA por tarefa e cada tarefa numa ramificação (branch) do Git, para uma não sobrescrever a outra.
- Imagens geradas ficam em pasta própria, com o prompt usado salvo ao lado, para refazer no mesmo estilo.
- Para fundo transparente, a abordagem usada pela comunidade é gerar sobre uma cor chave (como magenta) e remover depois.

**Importante sobre o estilo:** gere sempre uma folha de referência de estilo (paleta, proporção chibi, nível de detalhe) e envie junto em todo pedido de personagem novo. Isso mantém o time inteiro parecendo do mesmo jogo.

## Regras para a IA trabalhar bem e como dar detalhes

Você notou certo: quanto mais detalhe, mais a IA acerta. A pesquisa aponta o mesmo caminho, a especificação escrita é o item principal e o código é consequência. O truque é escrever os detalhes uma vez, em arquivos, em vez de repetir em toda conversa.

**Arquivos que a IA lê em toda sessão:**

- **AGENTS.md** (curto, de preferência abaixo de 100 linhas): como rodar o jogo e os testes, a estrutura de pastas, as regras de código do projeto e o que nunca fazer. Foque no que a IA não tem como adivinhar.
- **CLAUDE.md:** só uma linha apontando para o AGENTS.md, para não ter regras duplicadas.
- **Este GDD**, dividido em arquivos curtos por assunto (gás, combate, loja, arte), para a IA ler só o que a tarefa pede.
- **Lista de tarefas** (tasks.md) com uma tarefa por vez e o critério de pronto de cada uma.

**Regras que vão no AGENTS.md (proposta):**

1. Godot 4 apenas. Não usar nomes antigos do Godot 3, porque as IAs erram muito nisso (por exemplo, `KinematicBody` virou `CharacterBody3D`).
2. A lógica do jogo não conhece a parte visual. Isso garante o co-op e os testes.
3. Números de equilíbrio (dano, custo do gás, preços) ficam em arquivos de dados, nunca no código.
4. Toda regra nova de jogo vem com um teste. Antes de dizer que terminou, a IA roda os testes e mostra o resultado.
5. Uma mudança por vez, sem refatorar o que não foi pedido.
6. Nada de baixar nem instalar coisas sem avisar. Chaves de API ficam em variável de ambiente ou em arquivo .env fora do Git, nunca no código nem no chat. O jogo não faz babysitting: sem telas de confirmação (“tem certeza?”), sem avisos e sem pop-ups explicativos. Textos do jogo diretos e curtos, sem fórmulas do tipo “é X, não é Y”.
7. Nomes de arquivos, animações e nós seguem o padrão do projeto (minúsculas com sublinhado).

**Modelo de pedido para a IA (copie e preencha):**

```markdown
Objetivo: o que deve existir no jogo ao final, em uma frase.
Por que: o que isso muda para quem joga.
Contexto: arquivos e seções do GDD que valem para esta tarefa.
Regras: números e comportamentos exatos (ex.: o gás custa 10% da vida máxima).
Não fazer: o que fica fora desta tarefa.
Como provar que está pronto: testes que devem passar e o que eu devo ver rodando.
Entrega: arquivos criados ou alterados e um resumo curto.
```

**Para pedir personagem ao Tripo:** assunto primeiro, depois estilo, depois restrições técnicas. Exemplo de estrutura: agente do GAS, uniforme preto, máscara de gás, proporção chibi, T-pose, baixa contagem de polígonos, uma peça só, fundo branco, luz difusa.

**Como pedir ajustes:** descreva o que viu e o que esperava, em vez de só dizer que está errado. Uma frase como “o ataque acerta antes da animação terminar, deveria acertar no meio” vale mais do que “está estranho”.

## Licenças, classificação etária e riscos

Estes pontos surgiram na revisão e mudam o que dá para publicar.

- **Tripo3D e uso comercial:** o plano gratuito é de uso não comercial, e os direitos comerciais só vêm com plano pago (a página de preços citada em fontes do próprio Tripo lista o Pro por cerca de US$ 19,90 por mês; confirmar o valor atual). As páginas do Tripo se contradizem sobre o plano grátis (algumas falam em licença CC BY com crédito, os Termos reservam os direitos ao Tripo), então trate o grátis como não liberado. Modelos de teste feitos no grátis não entram na versão publicada: regerar num plano pago e guardar uma cópia dos Termos da data da geração.
- **Mixamo:** nos fóruns da Adobe, a resposta repetida é que animações e personagens podem ir em jogo comercial se estiverem embutidos e não forem vendidos isolados. Isso vem de comunidade, não dos Termos. Conferir os Termos atuais da Adobe, incluindo regras sobre IA, antes de usar.
- **Imagens do Codex:** os Termos de Uso da OpenAI dizem que, entre você e a OpenAI e na medida que a lei permite, você é dono do resultado gerado. Não achei termos específicos para imagens geradas no Codex. Se imagem gerada por IA tem direito autoral é um ponto que a lei ainda não resolveu, então a arte final dos agentes e dos heróis deve passar por ajuste humano e não depender de só uma imagem pronta. Confirmar os Termos vigentes no dia da publicação.
- **Personagens originais:** os heróis licenciados e o visual dos agentes não podem copiar personagens existentes (DC, Marvel, Darth Vader). Inspiração é ok; silhueta, nome e símbolos precisam ser próprios.
- **Classificação etária:** violência cômica de desenho animado cabe na faixa mais baixa do PEGI. Gore com entranhas tende a empurrar o jogo para a faixa 17+ no Google Play e na App Store. A classificação sai de um questionário (IARC) e pode mudar por região; respostas incorretas podem tirar o app da loja.
- **Co-op local no celular:** uma tela de celular não comporta vários jogadores com toque. O local fica para PC com controles ou para celulares na mesma rede Wi-Fi.
- **Botões demais na tela:** ataque, esquiva, habilidade, gás e ordens aos aliados disputam o mesmo polegar. Mira automática e teste de controles em aparelho real já na etapa 2.
- **Renderizador no celular:** escolher o método Mobile (Vulkan/Metal, aparelhos de cerca de 2018 em diante) ou Compatibility (mais aparelhos, menos recursos). Decisão depende do aparelho mais fraco que queremos atender.
- **Testes:** escolher um só entre GUT e gdUnit4, sem misturar, e conferir no dia 1 se roda na 4.8.
- **Sincronização de rede no Godot:** o sincronizador funciona em mão única, na direção definida pela autoridade do nó, e erros de autoridade costumam falhar sem mensagem. Inimigos e aliados de IA precisam nascer no host. Isso vai para o AGENTS.md.

## Fontes

Consultadas em 21/12/2026. As fontes das seções Fatos confirmados, Origem dos assets, Passo a passo e Revisão do plano ficam em link ao lado de cada afirmação, dentro das próprias seções.

- [Godot AI, servidor MCP (README)](https://raw.githubusercontent.com/hi-godot/godot-ai/main/README.md)
- [Godot Forge, servidor MCP e erros comuns de IA com GDScript](https://raw.githubusercontent.com/gregario/godot-forge/main/README.md)
- [Tripo: API de rigging automático](https://developers.tripo3d.com/en/docs/animations-rig.md)
- [Tripo: tipos de esqueleto no nó do ComfyUI](https://docs.comfy.org/built-in-nodes/TripoRigNode)
- [Tripo Animate: até 5 animações predefinidas](https://wavespeed.ai/docs/docs-api/tripo3d/animate)
- [Tripo: guia de prompts](https://www.tripo3d.ai/help/features/tripo-ai-prompt-guide-best-practices-and-templates-for-3d-models)
- [Godot: retargeting de esqueletos 3D](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)
- [Godot: otimização de 3D](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html)
- [Godot 4 no celular: renderizador Mobile e teste em aparelho real](https://gtstu.com/godot-4-optimize-android-ios/)
- [Godot 4.8: lançamento em 10/12/2026](https://www.warp2search.net/story/godot-48-stable-release-putting-all-the-pieces-together-lands-december-10-2026/)
- [Godot: versões 4.7.x](https://godotengine.org/blog/index.html)
- [Multiplayer no Godot sem servidor próprio: opções](https://ziva.sh/blogs/godot-multiplayer-without-server)
- [Godot: limitação de NAT punch-through](https://godotengine.org/qa/89831/connection-between-clients-that-know-each-others-public-ips)
- [Codex e geração de sprites com GPT Image (comunidade OpenAI)](https://community.openai.com/t/developing-sprite-sheets-with-gpt-image-2/1379831)
- [Skill de imagem do Codex](https://tessl.io/registry/skills/github/jscraik/Agent-Skills/imagegen)
- [Protótipo e fatia vertical: o que construir primeiro](https://bugnet.io/blog/vertical-slice-vs-prototype-what-to-build-first)
- [Testes no Godot: GUT e gdUnit4 pela linha de comando](https://forum.godotengine.org/t/automate-unit-tests-and-game-testing/144018)
- [AGENTS.md: guia](https://www.augmentcode.com/guides/how-to-build-agents-md)
- [Como escrever uma boa especificação para agentes de IA](https://addyosmani.com/blog/good-spec/)

### Fontes da pesquisa de referências, polimento e regras por área

Consultadas em 21/12/2026. Os links ficam também ao lado de cada regra na aba Qualidade e referências.

- [Lin et al.: o que define a sensação de impacto](https://arxiv.org/abs/2208.06155)
- [Guia público de VFX do League of Legends](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf)
- [Game Developer: 50 armas do Dead Cells](https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive)
- [Game Developer: 12 princípios de animação em jogos](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games)
- [Game Developer: cancelamento de animação (God of War)](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- [Game Developer: telegraph de ataques inimigos](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
- [Gamineai: hit stop e quadros de borrão](https://gamineai.com/blog/pixel-art-combat-fx-hitstop-smear-frames-impact-timing-2026)
- [Gamineai: auditoria de telegraph em chefes top-down](https://gamineai.com/blog/enemy-telegraph-shape-language-top-down-boss-fights-fast-visual-consistency-audit-2026)
- [Game Juice: hit stop](https://gamejuice.pages.dev/articles/hit-stop-frame-trick)
- [Epic: avisos de área de chefe (Mythforge)](https://forums.unrealengine.com/t/mythforge-games-boss-aoe-indicators-vfx/2861377)
- [Path of Exile: clareza visual](https://www.pathofexile.com/forum/view-thread/3598854)
- [Epic: sangue e VFX em Let Them Come](https://www.unrealengine.com/tech-blog/optimizing-blood-and-vfx-systems-in-ue5-for-let-them-come-onslaught)
- [Unity: Projekt Z, fidelidade e desempenho](https://unity.com/en/resources/314-arts-projekt-z-beyond-order)
- [Gutbox: sistema de desmembramento simples](https://luzemrik.itch.io/gutbox/devlog/475023/some-info-on-the-gore-tech)
- [Epic: design para celular no Fortnite](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite?lang=en-US)
- [Apple: controles de jogo](https://developer.apple.com/design/human-interface-guidelines/game-controls.md)
- [Game Developer: som de shooters mobile](https://gamedeveloper.com/audio/sound-of-mobile-shooter-games)
- [A Sound Effect: mixagem de jogos](https://www.asoundeffect.com/game-audio-mixing-demystified/)
- [Mighty Bear: áudio mobile](https://medium.com/mighty-bear-games/quick-tips-for-mobile-game-audio-success-eac6b5f38bd9)
- [Game Tyrant: monstros legíveis num relance](https://gametyrant.com/news/why-great-video-game-monsters-are-recognizable-at-a-glance)
- [Package Party: jogadores se reconhecerem na tela](https://pandaqi.itch.io/package-party/devlog/105418/14-players-and-how-they-want-to-see-themselves)
- [PC Gamer: fogo amigo no Helldivers 2](https://www.pcgamer.com/au/helldivers-2-friendly-fire/)
- [GDC Vault: Keep Talking and Nobody Explodes](https://gdcvault.com/play/1023113/contactUs)
- [GDC Vault: controles do Brawl Stars](https://gdcvault.com/browse/gdc-19/play/1025751)
- [Superjump: Overcooked e trabalho em equipe](https://superjumpmagazine.com/overcooked-how-design-creates-teamwork)
- [Game Developer: Nidhogg 2 troca o minimalismo](https://gamedeveloper.com/design/why-i-nidhogg-2-i-ditches-the-minimalism-of-the-original)
- [Gaming on Phone: Bunker Alfa em Last Day on Earth](https://gamingonphone.com/guides/last-day-on-earth-bunker-alfa-guide)

## Fatos confirmados e primeiros passos (escopo completo, sem pressa)

Decisão do dono do projeto: nada fica de fora e não há pressa. Esta seção separa o que foi confirmado em fonte do que só se resolve testando. Nada abaixo é suposição: o que não tem fonte está marcado como teste.

### O que foi confirmado

| Assunto | Fato | Fonte |
| --- | --- | --- |
| Tripo3D e API | A API do Tripo cobre geração, textura, conversão de formato, retopologia, segmentação, rigging e animação. A animação recebe um modelo já com esqueleto (normalmente vindo do Auto Rig) e processa até 5 animações por lote. O esqueleto aceita nomes de ossos do Tripo ou do Mixamo. | [AWS Marketplace](https://aws.amazon.com/marketplace/pp/prodview-hwlbvx7vubh7c), [Tripo: animação](https://developers.tripo3d.com/en/models/animation), [Tripo: rig](https://developers.tripo3d.com/en/models/rig) |
| Tripo3D e licença | Plano grátis: uso comercial só com crédito e a propriedade fica com o Tripo. Planos pagos: uso comercial completo quando o modelo está privado, e o usuário é dono do resultado. Dados de plano pago não treinam o modelo. A API também inclui uso comercial, a US$ 1 por 100 créditos. | [Tripo: preços e créditos](https://www.tripo3d.ai/product-doc/getting-started/pricing-credits), [Tripo: uso comercial](https://www.tripo3d.ai/blog/commercial-use-ai-3d-models) |
| Custo do Tripo | O próprio Tripo estima um pipeline completo de geração até rigging em cerca de US$ 0,20 a 0,25 por asset. Um provedor terceiro cobra US$ 0,30 pelo rig e US$ 0,12 por animação. | [Tripo: blog de APIs](https://www.tripo3d.ai/blog/3d-model-generation-apis-for-game-development-pipelines), [WaveSpeed](https://wavespeed.ai/models/tripo3d/animate) |
| Mixamo | Gratuito, sem API, só para humanoides. Personagens e animações podem ser usados sem royalties em projetos pessoais, comerciais e sem fins lucrativos, incluindo jogos. Os Termos adicionais proibem usar o serviço ou o que sai dele para criar, treinar, testar ou melhorar sistemas de IA. Não distribuir os arquivos brutos. | [Adobe: FAQ](https://helpx.adobe.com/lv/creative-cloud/faq/mixamo-faq.html), [Adobe: termos adicionais](https://wwwimages2.adobe.com/content/dam/cc/en/legal/servicetou/Mixamo-Addl-Terms-en_US-20210623.pdf), [Tripo: blog](https://www.tripo3d.ai/blog/3d-model-generation-apis-for-game-development-pipelines) |
| Imagens da OpenAI | Pelos Termos de Uso, você é dono do resultado na medida que a lei permite. Os termos proibem dizer que o resultado foi feito por humano quando não foi. | [OpenAI: termos](https://www.openai.com/terms) |
| Testes no Godot | O Godot 4 roda sem janela com a opção de linha de comando para isso. O GUT roda por comando nesse modo e exporta resultado em formato JUnit. O gdUnit4 também roda por linha de comando e gera relatório, mas seu executor recusa o modo sem janela por padrão porque eventos de entrada simulados não funcionam nele. | [helpmetest](https://helpmetest.com/blog/godot-ci-cd-testing/), [GUT: CLI](https://tessl.io/registry/testland/godot-gut-tests/files), [gdUnit4](https://github.com/MikeSchulze/gdUnit4), [Godot Testing](https://www.skillsdirectory.com/skills/affaan-m-godot-testing-ecc) |
| Renderizador | A documentação do Godot diz: Compatibility roda em hardware sem suporte a RenderingDevice, é o indicado para celulares mais antigos e é o mais rápido em cenas simples quando não se precisa de recursos avançados. Mobile é indicado para celulares novos, tem mais recursos e recebe os novos recursos antes. | [Godot: renderizadores](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [Godot 4.4](https://docs.godotengine.org/en/4.4/tutorials/rendering/renderers.html) |
| Servidores MCP do Godot | O godot-mcp de IvanMurzak é um addon em C# e monta o assembly C# antes de carregar, então não combina com o projeto só em GDScript. Servem de candidatos: godot-ai (mais de 120 operações, funciona com Claude Code e Codex), Beckett (um único script GDScript, roda o jogo, tira captura e compara imagens), godot-mcp-enhanced (roda e verifica com análise de erros, captura de tela) e godot-mcp-runtime (captura, entrada e leitura da tela com o jogo rodando). | [Godot-MCP (IvanMurzak)](https://raw.githubusercontent.com/IvanMurzak/Godot-MCP/main/README.md), [godot-ai](https://docsearch.algolia.com/mcp/docs/repo/hi-godot/godot-ai), [Beckett](https://forum.godotengine.org/t/beckett-zero-sidecar-mcp-server-for-godot-4-2-the-ai-sees-and-optionally-playtests-your-game/141177.md), [godot-mcp-enhanced](https://cdn.jsdelivr.net/npm/godot-mcp-enhanced@0.33.1/README.en.md), [godot-mcp-runtime](https://mcpservers.org/tr/servers/erodenn/godot-mcp-runtime) |

### O que só se resolve testando (sem deduzir)

- **Tripo e o conjunto mínimo de animações:** o Tripo aplica até 5 animações predefinidas por lote e o Mixamo não tem API. O conjunto mínimo do jogo tem 10 animações. Teste: quais delas o Tripo cobre, quais ficam para Mixamo manual com retargeting no Godot, e quais precisam ser feitas na mão. Só o primeiro personagem real responde isso.
- **Qual teste usar (GUT ou gdUnit4) na 4.8:** a pesquisa não confirmou suporte à 4.8 em nenhum dos dois. Teste: instalar o GUT, rodar um teste de exemplo sem janela na 4.8 e, se falhar, repetir com o gdUnit4. O GUT entra primeiro porque tem comando sem janela documentado.
- **Renderizador:** Mobile ou Compatibility depende do aparelho mais fraco que o jogo precisa atender, que ainda não foi escolhido. Teste: o mesmo protótipo de cubos medido nos dois renderizadores no celular escolhido.
- **Servidor MCP:** os candidatos acima mudam rápido. Teste: o mesmo pedido (abrir cena, rodar, devolver erro, capturar tela) em cada um, e escolher o que cumprir sem falhar.
- **Sensação de golpe, leitura no celular e todos os números das regras de qualidade:** só o protótipo mostra.

### Primeiros passos, em ordem

1. **Decisões que só o dono do projeto toma:** qual celular Android será o de teste e o aparelho mais fraco aceito; contratar plano pago do Tripo e informar a chave de API; conta no GitHub. Sem isso, o renderizador e a geração de personagem ficam bloqueados.
2. **Base do projeto:** Git, AGENTS.md, Godot 4.8 fixado, estrutura de pastas, um teste de exemplo rodando sem janela e um APK vazio instalado no celular de teste.
3. **Escolha do servidor MCP**, pelo teste acima, com o projeto já existindo.
4. **Protótipo de combate com cubos** (câmera isométrica, toque e teclado, mira automática, fogo amigo com laser de aviso), já com as regras de golpe e telegraph da aba Qualidade. Medir os dois renderizadores. Porta: divertido por 10 minutos e a 60 quadros por segundo no celular de teste.
5. **Núcleo de regras e dados:** gás, poderes, vida máxima, tipos de corpo, loja, mortes e recrutas, subida de grau, tudo em arquivos de dados e com testes.
6. **Primeiro personagem real** pelo fluxo completo do Tripo ao Godot, respondendo o teste das animações.
7. **Os cinco números e os agentes de IA** com seus kits, depois os caminhos de habilidade.
8. **Bunker e missão completa:** salas, contratempos, módulos de equipe, inimigos, capangas, vilão, heróis controlados pela IA e kill cams. Primeiro a missão F para E em solo.
9. **Escada de equipes (E até A), Meteoro e mais missões.**
10. **Co-op local, depois co-op online.**
11. **Acabamento:** áudio, mais kill cams, equilíbrio, classificação etária, privacidade e publicação.

Regra herdada deste doc: nunca duas etapas ao mesmo tempo, e cada porta só abre com o que a anterior prometeu já funcionando.

## Origem dos assets (decidido)

O dono do projeto usará assets prontos do **Kenney** (nome escrito como “Kane” na mensagem; confirmado pelo dono) porque o jogo é chibi e o estilo combina. O que o Kenney não tiver sai do **Tripo3D** ou do **Blender**.

| Origem | Uso no jogo | Fato confirmado | Fonte |
| --- | --- | --- | --- |
| Kenney | Cenário do bunker, props e o que já existir pronto | Todos os assets das páginas dele são de domínio público (CC0), liberados para projetos comerciais. Atribuição não é obrigatória; o logo dele não pode ser usado. | [Kenney: suporte](https://kenney.nl/support) |
| Tripo3D | Personagens e criaturas que não existirem prontos (agentes, monstros, vilões, heróis) | Plano pago dá uso comercial completo com o modelo privado. Mesmos termos da seção de fatos acima. | [Tripo: preços e créditos](https://www.tripo3d.ai/product-doc/getting-started/pricing-credits) |
| Blender | Ajustes, modelagem do que faltar, limpeza de malha, retarget de animação | O que você cria no Blender, incluindo os arquivos .blend, é propriedade sua. A licença GPL vale para o programa, não para a arte. | [Blender: software livre](https://www.blender.org/?p=658), [Blender: manual](https://www.blender.org/manual/en/getting_started/about/license.html) |

### Ordem de escolha por item

1. Existe pronto no Kenney e combina com o estilo: usar e anotar o nome do pacote.
2. Não existe: gerar no Tripo.
3. O Tripo não acerta ou precisa de ajuste: Blender.

### Regras de organização

- Cada asset entra em uma lista de origem (nome, origem, pacote ou prompt, data) guardada no projeto, para a tela de créditos e para a classificação etária.
- Pasta separada por origem, assim dá para trocar um asset sem mexer nos outros.
- O logo do Kenney não entra no jogo.

### Só o teste responde

- Se o estilo do Kenney e o dos personagens do Tripo convivem na mesma cena. Teste: um agente do Tripo dentro de uma sala do Kenney, na câmera isométrica, no celular de teste, antes de produzir o resto.
- Quais pacotes do Kenney cobrem o bunker (corredores, elevador, salas técnicas). Teste: listar os pacotes de 3D dele e marcar o que serve, olhando um por um.

## Passo a passo: do setup até o primeiro código

Este passo a passo detalha os itens 1 a 4 da lista de primeiros passos acima. Cada etapa tem uma porta: só se avança com ela cumprida. O que vem de fonte tem link. O que só o teste responde está marcado como **teste**. O que é proposta minha está marcado como **proposta**.

### Etapa 0: decisões do dono do projeto (nada começa sem elas)

| Decisão | Por que trava o resto |
| --- | --- |
| Qual celular Android será o de teste, e qual é o aparelho mais fraco aceito | A documentação do Godot diz que o Compatibility é para aparelhos mais antigos e o Mobile é para os novos. O renderizador pedido na criação do projeto depende disso. |
| Onde o código será escrito e rodado (decidido: no computador do dono) | Neste chat a rede do terminal está desligada, então aqui não dá para instalar o Godot nem chamar a API do Tripo. O Godot e a chave do Tripo precisam de um ambiente com rede e com o projeto no computador. |
| Plano pago do Tripo e a chave de API | Sem plano pago não há uso comercial (ver fatos acima). A chave vai em variável de ambiente ou .env fora do Git, nunca no código nem no chat. |
| Conta no GitHub e se o repositório é privado | Guarda o histórico e o Git LFS. |

**Porta:** o celular de teste, o plano do Tripo, a conta do GitHub e o sistema do computador (decidido: Windows) respondidos e anotados aqui. O local do código já está decidido.

### Etapa 1: preparar o computador

1. **Godot 4.8 estável, versão padrão (não a .NET).** O Godot 4.8 saiu como estável em [10 de dezembro de 2026](https://phoronix.com/news/Godot-4.8-Released). A versão .NET só serve para C#, e o 4.8 exige o .NET 10 para C# ([fonte](https://hwbusters.com/news/godot-4-8-brings-texture-streaming-to-rein-in-vram-and-makes-net-10-mandatory-for-c-projects/)). Como o projeto é só GDScript, a padrão basta.
2. **Git e Git LFS.**
3. **Para exportar Android pelo editor do computador:** o manual recomenda o [JDK 17](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_android.html) (versões mais novas também funcionam) e o Android SDK com plataforma-tools, build-tools, plataforma e ferramentas de linha de comando. Na documentação mais recente os números são [Platform-Tools 35.0.0, Build-Tools 35.0.1 e Platform 35](https://docs.godotengine.org/de/4.x/tutorials/export/exporting_for_android.html). O 4.8 traz [configuração automática do SDK do Android](https://linuxiac.com/godot-4-8-game-engine-released-with-texture-streaming-native-3d-trails/). **Teste:** seguir a página de exportação para Android da versão 4.8 e usar os números dela, porque as versões acima podem ter mudado.
4. **Celular de teste** com o modo de desenvolvedor ligado, para instalar o APK.
5. **Blender** instalado (ver origem dos assets).

**Porta:** `godot --version` mostra 4.8, `git lfs version` responde e o Android SDK é encontrado pelo editor.

### Etapa 2: criar a pasta do projeto

1. Criar o projeto pelo gerenciador de projetos do Godot, em uma pasta com nome em snake\_case, por exemplo `gas`. O manual recomenda [snake\_case para pastas e arquivos](https://docs.godotengine.org/en/4.4/tutorials/best_practices/project_organization.html) para evitar problemas de maiúsculas e minúsculas depois da exportação no Windows.
2. No diálogo de novo projeto, escolher **Git** nos metadados de controle de versão. Isso cria o [.gitignore e o .gitattributes na raiz](https://docs.godotengine.org/en/4.8/tutorials/best_practices/version_control_systems.html), com a pasta `.godot/` ignorada e o final de linha LF forçado.
3. Escolher o renderizador conforme o celular da Etapa 0 (**proposta:** Mobile se o aparelho aceitar Vulkan, Compatibility se não). A troca depois é possível, mas o manual avisa que [passar de ou para o Compatibility exige mais ajustes](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html) que trocar entre Mobile e Forward+. **Teste** da Etapa 5 confirma.

**Proposta de estrutura de pastas**, seguindo a regra do manual de agrupar os assets [o mais perto possível das cenas](https://docs.godotengine.org/en/4.8/tutorials/best_practices/project_organization.html), com código de terceiros em `addons/`:

- `gas/project.godot`, `AGENTS.md`, `CLAUDE.md`, `README.md`, `.gitignore`, `.gitattributes`
- `agents/`: cenas e scripts dos agentes 1 a 5
- `enemies/`: monstros, capangas, vilão
- `heroes/`: Shark, Quickstep, Meteoro (controlados pela IA)
- `levels/`: bunker, salas, elevador, andares
- `systems/`: gás, combate, revive, fogo amigo, módulos
- `ui/`: interface e controles de toque
- `data/`: poderes, números e lojas em arquivos de dados
- `audio/`
- `third_party/`: Kenney e outros assets prontos, uma pasta por pacote
- `addons/`: plugins (GUT, MCP)
- `tests/`
- `docs/`: com `.gdignore`; GDD exportado e lista de origem dos assets
- `art_source/`: com `.gdignore`; .blend e saídas brutas do Tripo (Git LFS)
- `tools/`: com `.gdignore`; scripts do Tripo e do pipeline

* `references/`: com `.gdignore`; as imagens de referência visual do jogo (lista na seção Imagens de referência abaixo), em Git LFS

O arquivo vazio `.gdignore` em `docs/`, `art_source/` e `tools/` impede o Godot de importar o que não é do jogo, como [o manual descreve](https://docs.godotengine.org/en/4.4/tutorials/best_practices/project_organization.html). No Windows, o nome do arquivo precisa de um ponto no começo e outro no fim (`.gdignore.`), e o Windows tira o último.

**Porta:** o projeto abre no editor sem erro e a estrutura de pastas existe.

### Etapa 3: Git, LFS e GitHub

1. `git init` e **ligar o Git LFS antes do primeiro commit**. A documentação do Godot avisa que o LFS deve estar configurado [antes de enviar arquivos](https://docs.godotengine.org/pt-br/4.x/tutorials/best_practices/version_control_systems.html), porque mover arquivos já enviados para o LFS depois é trabalhoso.
2. Marcar no `.gitattributes` os formatos pesados (modelos, texturas, áudio, .blend). **Proposta:** `*.glb *.fbx *.blend *.png *.wav *.ogg`.
3. Segredos: o Godot 4.1 em diante [não guarda credenciais no export\_presets.cfg](https://docs.godotengine.org/pt-br/4.x/tutorials/best_practices/version_control_systems.html). Para as chaves do keystore de exportação, o Godot lê [variáveis de ambiente](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) como `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`. A chave do Tripo também fica em variável de ambiente. Colocar `.env` no `.gitignore`.
4. Primeiro commit, repositório privado no GitHub, envio.

**Porta:** `git status` limpo, um clone novo em outra pasta abre o projeto, e `.env` e `.godot/` não estão no repositório.

### Etapa 4: AGENTS.md e regras do projeto

O AGENTS.md é um arquivo Markdown na raiz que [diz aos agentes de código como trabalhar no projeto](https://addyosmani.com/agents/15-agents-md/). A orientação oficial [não define seções obrigatórias](https://aaif.io/blog/writing-an-effective-agents-md) e vale mais o que o agente não adivinha sozinho do que regras gerais. O padrão recomendado é AGENTS.md como fonte única e um CLAUDE.md curto [apontando para ele](https://dev.to/mudassirworks/one-agentsmd-for-every-coding-agent-stop-maintaining-claudemd-and-geminimd-separately-34g4).

Conteúdo do AGENTS.md deste projeto (**proposta**, tirado das decisões já tomadas):

- O que é o jogo em cinco linhas e onde está o GDD.
- Godot 4.8, GDScript, nada de C#.
- Comandos: abrir, rodar, rodar testes sem janela, exportar APK.
- Estrutura de pastas e a regra snake\_case.
- Regras de qualidade resumidas (golpe, telegraph, cores de efeito: vermelho perigo do inimigo, roxo gás, azul gelo cura e tecnologia, amarelo dano do jogador).
- Regras de linguagem do dono: sem aviso explicativo, sem pergunta de confirmação, sem texto de jogo corporativo.
- Segredos: chaves só em variável de ambiente, nunca no código.
- Origem dos assets: todo asset novo entra na lista em `docs/`.
- Uma etapa por vez e a porta de cada uma. Entram também as 7 regras da seção Regras que vão no AGENTS.md e, da revisão do plano, os itens 3 (tipagem), 4 (comando check), 8 (armadilhas do Godot 3 para o 4) e 9 (tarefas pequenas), mais o nome de cada variável de ambiente, sem o valor.

**Porta:** um agente novo, sem contexto do chat, consegue dizer só pelo AGENTS.md o que o projeto é, como rodar e o que não fazer.

### Etapa 5: testes, servidor MCP e primeiro APK vazio

1. **GUT primeiro.** Tem [comando documentado sem janela e saída JUnit](https://tessl.io/registry/testland/godot-gut-tests/files). Instalar em `addons/`, escrever um teste que só confere 1 + 1 e rodar com `--headless`. **Teste:** funciona na 4.8? Se falhar, repetir com o gdUnit4, que [também roda por linha de comando](https://github.com/MikeSchulze/gdUnit4), lembrando que o executor dele recusa o modo sem janela por padrão.
2. **Servidor MCP.** Rodar o mesmo pedido (abrir a cena, rodar, devolver erros, capturar a tela) nos candidatos [godot-ai](https://docsearch.algolia.com/mcp/docs/repo/hi-godot/godot-ai), [Beckett](https://forum.godotengine.org/t/beckett-zero-sidecar-mcp-server-for-godot-4-2-the-ai-sees-and-optionally-playtests-your-game/141177.md), [godot-mcp-enhanced](https://cdn.jsdelivr.net/npm/godot-mcp-enhanced@0.33.1/README.en.md) e [godot-mcp-runtime](https://mcpservers.org/tr/servers/erodenn/godot-mcp-runtime). Escolher o que cumprir sem falha e instalar só esse.
3. **APK vazio no celular.** Cena com um cubo, exportar para Android seguindo o [manual 4.8](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html) (modelo de exportação do Godot, caminhos do SDK e do JDK nas configurações do editor, keystore de debug) e instalar no celular de teste.

**Porta:** um teste passa sem janela, o MCP escolhido roda e captura a tela, e o cubo aparece no celular. A revisão do plano (seção abaixo) acrescenta a esta etapa o gdtoolkit, o comando check e o gancho do Claude Code, na ordem GUT, gdtoolkit, check, gancho, MCP, APK vazio. A porta inclui o check reprovar um erro de sintaxe plantado.

### Etapa 6: o primeiro código

O primeiro código real é o início do protótipo de combate com cubos (item 4 da lista de primeiros passos). Ordem dentro dele, uma coisa por vez, cada uma com commit e teste onde houver regra:

1. Cena do bunker de teste: chão, paredes de cubos, câmera isométrica com ângulo de 30 a 45 graus (ponto de partida da aba Qualidade).
2. Agente-cubo se movendo com teclado e com stick virtual flutuante no toque, ambos pelo mesmo mapa de ações de entrada.
3. Anel no chão e marcador do agente do jogador (regra de leitura).
4. Um golpe com os três tempos: início, ativo e recuperação, mais pausa de impacto e tremor de câmera, usando os números da aba Qualidade como primeiro valor.
5. Um inimigo-cubo com aviso de ataque no chão (contorno e preenchimento que mostra o tempo).
6. Mira automática no celular e laser de aviso do fogo amigo.
7. Medir quadros por segundo no celular de teste, nos dois renderizadores.

**Porta final da etapa:** divertido por 10 minutos sozinho, a 60 quadros por segundo no celular de teste. Se não passar, volta para o item que falhou e não se avança para o núcleo de regras e dados.

### Em aberto desta seção

- Os números exatos do Android SDK na 4.8 (conferir no manual 4.8 na hora).
- Se o GUT roda na 4.8.
- Qual servidor MCP fica.
- Mobile ou Compatibility.
- Sistema do computador: Windows (informado). O comando check será em PowerShell.
- A lista de formatos do Git LFS é proposta minha e não foi confirmada por fonte.

## Revisão do plano: facilitar o trabalho da IA

Objetivo: a IA escreve o jogo em tarefas pequenas, vê o próprio erro na hora e não precisa de você para dizer que quebrou. Cada mudança abaixo vem de fonte. O que depende de teste está marcado. O que é proposta minha também.

Nota do dono do projeto: a chave do Tripo e qualquer outra chave serão enviadas por ele direto para o ambiente do computador. Elas não entram em código, em arquivo do projeto nem no chat. O AGENTS.md só diz o nome da variável de ambiente.

### O que a pesquisa mostrou

| Fato | Fonte |
| --- | --- |
| No Godot quase tudo é texto legível: cenas (.tscn), recursos (.tres) e project.godot. O formato de texto é fácil para o controle de versão e para a IA ler e editar. | [Godot: formato TSCN](https://docs.godotengine.org/en/4.5/engine_details/file_formats/tscn.html), [DEV: por que a IA escreve melhor no Godot](https://dev.to/mistyhx/why-ai-writes-better-game-code-in-godot-than-in-unity-10hf) |
| Propriedades com valor padrão não são gravadas nos arquivos de cena. Comentários em .tscn e .tres são descartados quando o editor salva (dito na documentação da versão 3.6, a 4.x não repete a frase). | [Godot: TSCN](https://docs.godotengine.org/en/4.5/engine_details/file_formats/tscn.html), [Godot 3.6: TSCN](https://docs.godotengine.org/en/3.6/development/file_formats/tscn.html) |
| O formato 3D recomendado pelo Godot é o glTF 2.0, em texto (.gltf) ou binário (.glb). FBX funciona pela biblioteca ufbx. Importar .blend direto exige o Blender instalado e não existe nos editores de Android e web. | [Godot: formatos 3D](https://docs.godotengine.org/en/4.6/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html), [Godot: formatos 3D (4.x)](https://docs.godotengine.org/cs/4.x/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) |
| Tipagem estática no GDScript permite detectar mais erros sem rodar o código, melhora o autocompletar e usa instruções otimizadas quando os tipos são conhecidos. Existe também o sistema de avisos do GDScript. | [Godot 4.8: tipagem estática](https://docs.godotengine.org/en/4.8/tutorials/scripting/gdscript/static_typing.html), [Godot: sistema de avisos](https://docs.godotengine.org/en/3.5/tutorials/scripting/gdscript/warning_system.html) |
| O gdtoolkit tem linter (gdlint) e formatador (gdformat) para GDScript do Godot 4, com verificação em CI. Alternativas novas em Rust (gdstyle, gdck) se declaram jovens. | [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit), [gdck](https://docs.rs/crate/gdck/0.4.0), [gdstyle](https://docs.rs/crate/gdstyle/0.1.1/source/README.md) |
| Pela linha de comando o Godot tem `--headless`, `--import`, `--check-only` com `--script` e `--quit`. | [Godot: linha de comando](https://docs.godotengine.org/en/stable/getting_started/editor/command_line_tutorial.html) |
| Cuidado com falsos resultados: um projeto com erro de sintaxe pode terminar sem mensagem em `--import`; uma cena cujo script não compila roda como nó vazio; `--check-only` reprova scripts corretos que usam autoload; um teste que esquece o `await` imprime PASS. Medido por um usuário do fórum. | [Fórum Godot](https://forum.godotengine.org/t/things-that-exit-0-in-godot-4-headless-even-though-they-failed-measured-reproducible/145990) |
| O Claude Code pode usar um servidor de linguagem (LSP) para ver erros de tipo logo depois de cada edição. Isso não funciona em sessão na nuvem, só no computador. Existem plugins que ligam o Claude Code ao servidor de linguagem do Godot, que só responde com o editor aberto. | [Claude Code: inteligência de código](https://code.claude.com/docs/en/plugins/code-intelligence), [gdscript-lsp (bognari)](https://claudepluginhub.com/plugins/bognari-gdscript-lsp), [gdscript-lsp (Sods2)](https://purplejelly.itch.io/gdscript-lsp) |
| Ganchos (hooks) do Claude Code podem rodar uma checagem depois de cada Edit ou Write. | [cli-lsp-client](https://github.com/jgoz/cli-lsp-client) |
| Os modelos erram APIs do Godot 4 porque os dados de treino têm muito material do Godot 3 (por exemplo `deg2rad` no lugar de `deg_to_rad`, `Position2D` no lugar de `Marker2D`). O linter e os avisos não pegam API de versão errada. | [DEV: 7 chamadas que a IA erra](https://dev.to/ziva/7-godot-4-api-calls-your-ai-assistant-still-gets-wrong-3ep6), [Surmado](https://www.surmado.com/blog/ai-mistakes-in-godot-4-code), [Fórum Godot](https://forum.godotengine.org/t/what-are-the-best-practices-for-combining-godot-with-ai-assisted-code-generation/110307) |
| Um relato de projeto que tentou fazer um metroidvania inteiro só com IA concluiu que agentes servem para protótipos e tarefas pequenas, e que a IA não substitui saber GDScript. | [Fórum Godot: relato](https://forum.godotengine.org/t/post-mortem-of-my-failed-attempt-to-vibe-code-a-metroidvania-game/137567/1.md) |
| AGENTS.md não tem seções obrigatórias, e limites específicos do repositório valem mais do que conselho geral de código. | [AAIF](https://aaif.io/blog/writing-an-effective-agents-md) |

### Mudanças no plano

1. **Formatos de arquivo (proposta, baseada nos fatos acima).**
   - Modelos: sempre .glb com texturas dentro. O Tripo exporta GLB ou FBX, então fica GLB. O Mixamo só entrega FBX, então só entra se for preciso e passa pelo Blender antes.
   - Não importar .blend direto no jogo. O .blend fica em `art_source/` e o Blender exporta o .glb que o Godot importa.
   - Cenas e recursos sempre em texto (.tscn e .tres). Nada de .scn nem .res binário.
   - Dados do jogo (poderes de gás, números dos agentes, preços da loja, lista de contratempos) em arquivos .tres ou JSON dentro de `data/`, com um campo de nome por entrada. Assim a IA muda o número editando uma linha, sem abrir cena.
   - Sem comentários dentro de .tscn e .tres, porque o editor apaga. Notas ficam no GDScript e no AGENTS.md.
2. **Cenas pequenas e criadas pelo editor ou pelo MCP (proposta).** Uma cena por coisa (um agente, um monstro, uma sala). A IA edita à mão só trocas pequenas de valor. Para cenas novas e ligações de nós, usa o editor ou o servidor MCP. O manual do Godot sugere salvar uma cena e abrir o arquivo para entender o formato. **Teste:** a IA cria uma cena nova à mão no formato de texto e o Godot a abre sem erro. Se falhar, essa regra vira obrigatória.
3. **GDScript todo tipado (proposta).** Variável, parâmetro e retorno com tipo, sinais com tipo. Os avisos do GDScript ligados no projeto. **Teste:** achar a opção que transforma aviso em erro na 4.8 e ligar. Não confirmei o nome dela em fonte.
4. **Um comando de checagem só (proposta), `check`.** Ele roda em ordem: `godot --headless --import`, depois verificação de cada script, `gdformat --check`, `gdlint` e os testes do GUT. Ele não confia só no código de saída: lê a saída e reprova se aparecer `SCRIPT ERROR` ou `ERROR`, por causa dos falsos resultados medidos no fórum. O formato do arquivo do comando (shell ou PowerShell) depende do sistema do computador do dono. **Teste:** com um erro de sintaxe plantado, o `check` precisa reprovar.
5. **gdtoolkit como linter e formatador (proposta).** Instalação: `pipx install "gdtoolkit==4.*"`. É o mais antigo e a documentação dele cobre CI. Os de Rust (gdck, gdstyle) se descrevem como novos. **Teste:** rodar os dois no mesmo código antes de decidir.
6. **Ganchos do Claude Code (proposta).** Depois de cada edição de `.gd`, rodar a verificação rápida do script editado. Antes de encerrar uma tarefa, rodar o `check` completo. Assim a IA vê o erro na hora. **Teste:** o gancho dispara no seu computador.
7. **Servidor de linguagem do Godot ligado ao Claude Code (a testar).** Dá diagnóstico de tipo logo depois de cada edição, mas só responde com o editor do Godot aberto. Candidatos acima. Entra junto com a escolha do servidor MCP da Etapa 5, e a escolha leva em conta se o MCP já oferece diagnóstico.
8. **Bloco de armadilhas do Godot 4 no AGENTS.md (proposta).** Lista curta das trocas do Godot 3 para o 4 que a IA mais erra (os nomes de funções e de nós citados acima), mais a regra: antes de usar uma API que não aparece no código do projeto, consultar a documentação da versão 4.8. Existem pacotes prontos de regras e de skills para isso (`godot-skills`, `godot-ai-agent-rules`, a busca de documentação do `godot-forge`). **Teste:** ler o código deles antes de instalar qualquer um, porque rodam no seu computador.
9. **Tarefas pequenas (proposta, coerente com o relato do fórum).** Cada tarefa dada à IA mexe em um sistema, tem um teste e termina com o `check` passando. O trabalho que a IA fez nunca fica sem teste. As portas do plano já são essa regra.
10. **A IA vê o jogo rodando.** O servidor MCP escolhido precisa capturar tela e erros do jogo em execução. Candidatos que prometem isso: Beckett, godot-mcp-enhanced, godot-mcp-runtime. É critério de escolha, não detalhe.

### O que muda nas etapas

- **Etapa 0:** o dono do projeto envia as chaves direto para o ambiente do computador.
- **Etapa 3:** o `.gitattributes` leva `*.glb` e `*.blend`. Texto de cena (.tscn e .tres) não vai para o LFS, porque o valor do formato de texto é o diff legível.
- **Etapa 4:** o AGENTS.md ganha os itens 3, 4, 8 e 9 acima, e o nome da variável de ambiente de cada chave, sem o valor.
- **Etapa 5:** entram o gdtoolkit, o comando `check` com teste de erro plantado, o gancho do Claude Code e a escolha do servidor MCP pelo critério do item 10, na ordem GUT, gdtoolkit, `check`, gancho, MCP.
- **Etapa 6:** os dados dos golpes e dos números nascem em `data/` desde o primeiro código.

### Em aberto desta revisão

- Sistema do computador: Windows (informado), então o formato do comando `check`.
- O nome da opção que trata aviso como erro na 4.8.
- Se o servidor de linguagem do Godot funciona com o Claude Code na 4.8.
- Se a IA consegue criar cenas à mão sem erro.

## Efeito das mudanças de formato na qualidade e formato do próprio GDD

### Efeito no visual

Resposta do dono do projeto confirmada: nenhuma mudança de formato altera o gráfico. Texto ou binário é só o modo de guardar a cena. O visual vem dos modelos do Tripo, dos materiais, das luzes, dos efeitos e do renderizador (aba Qualidade).

Dois efeitos existem e nenhum é visual:

- **Carregamento:** a documentação do Godot diz que [arquivos binários carregam mais rápido](https://docs.godotengine.org/en/4.5/engine_details/file_formats/tscn.html) e por isso certos formatos de texto são compilados na importação. **Teste:** medir o tempo de entrada em cada andar no celular de teste. Se pesar, o texto fica só nos arquivos de trabalho e o jogo exportado usa binário (confirmar a opção de exportação no manual 4.8).
- **Erro de edição à mão:** uma cena em texto pode quebrar por erro de digitação. O comando `check` da revisão acima pega isso.

### Formato do próprio GDD

- **Fonte de verdade:** este documento do Claude Docs, que continua vivo e editável.
- **Cópia para a IA ler no projeto:** exportar em **Markdown** para a pasta `docs/` do projeto, um arquivo por aba (`gdd.md`, `producao.md`, `qualidade.md`). Markdown é texto puro, que o Git compara linha a linha e que a IA lê sem conversão. O AGENTS.md já é Markdown e aponta para esses arquivos.
- **Exportações disponíveis no Claude Docs:** Word, PDF, Markdown, HTML, texto, e cópia para Google Docs ou Notion (fonte: guia do Claude Docs).
- **Word:** só se alguém pedir o arquivo. O formato certo é .docx, não o .doc antigo. O .docx é um pacote compactado que o Git não compara e a IA não lê direto.
- **Regra:** quando o documento mudar, a cópia em `docs/` é exportada de novo. A cópia nunca é editada à mão, para não existirem duas versões diferentes.

## Imagens de referência (arquivos do projeto)

As imagens que o dono do projeto gerou ficam como arquivos na pasta `references/` do projeto. O texto do GDD descreve cada uma, mas o arquivo vale mais que a descrição: a IA abre a imagem antes de criar ou pedir qualquer personagem. As quatro imagens estão prontas para essa pasta e foram enviadas no chat.

| Arquivo em `references/` | O que mostra | Onde é usada |
| --- | --- | --- |
| `agentes_1_a_5_chibi.png` | Os cinco agentes chibi, todos pretos com máscara de gás: capacete com o número grande em branco, placa clara “GAS” no peito e remendo do grau (aparece “A”) no ombro. 1 com binóculo, 2 com rifle de precisão e rede de camuflagem, 3 com rádio nas costas, 4 com fuzil, 5 com maleta médica. | Seção de lore (agentes), aba Qualidade (leitura dos agentes pretos) e primeiro personagem real no Tripo. |
| `viloes_humanos_mutados.png` | Cinco pessoas realistas, de roupa gasta, com partes do corpo deformadas pelo gás em tons de roxo e verde-oliva. Uma tem máscara e tubos. | Vilões e capangas. |
| `monstros_criaturas.png` | Cinco criaturas realistas, magras ou enormes, de pele roxa e pálida, com bocas e rostos na carne. | Monstros comuns. |
| `herois_uniao_terra.png` | Shark (azul, capuz de tubarão), Meteoro (laranja, roxo e dourado, cometa no peito) e Quickstep (preto com listras verde-limão e ciano, óculos). | Heróis da União Terra. |

**Confirmado pelo dono do projeto:** os nomes `viloes_humanos_mutados` e `monstros_criaturas` são rótulos meus, dados pelo que a imagem mostra. Os rótulos estão certos.

### Regras para a IA

- Antes de criar ou pedir um personagem, abrir o arquivo da referência dele em `references/` e comparar o resultado com a imagem.
- A imagem é a referência de estilo e de silhueta. O texto do GDD fica como descrição de comportamento e regras.
- A pasta tem `.gdignore`, então o Godot não importa as imagens e elas não entram no jogo exportado.
- Os PNG vão para o Git LFS (já previsto no `.gitattributes`).
- Imagem nova que o dono gerar entra nesta pasta com nome descritivo (letras, números e sublinhado) e uma linha nesta tabela.

### Uso com o Tripo

O Tripo anuncia [geração a partir de imagem e a partir de várias imagens](https://www.aifreeapi.com/en/posts/tripo-3d.md). As folhas têm cinco personagens em uma imagem, então o primeiro passo do primeiro personagem real é recortar cada um para `references/recortes/` (um arquivo por personagem, fundo liso). **Teste:** ver se o Tripo gera um agente chibi preto com o contorno e a placa do número legíveis a partir de só uma vista. Se faltar detalhe, gerar mais vistas do mesmo personagem como imagem de referência.

### O que as imagens já mostram sobre as regras do jogo

- **Número no capacete e remendo do grau:** o número branco grande no capacete já é a placa clara de leitura prevista na aba Qualidade para os agentes pretos. O remendo do grau aparece como “A” em todos. Como o grau muda a cada run (F até A), **proposta:** o remendo e a placa “GAS” ficam como material ou textura trocada por run, sem refazer o modelo.
- **Paleta dos vilões e monstros:** roxo e verde-oliva, coerente com o gás roxo decidido. A aba Qualidade já pede que o gás roxo dos poderes seja mais saturado, translúcido e brilhante para não se confundir com a pele dos monstros e com o roxo do Meteoro.
- **Heróis:** cores saturadas e muito maiores que os agentes chibi, como o GDD já descreve.
