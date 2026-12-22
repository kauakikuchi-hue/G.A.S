# GAS - Grupamento Anti-Supers

Action RPG roguelike 3D isométrico para PC e Android. O jogador é um agente chibi descartável do GAS (equipes F a A, números 1 a 5 com papel fixo) que investiga ameaças num bunker, usa um gás roxo raro que dá poderes sorteados a um custo de vida máxima, e chama um herói licenciado (IA) para derrotar o vilão. Morrer faz parte: kill cam cômica e um recruta novo no lugar.

Documentos (fonte de verdade fica no Claude Docs; as cópias em `docs/` nunca são editadas à mão):
- `docs/gdd.md`: o jogo (regras, números, mecânicas)
- `docs/producao.md`: ferramentas, ordem de construção, portas de validação
- `docs/qualidade.md`: regras de animação, efeitos, câmera, UI, gore, desempenho
- `references/`: imagens de referência. Abrir a imagem antes de criar ou pedir qualquer personagem.

## Motor e linguagem

- Godot **4.8 stable**, versão padrão (não .NET). **Só GDScript, nada de C#.**
- Executável local (fora do Git): `tools/godot/Godot_v4.8-stable_win64_console.exe` (abreviado `$godot` abaixo).
- Renderizador: Mobile (provisório até o celular de teste ser escolhido e os dois renderizadores serem medidos).
- Sistema do dono: Windows. Scripts de apoio em PowerShell.

## Comandos

```powershell
$godot = "tools/godot/Godot_v4.8-stable_win64_console.exe"
& $godot --path . -e                       # abrir o editor
& $godot --path .                          # rodar o jogo
& $godot --headless --path . --import      # importar/verificar o projeto sem janela
& $godot --headless --path . --quit-after 60   # rodar 60 quadros sem janela
```

Testes (GUT) e o comando `check` ainda não existem: entram na Etapa 5 de `docs/producao.md`. A saída do Godot não é confiável pelo código de saída: sempre ler a saída e tratar `ERROR` ou `SCRIPT ERROR` como falha.

## Estrutura de pastas (snake_case em tudo)

`agents/` agentes 1-5 · `enemies/` monstros, capangas, vilão · `heroes/` Shark, Quickstep, Meteoro · `levels/` bunker, salas · `systems/` gás, combate, revive, fogo amigo, módulos · `ui/` interface e toque · `data/` números do jogo · `audio/` · `third_party/` assets prontos (uma pasta por pacote, ex. Kenney) · `addons/` plugins · `tests/` · `docs/`, `art_source/`, `tools/`, `references/` têm `.gdignore` e não entram no jogo.

Agrupar assets perto da cena que os usa. Uma cena por coisa (um agente, um monstro, uma sala).

## Regras de código

1. Godot 4 apenas. Armadilhas comuns do Godot 3: `KinematicBody` → `CharacterBody3D`, `deg2rad` → `deg_to_rad`, `Position3D` → `Marker3D`, `yield` → `await`, `instance()` → `instantiate()`, `connect("sinal", self, "metodo")` → `sinal.connect(metodo)`, `export var` → `@export var`, `onready` → `@onready`. Antes de usar uma API que não aparece no projeto, confirmar na documentação da 4.8.
2. GDScript todo tipado: variáveis, parâmetros, retornos e sinais.
3. A lógica do jogo não conhece a parte visual (prepara co-op e testes).
4. Números de equilíbrio (dano, custo do gás, preços, tempos) ficam em `data/` (.tres ou JSON), nunca no código.
5. Cenas e recursos sempre em texto (.tscn, .tres). Sem comentários dentro deles (o editor apaga). Cenas novas e ligações de nós: preferir o editor ou o MCP; à mão só trocas pequenas.
6. Toda regra nova de jogo vem com teste. Antes de dizer que terminou, rodar os testes e mostrar o resultado.
7. Uma tarefa pequena por vez, um sistema por tarefa, sem refatorar o que não foi pedido. Nunca duas etapas de produção ao mesmo tempo; cada etapa só avança com a porta verde.
8. Modelos 3D sempre em .glb. Nunca importar .blend direto: o .blend fica em `art_source/` e exporta .glb.

## Regras do jogo que o código respeita

- Sem babysitting: sem "tem certeza?", sem avisos, sem pop-ups explicativos, sem tutorial em texto. Textos curtos e diretos.
- Cores de efeito: vermelho = perigo do inimigo, roxo = gás, azul gelo = cura e tecnologia, amarelo = dano do jogador.
- Fogo amigo sempre ligado, com laser de mira mostrando a intenção.

## Segredos e downloads

- Nada de baixar nem instalar sem avisar o dono.
- Chaves só em variável de ambiente, nunca em código, arquivo do projeto ou chat. Nomes: `TRIPO_API_KEY` (Tripo3D), `GODOT_ANDROID_KEYSTORE_DEBUG_PATH` e afins (exportação Android).
- `.env`, `.godot/` e `tools/godot/` ficam fora do Git.

## Assets

- Ordem: Kenney (CC0) → Tripo3D (plano pago, modelo privado) → Blender.
- Todo asset novo entra na lista de origem em `docs/assets.md` (nome, origem, pacote ou prompt, data). Logo do Kenney nunca entra no jogo.
- Binários pesados (.glb, .png, .blend, áudio, fontes) vão para o Git LFS.
