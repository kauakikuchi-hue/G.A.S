# Luta com finalização: plano de construção

> **Para quem executa:** seguir com superpowers:executing-plans, tarefa por tarefa. Os passos usam `- [ ]`.

**Objetivo:** os aliados derrubam, só o jogador finaliza; um mutante também pode finalizar um agente caído.

**Arquitetura:** "caído" é um estado de `Damageable`: ao zerar, quem cai emite `downed`, e `died` só sai em `finish()`. Cada regra nova mora numa classe pequena própria (`FallClock`, `AgentFinish`, `Execution`, `StrikeSlots`, `IdleWatch`), usada por `EnemyCube`, `AgentCube` e `Squad`. O visual (`FallMarker`, `EnemyModel`, `AgentModel`, `HitSpark`) só observa.

**Ferramentas:** Godot 4.8, GDScript tipado, GUT 9.7.1, Blender 5.2 por script, ImageGen pelo Codex.

**Desenho:** `docs/superpowers/specs/2026-12-24-luta-finalizacao-design.md`

## Restrições globais

- Números em `data/`; lógica sem conhecer o visual; tudo tipado; teste para cada regra nova.
- Sem tutorial, pop-up ou "tem certeza?". Cores: vermelho perigo, roxo gás, azul gelo cura, amarelo dano do jogador.
- Queda, contagem e finalizações contadas em quadros de física, iguais em todas as máquinas do online.
- Nada de baixar nem instalar. Asset novo registrado em `docs/assets.md`.
- **Sem commit:** o dono não pediu, e a árvore tem trabalho anterior dele misturado. No lugar do commit, cada tarefa termina com os testes dela verdes.

## Atenção na revisão

1. Mutante derrubado com alguém em cima do lugar onde ele levanta: não prende ninguém.
2. Golpe apertado antes da queda não vira finalização.
3. Trocar de agente no meio da finalização: ela termina e a proteção acaba.
4. Devorador comendo uma presa que é finalizada: ele larga e não ganha o traço.
5. Agente levantado pelo 5 no meio da finalização do mutante: o mutante desiste.

---

### Tarefa 1: mutante cai, conta e levanta

**Arquivos:** criar `systems/combat/fall_clock.gd`, `ui/fall_marker.gd`, `tests/unit/test_fall.gd`; mudar `systems/combat/damageable.gd`, `enemies/enemy_stats.gd`, `enemies/enemy_cube.gd`, `enemies/enemy_{binder,stalker,supporter,devourer,boss,model}.gd`, `data/enemy_*_stats.tres`.

**Interfaces que nascem aqui:**
- `Damageable`: `signal downed`, `signal rose`, `var falls: bool`, `var shielded: bool`, `is_fallen() -> bool`, `rise(fraction: float)`, `finish()`.
- `FallClock` (RefCounted): `var left: int`, `var total: int`, `var held: bool`, `var wanted: bool`, `start(frames: int)`, `stop()`, `tick() -> bool` (verdadeiro quando a contagem acaba), `is_running() -> bool`, `progress() -> float` (1 no começo, 0 no fim).
- `EnemyCube`: `var fall: FallClock`, `is_fallen() -> bool`, `is_rising() -> bool`, `get_up(fraction: float)`, `_let_go()` (solta presa, mira e golpe; vale na queda e na morte; as subclasses trocam `_on_died` por ela), `shove(direction: Vector3, frames: int)`.
- `EnemyStats`: `down_frames: int = 360`, `rise_health: float = 0.5`.

- [x] Teste: vida zera, `downed` sai uma vez e `died` não; `is_alive()` falso; `can_be_hit()` falso.
- [x] Teste: depois de 360 quadros levanta com 50% da vida; `RISE_FRAMES = 30` sem atacar, mas apanhando.
- [x] Teste: `finish()` emite `died` e o corpo some; `down_frames = 0` morre direto.
- [x] Teste: `fall.held` para a contagem; caído não colide; levantar com um agente no mesmo lugar deixa os dois se mexerem.
- [x] Fichas: comuns 360; Brutamontes e Devorador 420; capangas e vilões 480 com `rise_health = 0.15`; o Devorador que vira chefe passa a 0,15.
- [x] `FallMarker`: anel vermelho que esvazia e segundos; amarelo com a tecla de Golpe quando `fall.wanted`.
- [x] Ajustar os testes antigos que matavam com um golpe: derrubar e chamar `finish()`.

### Tarefa 2: o jogador finaliza

**Arquivos:** criar `agents/agent_finish.gd`, `systems/combat/finish_data.gd`, `systems/combat/finisher_data.gd`, `data/finish.tres`, `data/finishers/coronha.tres`, `tests/unit/test_finish.gd`; mudar `agents/agent_cube.gd`, `agents/agent_attack.gd`, `agents/agent_model.gd`.

**Interfaces:**
- `FinishData`: `reach 2.0`, `cone_deg 120`, `frames 42`, `impact_frame 26`, `guard_after 10`, `push_radius 2.5`, `push_frames 20`, `stand_off 0.9`, `shake 0.5`, `hitstop 8`.
- `FinisherData`: `id`, `display_name`, `clip: StringName`, `sound: StringName`.
- `AgentFinish` (Node, criado por `AgentCube` como `finish`): `candidate() -> EnemyCube`, `try_start() -> bool`, `is_active() -> bool`, `frame() -> int`, `step() -> Vector3`, `finisher: FinisherData`, `signal landed(enemy: EnemyCube)`.
- `AgentCube`: `var driven: bool = true` (falso em aliado de IA; o `Squad` mantém), `is_busy()` inclui a finalização.

- [x] Teste: `try_start()` a 1,8 m e de frente finaliza no quadro 26; a 4 m ou de costas, não; mutante de pé, não.
- [x] Teste: aliado de IA nunca começa; aperto guardado antes da queda não finaliza.
- [x] Teste: `shielded` do começo ao quadro 52, e falso depois, mesmo trocando de agente no meio.
- [x] Teste: no impacto, mutante comum a 2 m é empurrado e atordoado por 20 quadros; chefe não.
- [x] Teste: dois agentes no mesmo caído, só o primeiro começa.
- [x] `AgentAttack`: aperto de Golpe tenta `try_start()` antes de `request()`.

### Tarefa 3: o mutante finaliza o agente

**Arquivos:** criar `enemies/execution.gd`, `systems/combat/execution_data.gd`, `data/execution.tres`, `tests/unit/test_execution.gd`; mudar `enemies/enemy_cube.gd`, `enemies/enemy_stats.gd` (`executes: bool`), `agents/agent_cube.gd`, `agents/squad.gd`, `agents/agent_brain.gd`, `systems/squad/down_clock.gd` (`age: int`), `ui/down_marker.gd`, `enemies/enemy_model.gd`.

**Interfaces:**
- `ExecutionData`: `grace_frames 240`, `range 10.0`, `reach 1.3`, `frames 90`, `rest_frames 300`.
- `Execution` (RefCounted): `static open_to(agent: AgentCube) -> bool`, `wants(enemy: EnemyCube) -> bool`, `step(enemy: EnemyCube) -> Vector3` (velocidade), `is_striking() -> bool`, `progress() -> float`, `cancel()`, `victim() -> AgentCube`.
- `AgentCube`: `var down_clock: DownClock` (nulo sem equipe), `var executioner: EnemyCube`, `signal finished_off`.
- `Damageable.take_hit(..., by)`: agentes passam a si mesmos em `by`.

- [x] Teste: nada antes de 240 quadros caído; depois, um só mutante vai; em 90 quadros o agente está perdido.
- [x] Teste: golpe leve de quem é comandado por gente interrompe; golpe leve de aliado, não; pesado de aliado, sim; espera 300 quadros.
- [x] Teste: agente levantado no meio faz o mutante desistir.
- [x] Teste: aliado escolhe primeiro quem está finalizando.

### Tarefa 4: Suporte, Devorador, chefes e salas

**Arquivos:** `enemies/enemy_supporter.gd`, `enemies/enemy_devourer.gd`, `enemies/enemy_boss.gd`, `enemies/devourer_data.gd`, `levels/bunker/bunker_director.gd`, `tests/unit/test_new_roles.gd`, `tests/unit/test_devourer.gd`, `tests/unit/test_final_fight.gd`.

- [x] Suporte: o ritual chama `get_up(0.7)` no caído mais perto; saem `raised`, `_corpses`, `_on_raised`, `RAISED_HEALTH`. Finalizado não volta.
- [x] Devorador: caído vem antes de ferido; `_swallow` usa `finish()`; presa finalizada corta a refeição sem traço nem dinheiro.
- [x] Sala, chefe, moedas e onda continuam em `died`; `_is_fighting()` conta caído.
- [x] Teste: vilão a zero cai, o estágio não muda; depois de `finish()`, vitória.

### Tarefa 5: ordem na luta

**Arquivos:** criar `systems/combat/strike_slots.gd`, `systems/squad/idle_watch.gd`, `systems/combat/fight_data.gd`, `data/fight.tres`, `tests/unit/test_fight_order.gd`; mudar `systems/combat/damageable.gd`, `systems/progress/grade_data.gd`, `data/grades.tres`, `agents/squad.gd`, `agents/agent_brain.gd`, `agents/agent_skills.gd`, `enemies/enemy_cube.gd` e subclasses, fichas de vida.

**Interfaces:**
- `FightData`: `ally_damage 0.5`, `idle_frames 240`, `idle_aggro 2.0`, `idle_range 12.0`.
- `GradeData.strikers: int`: F e E 3, D e C 4, B e A 5.
- `StrikeSlots` (RefCounted): `limit: int`, `reserved: Damageable`, `claim(attacker: Node, target: Damageable) -> bool`, `release(attacker: Node)`, `count() -> int`.
- `IdleWatch` (RefCounted): `tick(fighting: bool)`, `act()`, `is_idle() -> bool`.
- `EnemyCube`: `var holder: AgentCube`, `_prey() -> Damageable`.
- `AgentCube.act()`: chamado por golpe, tiro, habilidade, gás, ordem, levantar, base e finalização.

- [x] Teste: 3 vagas na equipe inteira, com golpe marcado contando; chefe não gasta vaga; quem morre devolve.
- [x] Teste: 240 quadros sem agir em luta dobra a atenção e guarda uma vaga; andar não conta; agir desfaz.
- [x] Teste: cada aliado segura um mutante diferente; o segurado ataca quem segura até um jogador bater nele.
- [x] Teste: aliado causa metade; jogador, inteiro. (Depois da medição: 30%.)
- [x] Vida: comuns a 60% (75→45, 70→42, 60→36, 55→33, 80→48, 280→168, 260→156); capangas e vilões a 70% (1300→910, 850→595, 3800→2660, 4400→3080, 3200→2240). Ronda a 4,5 m. (Depois da medição: comuns a 42%.)

### Tarefa 6: animações

**Arquivos:** `art_source/monstros/anim_monstro.py`, `enemies/models/*.glb`, `art_source/agente_1/anim_chibi.py`, `agents/agent_1/agent_1.glb`, `enemies/enemy_model.gd`, `agents/agent_model.gd`, `tests/unit/test_enemy_model.gd`.

- [x] Mutantes: `fallen` (laço de 90 quadros), `rise` (30), `finished` (24), partindo do fim de `death`.
- [x] Agente: `finish_1` (42 quadros, impacto no 26).
- [x] Teste: todos os modelos têm os três clipes; o corpo escolhe `fallen` caído e `rise` levantando.
- [x] Conferir em captura: Perseguidor, Brutamontes, um rastejante e o vilão.

### Tarefa 7: efeitos desenhados e camadas

**Arquivos:** criar `systems/combat/fx/` (desenhos e `fx_sprite.gdshader`), `systems/combat/fx_art.gd`; mudar `systems/combat/hit_spark.gd`, `systems/gas/gas_fx.gd`, `agents/agent_shot.gd`, `agents/muzzle_flash.gd`, `agents/agent_attack.gd`, `agents/agent_marker.gd`, `enemies/enemy_shooter.gd`, `enemies/enemy_supporter.gd`, `enemies/enemy_binder.gd`; pedidos em `art_source/efeitos/`; teste `tests/unit/test_fx.gd`.

- [x] 17 desenhos do ImageGen em branco e cinza sobre preto: 3 cortes, 3 impactos, 4 estilhaços, 3 clarões, 1 rastro, 2 poeiras, 1 onda.
- [x] `HitSpark.spawn(parent, point, color, power, direction)` mantém a assinatura; nasce `HitSpark.dust(parent, point)` para aliados.
- [x] Teste: golpe e tiro de aliado usam `dust`, sem clarão no corpo e sem tremor; os de jogador, os dois.
- [x] Teste: nenhum `BoxMesh`, `SphereMesh` ou `TorusMesh` nesses efeitos.
- [x] Som dos aliados 8 dB abaixo; rótulo dos aliados some com luta e volta depois.

### Tarefa 8: medir e ajustar

- [x] `tools/sim_bunker.gd`: opções de ambiente `GAS_IDLE`, `GAS_NUM`, `GAS_FLOOR`; robô finaliza; conta dano, quedas e finalizações por agente.
- [x] 24 andares em paralelo, 7 por vez; comparar com a tabela do desenho; ajustar só números em `data/`.
- [x] Conferir se aliados travam no vazamento tóxico.
- [x] Quadro mais pesado do andar 1 antes e depois.

### Tarefa 9: fechar

- [x] Rede `gas-5`; `docs/ajustes.md`, `docs/assets.md`, `docs/relatorio.md`.
- [x] `tools/check.ps1` completo.
