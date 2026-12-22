# Registro de ajustes do combate

## 21/12/2026: primeira rodada, depois do teste do dono

Retorno: golpe e tiro sem impacto, movimento ruim, inimigos sem graça, difícil de entender, fácil demais.

| Motivo | O que mudou | Arquivo |
| --- | --- | --- |
| Sem impacto | Sequência de 3 golpes; o terceiro é pesado (hitstop 9, empurrão 14) e atordoa inimigos comuns | `data/attack_light*.tres`, `data/attack_heavy.tres` |
| Sem impacto | Hitstop leve 3 para 4 quadros; tremor máximo 0,45 para 1,1 m; estilhaços, alvo amassa, coice no tiro | `data/attack_light.tres`, `data/camera_iso.tres` |
| Sem impacto | Tiro: dano 8 para 12, preparação 12 para 8 quadros | `data/attack_shot.tres` |
| Movimento | Velocidade 5 para 6,2 m/s; aceleração 40 para 80; freio 60 para 100 | `data/agent_cube_stats.tres` |
| Movimento | Esquiva nova: 13 quadros, 12 sem dano, espera de 22 | `data/dodge.tres` |
| Inimigos | Três tipos: comum (círculo), investida (faixa) e bruto (círculo grande, não atordoa) | `data/enemy_*.tres`, `data/attack_enemy_*.tres` |
| Fácil demais | Ondas crescentes, recomeçam na queda, 35 de vida por onda vencida; o aliado parado atrai menos | `data/waves.tres` |
| Entender | Barras de vida, seta de mira, círculo no alvo automático, borda vermelha no dano, número da onda | `ui/`, `agents/aim_marker.gd` |
