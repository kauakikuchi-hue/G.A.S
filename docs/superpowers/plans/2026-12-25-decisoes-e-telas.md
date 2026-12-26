# Decisões e telas: plano

**Regras:** `docs/superpowers/specs/2026-12-25-decisoes-e-telas-design.md`. **Desenho das telas:** `docs/mecanicas/telas.md`.

**Como se divide:** base comum primeiro (uma pessoa), depois cinco frentes ao mesmo tempo na mesma pasta, cada uma dona dos
seus arquivos; no fim, juntar, testar, jogar e fotografar.

## Vale para todas

- `AGENTS.md` inteiro. GDScript tipado; números em `data/`; regra nova com teste; sem tutorial em texto; textos curtos.
- Online: as máquinas jogam os mesmos quadros. Sorteio só com `SimClock.dice()`; escolha só pelo comando do piloto.
- Nada de `git`, nada de editar `docs/`, nada de baixar. Não editar arquivo de outra frente; em arquivo dividido, trocas
  pequenas com Edit, relendo antes.
- Testes: só os seus e os dos arquivos tocados, em processos separados e ao mesmo tempo, até 4 de cada vez.

## O que mais pode dar errado (cada um tem teste na frente dona)

1. Sair e reabrir o jogo com papel de baixa pendente, ou run gravada antes desta mudança. (mortes)
2. Dois jogadores confirmando o mesmo número no mesmo quadro. (seleção)
3. Quem carrega o tonel, ou a testemunha, cair, trocar de agente ou descer no elevador. (missão)
4. O 1 mandar inalar alguém caído, sem usos ou já com poder. (gás)
5. Vilão morto pela equipe com dinheiro zero, ou pelo Meteoro caindo. (herói)

## Base comum

- [x] `ui/paper/paper.gd` (`Paper`), `paper_card.gd`, `paper_screen.gd` (`PaperScreen`) e texturas em `ui/paper/`
- [x] Ações `order_gas` (G) e `inventory` (I, Back) em `project.godot`, `Pilot.ACTIONS`, `KeyBinds`; `Online.VERSION`
- [x] `Casualties`, `ContractBoard`, `HeroGrudge` com `pack/read/clear`, ligados a `Session`
- [x] Névoa: `Damageable.veil`, que a equipe não reescreve

## Frentes

- [x] **A. Seleção** · `ui/select/*`, `ui/game_title.gd`, `agents/party.gd`, `levels/lobby/lobby_party.gd`,
  `agents/squad_party.gd`, `ui/shop/hub_screens.gd`, `systems/progress/locker_shelf.gd` · `test_select.gd`
- [x] **B. Inventário** · `ui/inventory/*`, `ui/menu/agent_sheet.gd`, `ui/menu/game_menu.gd`, `ui/hud/own_card.gd` ·
  `test_inventory.gd`
- [x] **C. Gás** · `systems/gas/*`, `agents/agent_gas.gd`, `agents/squad_orders.gd`, `data/reactions/*` · `test_reactions.gd`
- [x] **D. Mortes e herói** · `systems/progress/casualties.gd`, `hero_grudge.gd`, `levels/base/memorial.gd`, `heroes/*` ·
  `test_casualties.gd`, `test_hero_grudge.gd`
- [x] **E. Missão** · `systems/progress/contract_*.gd`, `levels/bunker/contracts/*`, `floor_door.gd`, `floor_plan.gd`,
  `data/contracts/*` · `test_contracts.gd`, `test_room_prize.gd`

## Juntar

- [x] Check completo em partes; uma missão inteira pelo robô; online com duas máquinas locais; fotos em 16:9, 20:9 e 4:3
- [x] `docs/ajustes.md`, `docs/assets.md`
