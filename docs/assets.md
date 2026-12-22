# Lista de origem dos assets

| Nome | Origem | Pacote ou prompt | Data |
| --- | --- | --- | --- |
| `audio/jazz_placeholder.wav` | Sintetizado no projeto | `tools/make_jazz.py`, provisório | 21/12/2026 |
| `art_source/agente_1/tpose.png` | Codex (geração de imagem) | A partir de `references/recortes/agente_1.png`; prompt em `art_source/agente_1/prompt_tpose.txt` | 22/12/2026 |
| `art_source/agente_1/agente_1.glb` | Tripo Studio (assinatura do dono) | Imagem para 3D a partir de `tpose.png`, sem prompt de texto; Smart Mesh P1 (`Nexus-v1.0-20260214`), limite de 8000 faces, textura 2K; modelo `01a29e21-4348-7d41-af22-33ca820e834b`. Arquivo bruto, em meshopt (o Godot não abre) | 22/12/2026 |
| `art_source/agente_1/agente_1_godot.glb` | Blender 5.2, a partir do `agente_1.glb` | Gerado por `art_source/agente_1/preparar_glb.py`: sem compressão, virado para +Z, lentes da máscara refeitas. Aprovado pelo dono em 22/12/2026, ainda sem esqueleto e fora do jogo | 22/12/2026 |
| `art_source/agente_1/agente_1_rig.glb` | Tripo Studio (assinatura do dono) | Esqueleto bípede automático (padrão Tripo, `v3.0-20260909`, 78 ossos) sobre o `agente_1_godot.glb`; modelo `01a29e32-6853-76f4-b659-d7e5dfe37d24`. Arquivo bruto, em meshopt | 22/12/2026 |
| `art_source/agente_1/agente_1_rig_godot.glb` | Blender 5.2, a partir do `agente_1_rig.glb` | Gerado por `art_source/agente_1/converter_rig.py`: tira a compressão e recorta os clipes de `anim/` nas animações `idle`, `run`, `attack_basic`, `shoot`, `death` e `downed`. Ainda fora do jogo | 22/12/2026 |
| `art_source/agente_1/anim/run.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:run` aplicada ao esqueleto do agente 1; 1,25 s; avança 1,857 vez a unidade do modelo por ciclo | 22/12/2026 |
| `art_source/agente_1/anim/idle.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:idle` no esqueleto do agente 1; parado, 15,3 s | 22/12/2026 |
| `art_source/agente_1/anim/slash.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:slash` no esqueleto do agente 1; golpe; usa os quadros 24 a 96 | 22/12/2026 |
| `art_source/agente_1/anim/shoot.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:shoot` no esqueleto do agente 1; tiro; usa só a mira ajoelhada, quadros 95 a 160 | 22/12/2026 |
| `art_source/agente_1/anim/fall.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:fall` no esqueleto do agente 1; morte; usa os quadros 0 a 66 | 22/12/2026 |
| `art_source/agente_1/anim/hurt.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:hurt` no esqueleto do agente 1; sentado e ferido: virou `downed` (caído), não serve para levar dano | 22/12/2026 |
