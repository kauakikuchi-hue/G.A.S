# Medições

Etapa 6, protótipo de cubos. 21/12/2026, no PC do dono (AMD Radeon RX 7600), renderizador Mobile (Vulkan),
janela de 1152x648, vsync desligado, rodando pelo Godot sem exportar. A meta é 60 quadros por segundo (16,7 ms por quadro).

| Cena | Média | Quadro p99 | Pior quadro | Quadros acima de 16,7 ms | Chamadas de desenho |
| --- | --- | --- | --- | --- | --- |
| Sala de teste (2 agentes, 2 inimigos), 12 s | 2160 qps | 1,9 ms | 3,9 ms | 0 | 24 |
| Carga (5 agentes, 22 inimigos), 10 s | 1838 qps | 2,3 ms | 4,5 ms | 0 | 63 |
| Onda 8 depois dos ajustes (15 inimigos no início), 12 s | 1240 qps | 6,2 ms | 7,1 ms | 0 | não medido |
| Missão D com a equipe de 5 e as ondas 1 e 2, 30 s (22/12/2026) | mediana 0,6 ms por quadro | 2,3 ms | 17,1 ms | 1, no quadro em que a onda 2 nasce | não medido |

Na primeira onda depois de abrir o jogo houve um quadro isolado de 34 ms, ainda sem causa confirmada.
Em outra medição da missão D, de 45 s, houve um quadro isolado de 103 ms, que não se repetiu na seguinte.

São cubos sem modelos, gás, sangue nem kill cam: não valem como previsão do jogo final nem do celular.
O renderizador Compatibility não foi medido.

## Missão completa com corpos e efeitos (22/12/2026)

Metrô no grau B, robô jogando, janela de 1280x720, vsync desligado, 100 s de jogo, mesmo PC. Três corridas:
mediana de 0,9 a 1,0 ms por quadro, p99 de 3,4 a 3,7 ms, de 2 a 6 quadros acima de 16,7 ms.
Na primeira corrida houve uma travada isolada de 880 ms, que não se repetiu nas outras duas; causa não confirmada.
