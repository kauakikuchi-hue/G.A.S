# Botão de interação e loja em grade

Data: 24/12/2026. Estado: **construído em 24/12/2026, por ordem direta do dono**. Falta ele jogar e dizer se ficou bom.

Marcas usadas aqui: **[dono]** = o dono decidiu. **[proposta]** = escolha do Claude, o dono pode trocar.

## Por que mudar

O dono reclamou de dois pontos no clube:

- Para usar o vestiário, entrar no bunker ou comprar no balcão era preciso ficar em cima de um círculo. Havia sete: missão, vestiário, balcão, treino e um para cada caminho de habilidade.
- A loja era uma lista, e ele já tinha pedido grade. As habilidades nem tela tinham: eram três dos círculos.

E deu uma regra: nada por palpite, tudo a partir de outros jogos e sites.

## Referências

Só entram aqui as páginas que foram abertas e lidas.

| De onde | O que a página diz | O que veio para o jogo |
|---|---|---|
| Deep Rock Galactic, [a base](https://deeprockgalactic.wiki.gg/wiki/Rig) e [o bar](https://deeprockgalactic.wiki.gg/wiki/Abyss_Bar) | Cada serviço da base é um objeto ou uma pessoa. Só quem hospeda usa o terminal de missões. O barman mostra o que vende, com descrição e preço, e recusa quem não pode pagar | Porta, barman, armário e saco de pancada no lugar dos círculos. Só o dono da sala escolhe. O barman diz não |
| Roblox, [Proximity Prompts](https://create.roblox.com/docs/ui/proximity-prompts) | O aviso fica preso ao objeto e mostra a tecla, a ação e o nome. Clicar ou tocar nele também vale. Só aparece a certa distância, um por tecla | O botão preso ao objeto, com a tecla em uso, que também se clica e se toca. Um objeto por vez, o mais perto |
| Vampire Survivors, [PowerUps](https://vampire.survivors.wiki/w/PowerUps) | Grade de quadros com nome, figura e marcas do nível comprado, fundo diferente no que está completo, e os detalhes do escolhido numa área fixa com o botão de compra | A grade de cartões, as barrinhas de nível, o cartão comprado com outra borda e o painel fixo ao lado |
| Resident Evil 4, [o Mercador](https://www.gamepressure.com/resident-evil-4-1/merchant/zd10a65) | O mesmo vendedor vende itens e melhora o que você já tem | O barman com duas partes: Itens e Habilidades |

## Regras

### O botão

- **[dono]** Nenhum círculo no chão do clube. O objeto do cenário de cada tela acende e mostra um botão.
- O objeto acende a 1,5 m, com contorno claro. Já aceso, só apaga 0,3 m mais longe, para não piscar na beirada. Números em `data/interact.tres`.
- **[proposta]** A tecla é a mesma da mecânica do número: **E**, ou **Y** no controle. No clube ela não fazia nada, e assim não entra tecla nova. Clicar ou tocar no próprio botão dá no mesmo.
- O botão mostra a tecla de verdade, mesmo trocada nas opções, e muda sozinho entre teclado, controle e toque.
- A linha menor só aparece se há o que dizer: prêmio e vitórias que faltam, pontos ou treinos para gastar.

| Objeto | O que abre |
|---|---|
| Porta de aço, na parede do fundo | A missão, na hora, sem confirmar |
| Barman no balcão | Compras: **Itens** e **Habilidades do número** |
| Armários | Vestiário: **Agentes** (virar outro número) e **Equipamento** (vestir o que a equipe já tem) |
| Saco de pancada, no canto | Treino dos quatro atributos |

### A grade

- **[dono]** Itens e habilidades são vendidos pelo barman, os dois em grade.
- Cada cartão tem figura grande, nome, preço e estado. O escolhido aparece em detalhe num painel fixo ao lado, com o que muda e o botão de levar.

| Estado | Como aparece |
|---|---|
| À venda | Preço em branco |
| Sem dinheiro ou sem ponto | Preço em vermelho; o barman recusa |
| Comprado | Borda roxa, visto e "comprado" |
| Bloqueado | Apagado, com cadeado |

- **[proposta]** Um cartão por nível: as habilidades são 3 caminhos por 3 níveis, o treino são 4 atributos por 3 níveis. O nível 2 mostra duas peças, o 3 mostra três. Assim cada cartão tem um estado só.
- Setas, WASD, direcional e analógico andam nas quatro direções. Para os lados, para na ponta da fileira. Para baixo, numa fileira incompleta, cai no último cartão. Depois da última fileira vem **Sair**; acima da primeira, as partes.
- **[proposta]** Q e E, ou LB e RB, trocam de parte.
- **[proposta]** O primeiro clique ou toque escolhe, o segundo no mesmo cartão leva. Com um só, um toque errado gastaria dinheiro.
- **[proposta]** As teclas 1 a 5 valem como o clique. Antes compravam na hora, mas o cartão não mostra número: quem apertasse 3 para trocar de agente gastaria sem querer.
- O analógico só conta depois da metade do curso, e uma direção que já vinha apertada quando a tela abriu não vale. O andar do agente não mudou.
- A loja no fim de cada andar é a mesma tela, e virou grade junto.
- Preços, níveis, sorteio e o que a compra grava continuam os de antes.
- **[proposta]** Em cima do balcão fica só a peça escolhida, sem etiqueta: o preço já está no cartão.
- A janela tem largura fixa, presa à direita. Quem atende aparece ao lado, do mesmo tamanho, em tela 4:3, 16:10, 16:9 e 20:9.

### Co-op e online

- Como antes, só o dono da tela ou da sala usa os objetos. No online os outros veem a tela, sem mexer.
- As setas andam só na tela de quem compra. O que viaja é a escolha pronta, escrita nos cinco comandos de trocar de agente, e todas as máquinas compram no mesmo quadro. A versão da rede subiu de `gas-5` para `gas-6`.

## Objetivos medíveis

1. Nenhum círculo de ficar em cima na cena do clube.
2. Cada objeto abre a tela dele pelo botão, no teclado, no controle, no clique e no toque.
3. Todo cartão é alcançável só com as setas, em qualquer tamanho de grade.
4. Uma compra feita só com teclas, e outra só com o controle, estão no arquivo da run depois de fechar e abrir.
5. Duas máquinas ligadas terminam iguais, com o convidado apertando as mesmas teclas sem efeito.
6. Nenhum texto do painel ao lado fica por cima de outro, com tudo o que o jogo vende.

Todos medidos em 24/12/2026; os números estão em [ajustes.md](../../ajustes.md).

## Fora desta parte

- Melhorias por missão com roleta, e finalizações vendidas como cosmético.
- As salas novas da base. O armário, o treino e a porta ficam no bar até elas existirem; a peça do botão e as telas já abrem de qualquer cena.
- Os círculos que restam na missão: o balcão e a descida no fim de cada andar (`levels/shop.gd`) e as estações do bunker (`levels/bunker/station.gd`).
- A arte dos cartões no ImageGen. As 38 figuras de agora são fotos dos modelos do jogo.

## O que faria isto dar errado

- O jogador novo não achar a porta. De longe não há letreiro nenhum, só o objeto. Se acontecer, o conserto é luz ou enquadramento, não texto.
- As figuras ficarem velhas quando um corpo ou uma peça mudar. `tools/shoot_cards.gd` refaz todas em cerca de 20 segundos.
- O E abrir a loja e também trocar de parte. O aperto que abre não conta dentro da tela, mas quem apertar duas vezes seguidas muda de aba.
- A grade do barman parecer vazia: ele oferece dois equipamentos e a troca, porque é o que está em `data/shop_club.tres`.

## Limites

- Regras de `AGENTS.md`: números em `data/`, regra sem conhecer o visual, tudo tipado, teste para cada regra, sem texto explicativo, vermelho só para perigo ou falta.
- Nada de serviço pago nem de download: peças feitas por código no Blender.

## Caminhos considerados

1. **Usar a tecla da mecânica do número (escolhido).** Já está no menu de teclas, no controle e no toque.
2. **Uma tecla só para interagir.** O controle já usa todos os botões, e seria mais uma coisa para aprender.
3. **Um cartão por caminho, com marcas de nível, como no Vampire Survivors.** Menos cartões, mas "comprado", "à venda" e "bloqueado" ficariam misturados no mesmo cartão.

## Notas para quem constrói

- Objeto novo: um `InteractSpot` na cena, com `title` e `objects`, e `Interactor.watch(cena, agente)` uma vez. Não usar em cena com `Squad`: lá o E é a mecânica do número.
- Tela nova: uma lista de `ShopPart`, cada uma com suas `ShopRow`. Um tipo novo de cartão, como a finalização cosmética, só precisa de outra parte e de uma figura em `ui/shop/cards/`.
- Vestiário, treino e habilidades abrem de qualquer cena por `HubScreens`.
- Figura nova precisa de Mipmaps ligado na importação; o teste das prateleiras cobra.
- O Godot não liga o A do controle a `ui_accept`. A tela de compras trata o A por conta própria.
