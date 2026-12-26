# Levantamento: o jogo contra o GDD (22/12/2026)

O código foi lido contra o `gdd.md` e o `qualidade.md`. Cada item diz de onde vem a cobrança e o que mostra que falta.
O problema descrito é o de antes da correção. O que mudou em cada um está em [ajustes.md](ajustes.md).

## Corrigir

| # | Problema | Como se vê | De onde vem a cobrança | Situação |
| --- | --- | --- | --- | --- |
| C1 | A kill cam mostra o monstro errado | A investida mata e aparece o atirador; perseguidor e Espreitador aparecem como investida; todo chefe, como devorador ou tanque | GDD: a morte é "conforme quem o matou" | Feito |
| C2 | A mesma morte pode se repetir em seguida | Nada guarda a última | Qualidade: "uma morte nunca se repete em sequência" | Feito |
| C3 | A morte por choque pisca 7,5 vezes por segundo, em close | `kill_cam.gd`, um ciclo a cada 8 quadros | WCAG 2.3.1: até 3 por segundo, ou área pequena (21.824 px² numa tela de 1024 x 768) | Feito |
| C4 | A tecla T sorteia outro corpo e poder no jogo exportado | `new_recruit` não olha se é o editor | Sobra do protótipo; o GDD diz que o poder não se escolhe | Feito |
| C5 | O caminho Reconhecimento promete mostrar "onde a próxima onda entra" | O bunker não tem ondas | Texto antigo | Feito |
| C6 | O README ensina o jogo de ondas e manda apagar um arquivo para recomeçar | `README.md` | Texto antigo | Feito |

## Adicionar

| # | O que falta | De onde vem a cobrança | Situação |
| --- | --- | --- | --- |
| A1 | O 5 não tem ataque próprio | GDD, decidido: 1, 3 e 5 têm um caminho com tempero ofensivo; no 5, granada de gás na Química | Feito |
| A2 | Reanimação não dá mais tempo para levantar | GDD, tabela dos caminhos | Feito |
| A3 | Chegar ao Esquadrão Alpha não fecha a run, e não há como começar outra | GDD: "o jogo é vencido ao chegar ao Esquadrão Alpha" | Feito |
| A4 | Opção para reduzir o tremor | Qualidade: "existe opção para reduzir". XAG 117 pede o mesmo; o Halo Infinite usa de 0 a 100% | Feito |
| A5 | Vibração no controle, com opção de desligar | Qualidade, tabela de impacto. XAG 110: sempre extra e configurável | Feito |
| A6 | Níveis de qualidade gráfica, e bordas suavizadas | Qualidade: três níveis. O projeto não liga nenhuma suavização; o Godot recomenda MSAA 2x ou 4x | Feito |
| A7 | Trocar as teclas, e um lugar que mostre quais são | XAG 107: remapear todos os controles do jogo. Não está no GDD | Feito |
| A8 | Licenças do Godot e créditos dentro do jogo | A licença MIT obriga; o texto sai do próprio motor | Feito |

## Fica de fora agora, e por quê

| O que falta | Por quê |
| --- | --- |
| Animação própria do 5 curando, do 3 chamando e do 1 mandando | Feita por código em 24/12/2026, sem passar pelo Blender; falta o dono ver |
| Botões de ordem no toque, teste no celular | O dono tirou o celular do escopo em 21/12/2026 |
| Voz no co-op | Em aberto no GDD |
| Online quando o roteador recusa | Escolha do dono, abaixo |
| Mais heróis, mais módulos | O GDD deixa a quantidade em aberto |

## Dados que mudam decisões do GDD

- **Classificação na App Store:** o GDD fala em 17+. A Apple trocou as faixas: agora são 4+, 9+, 13+, 16+ e 18+.
  ([Apple](https://developer.apple.com/news?id=ks775ehf), [TechCrunch](https://techcrunch.com/2025/07/25/apple-broadens-app-stores-age-rating-system))
- **Steam e IA:** o formulário pede para declarar o conteúdo feito com IA que o jogador vê. Os corpos da Tripo entram nisso.
  Ferramenta usada só para trabalhar mais rápido não é o foco. Li a cobertura da imprensa, não a página da Valve.
  ([PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/))
- **Brasil:** o ECA Digital (Lei 15.211/2025) vale desde 17/03/2026 e alcança jogos. Proíbe caixa de recompensa para menores,
  o que o GAS não tem. Há regras para chat, que pesam se o jogo ganhar voz. Conferir a lei antes de publicar.
  ([Senado](https://www12.senado.leg.br/noticias/materias/2026/03/17/eca-digital-para-protecao-on-line-de-criancas-e-adolescentes-entra-em-vigor),
  [Machado Meyer](https://www.machadomeyer.com.br/pt/inteligencia-juridica/publicacoes-ij/direito-digital/estatuto-digital-da-crianca-e-do-adolescente-lei-n-15-211-2025-entra-em-vigor-em-17-de-marco-de-2026))
- **Online sem abrir porta:** o Steam cobra US$ 100 por jogo e oferece a retransmissão; o noray é livre, mas precisa de um
  servidor nosso. Preços vindos de fórum e de blog, a conferir.
  ([fórum do Godot](https://forum.godotengine.org/t/peer-to-peer-connection-without-port-forwarding/93807),
  [netfox.noray](https://godotengine.org/asset-library/asset/2376))

## Fontes das correções

- Piscadas: [WCAG 2.2, critério 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html),
  [área em pixels](https://kb.daisy.org/publishing/docs/conformance/wcag/three-flashes-or-below-threshold.html)
- Tremor, teclas e vibração: [XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117),
  [XAG 107](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107),
  [XAG 110](https://devdocs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-110-haptic-feedback)
- Licenças: [Godot, cumprir as licenças](https://docs.godotengine.org/en/stable/tutorials/legal/complying_with_licenses.html)
- Suavização: [Godot 4.8, antialiasing 3D](https://docs.godotengine.org/en/4.8/tutorials/3d/3d_antialiasing.html)
