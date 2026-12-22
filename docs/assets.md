# Lista de origem dos assets

| Nome | Origem | Pacote ou prompt | Data |
| --- | --- | --- | --- |
| `audio/jazz_placeholder.wav` | Sintetizado no projeto | `tools/make_jazz.py`, provisório | 21/12/2026 |
| `art_source/agente_1/tpose.png` | Codex (geração de imagem) | A partir de `references/recortes/agente_1.png`; prompt em `art_source/agente_1/prompt_tpose.txt` | 22/12/2026 |
| `art_source/agente_1/agente_1.glb` | Tripo Studio (assinatura do dono) | Imagem para 3D a partir de `tpose.png`, sem prompt de texto; Smart Mesh P1 (`Nexus-v1.0-20260214`), limite de 8000 faces, textura 2K; modelo `01a29e21-4348-7d41-af22-33ca820e834b`. Arquivo bruto, em meshopt (o Godot não abre) | 22/12/2026 |
| `art_source/agente_1/agente_1_godot.glb` | Blender 5.2, a partir do `agente_1.glb` | Gerado por `art_source/agente_1/preparar_glb.py`: sem compressão, virado para +Z, lentes da máscara refeitas. Aprovado pelo dono em 22/12/2026, ainda sem esqueleto e fora do jogo | 22/12/2026 |
| `art_source/agente_1/agente_1_rig.glb` | Tripo Studio (assinatura do dono) | Esqueleto bípede automático (padrão Tripo, `v3.0-20260909`, 78 ossos) sobre o `agente_1_godot.glb`; modelo `01a29e32-6853-76f4-b659-d7e5dfe37d24`. Arquivo bruto, em meshopt | 22/12/2026 |
| `art_source/agente_1/agente_1_rig_godot.glb` | Blender 5.2, a partir do `agente_1_rig.glb` | Gerado por `art_source/agente_1/converter_rig.py`: tira a compressão, recorta `death` dos clipes de `anim/` e junta as animações próprias de `anim_chibi.py`: `idle`, `run`, `run_aim`, `aim`, `shoot`, `attack_light_1`, `attack_light_2`, `attack_heavy`, `hurt`, `dodge` e `downed`, nos tempos de `data/`. No jogo como `agents/agent_1/agent_1.glb` (cópia) | 22/12/2026 |
| `art_source/agente_1/anim/run.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:run` aplicada ao esqueleto do agente 1; 1,25 s; não é mais usada: o pé deslizava | 22/12/2026 |
| `art_source/agente_1/anim/idle.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:idle` no esqueleto do agente 1; parado; não é mais usado: as mãos entravam nas bolsas da coxa | 22/12/2026 |
| `art_source/agente_1/anim/slash.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:slash` no esqueleto do agente 1; golpe; não é mais usado: lento demais para o jogo | 22/12/2026 |
| `art_source/agente_1/anim/shoot.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:shoot` no esqueleto do agente 1; tiro; não é mais usado: ajoelhado e com a arma torta | 22/12/2026 |
| `art_source/agente_1/anim/fall.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:fall` no esqueleto do agente 1; morte; usa os quadros 0 a 66 | 22/12/2026 |
| `art_source/agente_1/anim/hurt.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:hurt` no esqueleto do agente 1; sentado e ferido; não é mais usado: pernas atravessadas | 22/12/2026 |
| `art_source/pistola/pistola.glb` | Blender 5.2, feita por código | Gerada por `art_source/pistola/pistola.py`; desenho próprio, sem marca nem modelo real; 848 triângulos. No jogo como `agents/weapons/pistol.glb` (cópia) | 22/12/2026 |
| `art_source/agente_2/tpose.png` | Codex (geração de imagem) | A partir de `references/recortes/agente_2.png` e de `art_source/agente_1/tpose.png`; prompt em `art_source/agente_2/prompt_tpose.txt` | 22/12/2026 |
| `art_source/agente_2/agente_2_rig_godot.glb` | Corpo, esqueleto e animações do agente 1 (Tripo Studio + código); número e capa feitos por código no Blender | Montado por `art_source/agente_2/montar.py`; o "2" vem de `tpose.png`; 9.755 triângulos; nove ossos na capa. Ainda fora do jogo | 22/12/2026 |
| `art_source/rifle_precisao/rifle_precisao.glb` | Feito por código no Blender, desenho próprio, sem marca | `art_source/rifle_precisao/rifle_precisao.py`; 1.412 triângulos. Animações do agente 2 com ele: `art_source/agente_2/anim_rifle.py`. No jogo: `agents/weapons/sniper_rifle.glb` | 22/12/2026 |
| `agents/agent_2/agent_2.glb` | Corpo do agente 1 (Tripo) com capa feita no Blender | `art_source/agente_2/montar.py` | 22/12/2026 |
| `agents/agent_4/agent_4.glb`, `agents/agent_3/agent_3_skin.jpg`, `agents/agent_5/agent_5_skin.jpg` | Corpo do agente 1 (Tripo) com outro número | `art_source/equipe/montar.py` | 22/12/2026 |
| `agents/agent_3/radio.glb`, `agents/agent_5/medic_bag.glb`, `agents/weapons/assault_rifle.glb` | Feitos por código no Blender, desenho próprio | `art_source/equipe/` | 22/12/2026 |
| `third_party/kenney_space_station/` e `third_party/kenney_factory/` | Kenney (CC0), pacotes baixados pelo dono em `KENNEY/` | Computadores, camas, máquinas, caixas e alavancas do bunker; as cores do andar são aplicadas por `levels/bunker/bunker_solid.gdshader` | 22/12/2026 |
| `third_party/kenney_mini_characters/` | Kenney (CC0), pacote baixado pelo dono em `KENNEY/` | Três civis reféns, com as animações do pacote | 22/12/2026 |
