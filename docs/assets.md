# Lista de origem dos assets

| Nome | Origem | Pacote ou prompt | Data |
| --- | --- | --- | --- |
| `audio/jazz_placeholder.wav` | Sintetizado no projeto | `tools/make_jazz.py`, provisório | 21/12/2026 |
| `art_source/agente_1/tpose.png` | Codex (geração de imagem) | A partir de `references/recortes/agente_1.png`; prompt em `art_source/agente_1/prompt_tpose.txt` | 22/12/2026 |
| `art_source/agente_1/agente_1.glb` | Tripo Studio (assinatura do dono) | Imagem para 3D a partir de `tpose.png`, sem prompt de texto; Smart Mesh P1 (`Nexus-v1.0-20260214`), limite de 8000 faces, textura 2K; modelo `01a29e21-4348-7d41-af22-33ca820e834b`. Arquivo bruto, em meshopt (o Godot não abre) | 22/12/2026 |
| `art_source/agente_1/agente_1_godot.glb` | Blender 5.2, a partir do `agente_1.glb` | Gerado por `art_source/agente_1/preparar_glb.py`: sem compressão, virado para +Z, lentes da máscara refeitas. Aprovado pelo dono em 22/12/2026, ainda sem esqueleto e fora do jogo | 22/12/2026 |
