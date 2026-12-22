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

## 21/12/2026: segunda rodada, pedidos do dono

- **Golpe de alvo único:** todo tipo de inimigo alterna o ataque em área com um bote que mira em um agente só e o segue
  durante a preparação. A mira trava nos últimos 6 ou 7 quadros: andar não basta, a esquiva evita. Parede no meio ou
  distância demais soltam a mira. Só o alvo leva dano. Arquivos: `data/attack_enemy_pounce.tres`, `data/attack_enemy_crush.tres`.
- **Decisão do dono: nem todo ataque precisa de marca no chão** (referência: Hades). Vale sobre as regras da aba
  Qualidade de aviso como forma no chão para todo ataque.
  - Golpe comum (pancada e bote dos inimigos pequenos): sem marca. Preparação de 0,5 s com pose, corpo que avermelha e
    pisca 10 quadros antes. A área real aparece só no impacto.
  - Golpe grande (investida em faixa, área e esmagada do bruto): continua com marca no chão.
- **No máximo 2 golpes comuns ao mesmo tempo em cada agente.** Os outros inimigos rondam. Sem a marca, muitos golpes
  juntos virariam dano sem defesa. Número em `data/agent_cube_stats.tres` (`max_attackers`).

Fontes: [vagas de ataque em combate de grupo](https://www.strayspark.studio/blog/attack-token-system-ue5-group-combat-that-feels-fair),
[como desenhar avisos de ataque](https://bugnet.io/blog/how-to-design-enemy-attack-telegraphs),
[crítica à leitura do Hades II](https://nex-3.com/blog/hades-ii-has-a-legibility-problem/).
A pesquisa não achou os tempos exatos dos golpes do Hades: os números acima são nossos, a testar.

## 21/12/2026: porta da Etapa 6 aprovada

O dono jogou depois da segunda rodada e respondeu "Está divertido". Os quadros por segundo passam da meta no PC
(ver `medicoes.md`). Próximo passo do plano: item 5 dos Primeiros passos, núcleo de regras e dados.
