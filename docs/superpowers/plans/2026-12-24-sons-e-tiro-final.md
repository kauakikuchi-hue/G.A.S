# Sons de interface e tiro final: plano de construção

> **Para quem executa:** usar superpowers:executing-plans, tarefa por tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** os nove sons de interface deixam de doer e ganham volume próprio, e a finalização padrão vira um tiro à queima-roupa.

**Como:** os sons saem do mesmo gerador de hoje, com camadas gravadas e altura medida com o peso do ouvido. O tiro usa as animações `aim` e `shoot` que já estão nos corpos; o tronco inclina para apontar a arma ao caído. As regras da luta não mudam.

**Ferramentas:** Godot 4.8, GDScript tipado, GUT, Python com numpy e scipy, ffmpeg.

**Desenho:** `docs/superpowers/specs/2026-12-24-acabamento-design.md`, partes 4 e 5.

## Restrições gerais

- GDScript todo tipado; número de equilíbrio em `data/`; toda regra nova com teste escrito antes.
- 42 quadros, impacto no 26, alcance e proteção iguais aos de hoje.
- Nenhum som de interface acima de −29 (sentido) nem com mais de 10% da energia acima de 2 kHz.
- Só pacotes do Kenney que já estão em `KENNEY/`. Nada é baixado.
- Outros dois agentes trabalham na mesma pasta: não tocar em `levels/lobby/`, `levels/base/`, `levels/shop*`, `ui/shop/`, `systems/interact/`, `ui/interact/`, `data/shop*`.
- Sem commit: o dono não pediu.

## O que costuma quebrar

- Arma vazia ou recarregando: a finalização dispara do mesmo jeito e o pente continua como estava. (Tarefa 2)
- Mutante baixo ajoelhado: a arma aponta para ele, e não por cima. (Tarefa 2)
- Colado no corpo: o agente recua até a distância do tiro, e não atravessa. (Tarefa 2)
- Arquivo de opções antigo, sem o volume novo: abre com o volume cheio. (Tarefa 1)
- Volume da interface em zero: menus mudos, luta normal. (Tarefa 1)

---

### Tarefa 1: sons de interface e volume próprio

**Arquivos:**
- Mudar: `tools/make_audio.py`, `audio/buses.tres`, `systems/audio/sfx.gd`, `systems/game_settings.gd`, `ui/menu/game_menu.gd`, `levels/bunker/clue.gd`, `docs/assets.md`
- Refazer: `audio/sfx/{ui_move,ui_ok,ui_back,click,order,buy,code_ok,code_bad,door}.ogg`
- Teste: `tests/unit/test_audio.gd`, `tests/unit/test_menu.gd`

**Interfaces:**
- Entrega: `Sfx.INTERFACE: StringName = &"Interface"`, `Sfx.is_interface(sound: StringName) -> bool`, opção `"interface"` em `GameSettings`.

- [ ] **Passo 1: testes que falham**

```gdscript
func test_interface_tem_canal_proprio() -> void:
	assert_gt(AudioServer.get_bus_index(&"Interface"), 0)
	for sound: StringName in [&"ui_move", &"ui_ok", &"ui_back", &"buy", &"order", &"click", &"code_ok", &"code_bad"]:
		assert_true(Sfx.is_interface(sound), sound)
	for sound: StringName in [&"door", &"pistol", &"coin", &"warn_slam"]:
		assert_false(Sfx.is_interface(sound), sound)


## Nenhum som de interface é mais forte que o tiro da pistola do jogador.
func test_interface_nao_passa_do_tiro() -> void:
	var shot: float = _loudest(&"pistol", PISTOL_DB)
	for sound: StringName in UI_DB:
		assert_lt(_loudest(sound, UI_DB[sound]), shot, sound)
```

`_loudest(sound, volume_db)` mede a janela de 50 ms mais forte, em dB, com `AudioStreamPlayback.mix_audio`. `PISTOL_DB = -7.0`; `UI_DB` guarda o maior volume usado em cada chamada do código.

Em `test_menu.gd`, repetir `test_volume_muda_o_canal` para `"interface"` e `&"Interface"`.

- [ ] **Passo 2:** rodar os dois arquivos no GUT; esperado: falha por canal e função inexistentes.
- [ ] **Passo 3:** receitas novas em `make_audio.py`, as mesmas de `sons/fazer.py` (no zip das amostras), com `save_felt(path, x, felt)` no lugar de `save`. Valores de arquivo, já descontado o volume da chamada: `ui_move −28`, `ui_ok −26`, `ui_back −28`, `click −30`, `order −31`, `buy −26`, `code_ok −26`, `code_bad −23`, `door −23`. O gerador para com erro se passar do limite. Novo argumento `ui` gera só esses nove.
- [ ] **Passo 4:** canal `Interface` em `buses.tres` (saída no Master), `Sfx.dress` escolhe avisos, interface ou efeitos; opção `"interface": 1.0`; linha "Interface" abaixo de "Efeitos". Volume da troca de nível do menu passa de −6 para −12 e o da pista, de +4 para 0.
- [ ] **Passo 5:** importar, rodar os dois arquivos de teste; esperado: tudo passa. Medir os nove arquivos de novo e comparar com a tabela do desenho.

### Tarefa 2: tiro no monstro deitado

O primeiro desenho punha o caído de joelhos. O dono corrigiu em 24/12/2026: "o tiro tem que ser com o monstro deitado". Esta é a versão construída.

**Arquivos:**
- Criar: `systems/combat/body_drop.gd`, `data/finishers/tiro.tres`, `tests/unit/test_body_drop.gd`
- Mudar: `systems/combat/finisher_data.gd`, `systems/combat/finish_data.gd`, `systems/weapons/weapon_data.gd`, `enemies/enemy_stats.gd`, `enemies/enemy_cube.gd`, `enemies/enemy_model.gd`, `agents/agent_finish.gd`, `agents/agent_model.gd`, `agents/agent_[1-5]/*.tscn` (eixo do cano), `art_source/monstros/anim_monstro.py` (Devorador), os `.tres` de cada um
- Teste: `tests/unit/test_finish.gd`, `tests/unit/test_devourer.gd`

**Interfaces:**
- `BodyDrop.start(body, direction, back, radius)`, `step() -> Vector3`, `rest() -> Vector3`, `offset(rising) -> Vector3`, `toward`, `stood`: o ponto do mutante sai dos pés e termina no meio do corpo deitado, em 24 quadros; parede atrás encurta o caminho.
- `EnemyStats.lie_back` e `lie_height`: medidos na malha caída de cada um. `EnemyCube.middle() -> Vector3`: meio do tronco, de pé ou deitado.
- `FinisherData.shoots`, `stand_off`, `approach_frames`; `WeaponData.finish_room`: metros a mais para arma comprida.
- `AgentFinish.point() -> Vector3`, `is_shooting() -> bool`, `sound() -> StringName`, sinal `fired`; `AgentModel.barrel() -> Vector3`.

- [x] **Testes que falham primeiro:** fica deitado até o tiro; para ao lado do tronco, e não nas pernas; a câmera mostra o agente e o corpo; alcance dos pés até o corpo; cano no corpo com 1, 2 e 4 em quatro mutantes; escudo do Brutamontes no chão; o tiro não gasta bala e soa como a arma; a marca fica no meio do corpo de todos os mutantes; parede segura o corpo; Devorador tomba de lado.
- [x] **Construção** e testes passando.
- [x] **Fotos** com pistola, precisão e fuzil contra os treze mutantes, olhadas uma por uma.

A venda da "Coronhada" no bar entra depois que a loja nova estiver pronta, porque usa a tela dela.
