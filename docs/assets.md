# Lista de origem dos assets

| Nome | Origem | Pacote ou prompt | Data |
| --- | --- | --- | --- |
| `audio/jazz_placeholder.wav` | Sintetizado no projeto | `tools/make_jazz.py`, provisório | 21/12/2026 |
| `art_source/agente_1/tpose.png` | Codex (geração de imagem) | A partir de `references/recortes/agente_1.png`; prompt em `art_source/agente_1/prompt_tpose.txt` | 22/12/2026 |
| `art_source/agente_1/agente_1.glb` | Tripo Studio (assinatura do dono) | Imagem para 3D a partir de `tpose.png`, sem prompt de texto; Smart Mesh P1 (`Nexus-v1.0-20260214`), limite de 8000 faces, textura 2K; modelo `01a29e21-4348-7d41-af22-33ca820e834b`. Arquivo bruto, em meshopt (o Godot não abre) | 22/12/2026 |
| `art_source/agente_1/agente_1_godot.glb` | Blender 5.2, a partir do `agente_1.glb` | Gerado por `art_source/agente_1/preparar_glb.py`: sem compressão, virado para +Z, lentes da máscara refeitas. Aprovado pelo dono em 22/12/2026, ainda sem esqueleto e fora do jogo | 22/12/2026 |
| `art_source/agente_1/agente_1_rig.glb` | Tripo Studio (assinatura do dono) | Esqueleto bípede automático (padrão Tripo, `v3.0-20260909`, 78 ossos) sobre o `agente_1_godot.glb`; modelo `01a29e32-6853-76f4-b659-d7e5dfe37d24`. Arquivo bruto, em meshopt | 22/12/2026 |
| `art_source/agente_1/agente_1_rig_godot.glb` | Blender 5.2, a partir do `agente_1_rig.glb` | Gerado por `art_source/agente_1/converter_rig.py`: tira a compressão e junta os clipes de `anim/`, no lugar e com a emenda do ciclo suavizada. Ainda fora do jogo | 22/12/2026 |
| `art_source/agente_1/anim/run.glb` | Tripo Studio (assinatura do dono) | Animação pronta `preset:biped:run` aplicada ao esqueleto do agente 1; 1,25 s; avança 1,857 vez a unidade do modelo por ciclo | 22/12/2026 |
