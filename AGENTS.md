# GAS - Grupamento Anti-Supers

Action RPG roguelike 3D isométrico para PC e Android. O jogador é um agente chibi descartável do GAS (equipes F a A, números 1 a 5 com papel fixo) que investiga ameaças num bunker, usa um gás roxo raro que dá poderes sorteados a um custo de vida máxima, e chama um herói licenciado (IA) para derrotar o vilão. Morrer faz parte: kill cam cômica e um recruta novo no lugar.

Documentos (fonte de verdade fica no Claude Docs; as cópias em `docs/` nunca são editadas à mão):
- `docs/gdd.md`: o jogo (regras, números, mecânicas)
- `docs/producao.md`: ferramentas, ordem de construção, portas de validação
- `docs/qualidade.md`: regras de animação, efeitos, câmera, UI, gore, desempenho
- `docs/ideias.md`: ideias do dono esperando a etapa certa (este se edita à mão)
- `references/`: imagens de referência. Abrir a imagem antes de criar ou pedir qualquer personagem.

## Motor e linguagem

- Godot **4.8 stable**, versão padrão (não .NET). **Só GDScript, nada de C#.**
- Executável local (fora do Git): `tools/godot/Godot_v4.8-stable_win64_console.exe` (abreviado `$godot` abaixo).
- Renderizador: Mobile.
- **Testes no celular estão fora por decisão do dono (21/12/2026):** sem APK, sem celular de teste, sem medir renderizadores no aparelho. As portas das etapas que pedem celular valem no PC (ex.: 60 quadros por segundo medidos no PC). Não exportar para Android nem pedir celular até o dono mudar isso.
- Sistema do dono: Windows. Scripts de apoio em PowerShell.

## Comandos

```powershell
$godot = "tools/godot/Godot_v4.8-stable_win64_console.exe"
& $godot --path . -e                       # abrir o editor
& $godot --path .                          # rodar o jogo
& $godot --headless --path . --import      # importar/verificar o projeto sem janela
& $godot --headless --path . --quit-after 60   # rodar 60 quadros sem janela
```

**Antes de dizer que uma tarefa terminou, rodar o check completo e mostrar o resultado:**

```powershell
powershell -ExecutionPolicy Bypass -File tools/check.ps1                  # completo: import, compilação, gdformat, gdlint, GUT
powershell -ExecutionPolicy Bypass -File tools/check.ps1 -File caminho.gd # rápido, um script
& $godot --headless --path . -s res://addons/gut/gut_cmdln.gd             # só os testes
tools/venv/Scripts/gdformat.exe caminho.gd                                # formatar
```

- Testes: GUT 9.7.1 em `addons/gut/`, configurado em `.gutconfig.json`. Arquivos `tests/**/test_*.gd`, `extends GutTest`. Teste com `await` precisa do `await` de verdade, senão passa falso.
- gdtoolkit 4.8 (gdlint, gdformat) num venv local em `tools/venv/` (fora do Git). Recriar: `python -m venv tools/venv; tools/venv/Scripts/python -m pip install "gdtoolkit==4.*"`.
- O check não confia no código de saída do Godot: lê a saída e reprova com `ERROR`, `SCRIPT ERROR` ou `Parse Error`.
- Gancho do Claude Code (`.claude/settings.json`): depois de cada Edit/Write em `.gd`, roda o check rápido daquele arquivo e devolve o erro na hora.
- Variável sem tipo é erro de compilação (`debug/gdscript/warnings/untyped_declaration=2`). Avisos `unsafe_*` ficam como aviso.

## Servidor MCP (a IA vê o jogo rodando)

- `godot-mcp-runtime` 4.0.1, fixado em `tools/mcp/package.json`, registrado em `.mcp.json` como `godot`. Instalar/recriar: `cd tools/mcp; npm ci --ignore-scripts`.
- Ferramentas principais: `run_project` (rodar, opcional `scene`), `get_debug_output` (prints e erros com linha), `take_screenshot`, `simulate_input`, `run_script` (GDScript no jogo rodando), `stop_project`, `get_scene_tree`, `validate`, `create_scene`/`add_node`/`set_node_properties` (edição sem editor aberto).
- Enquanto o jogo roda, ele injeta um autoload `McpBridge` temporário no `project.godot` e remove ao parar. Se o jogo for morto à força e sobrar a linha `McpBridge=` em `[autoload]`, rodar qualquer ferramenta dele limpa, ou apagar a linha à mão. Nunca commitar essa linha.
- Capturas e arquivos dele ficam em `.mcp/` (fora do Git). Só escuta em 127.0.0.1, com token de sessão.
- Depois de mudar algo visual, rodar e capturar a tela para conferir antes de dizer que terminou.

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

- Ataque inimigo comum não marca o chão: lê-se pela pose e pelo tempo. Só golpe grande marca (`ground_mark` no `AttackData`). Decisão do dono, ver `docs/ajustes.md`.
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
