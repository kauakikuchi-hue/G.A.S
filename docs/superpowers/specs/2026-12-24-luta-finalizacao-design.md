# Luta, parte 1: derrubar e finalizar

Data: 24/12/2026. Estado: **aprovado pelo dono em 24/12/2026**. Depois da aprovação ele acrescentou que os agentes também podem ser finalizados; as regras disso estão na seção própria.

Marcas usadas aqui: **[dono]** = o dono decidiu. **[proposta]** = escolha do Claude, o dono pode trocar.

## Por que mudar

O dono descreveu a luta como confusa, "um looping de só bater e bater", e disse que muitas vezes o mais seguro é não fazer nada e deixar a IA resolver.

Medição com o robô, em 24 andares (grau F, sementes 1 a 4, andares 1 a 3):

| | Dano do jogador | Mortes do jogador | Andar 1 | Andar 2 | Andar 3 |
|---|---|---|---|---|---|
| Lutando | 18% | 66 de 458 | 4 de 4 | 3 de 4 | 1 de 4 |
| Parado nas lutas | 3% | 8 de 265 | 3 de 4 | 1 de 4 | 0 de 4 |

O robô travou em 5 desses andares, contados aqui como não passados. Ele não usa gás nem marca alvos.

## A ideia

Os aliados seguram e derrubam. Só o jogador finaliza. Quem não é finalizado levanta.

```
 lutando ──vida zera──> CAÍDO (anel esvaziando, 6 s)
    ^                     │                    │
    │                     │ ninguém finalizou  │ jogador perto aperta Golpe
    └──levanta, 50% vida──┘                    v
                                          FINALIZADO
                              animação de 0,7 s, dinheiro cai,
                              mutantes em volta são empurrados
```

## Regras

### Cair e levantar

- **[dono]** O mutante que zera a vida cai, com animação própria e contagem para levantar.
- **[proposta]** A contagem é de 6 s nos comuns, 7 s no Brutamontes e no Devorador, 8 s em capangas e vilões.
- **[proposta]** Levanta com 50% da vida (chefes e vilões com 15%), acordado, e leva 0,5 s para ficar de pé. Já pode apanhar nesse tempo, mas ainda não ataca.
- **[proposta]** Vale sempre, sem limite de vezes e sem levantar mais fraco. Se enfraquecesse, ficar parado voltaria a funcionar.
- Caído não anda, não ataca, não bloqueia passagem, não leva dano e não é alvo de ninguém. Os tiros passam por cima.
- A contagem para enquanto alguém finaliza e quando a sala está longe e desligada.
- **[proposta]** O dinheiro só cai na finalização.

### Finalizar

- **[dono]** O jogador aperta um botão, há uma animação de finalização e a câmera não muda.
- **[proposta]** O botão é o de **Golpe** (J, botão esquerdo, ou o mesmo do controle), e só vale um aperto feito depois da queda. Com um caído ao alcance, Golpe finaliza em vez de bater. Os gatilhos do controle estão livres para um botão próprio, mas bater até cair e apertar de novo é um gesto só e não pede tecla nova.
- Vale a até 2 m da borda do corpo, num cone de 120° para onde o jogador mira. Com vários no alcance, vai no mais perto da mira.
- Dura 42 quadros (0,7 s), com o impacto no quadro 26. O jogador não leva dano do começo ao fim, e a animação não pode ser cancelada.
- **[proposta]** No impacto, mutantes comuns a até 2,5 m são empurrados e perdem 20 quadros. Chefes não.
- Só quem é comandado por gente finaliza, com qualquer número, sem exceção. Se o agente do jogador cai, o controle já passa sozinho para outro de pé (`SquadControl`, `SquadParty`), então sempre há alguém que pode finalizar.
- Dois jogadores no mesmo alvo: vale o de menor lugar na sala; o outro dá um golpe normal.

### Agente caído também pode ser finalizado

- **[dono]** Um mutante pode finalizar um agente caído.
- **[proposta]** Só depois de 4 s no chão, e só um mutante por vez na luta inteira. Vai o comum acordado mais perto, a até 10 m: Perseguidor, Investida, Brutamontes ou Espreitador. Quem luta de longe e os chefes não finalizam.
- **[proposta]** Em cima do corpo, ele leva 1,5 s. A marca do agente caído pisca em vermelho e toca um aviso.
- Um golpe de jogador, um golpe pesado de qualquer um ou a queda do mutante interrompe. Quem foi interrompido espera 5 s para tentar de novo.
- Os aliados atacam primeiro quem está finalizando. O 5 pode levantar o caído no meio da finalização, se terminar antes.
- Finalizado, o agente está perdido nesta missão, igual a quem não é levantado a tempo hoje. Como hoje, o jogador já está com outro agente nessa hora, e a missão só acaba com todos no chão.
- Sem câmera especial.

### Quem mexe com os caídos

- **Suporte:** em vez de recriar mortos, o ritual dele levanta um caído na hora, com 70% da vida. Finalizado não volta nunca. O golpe pesado continua interrompendo o ritual.
- **Devorador:** prefere caídos a feridos. Se terminar de comer, fica com o traço e guarda o dinheiro da presa, como hoje. Finalizar a presa antes corta a refeição.
- **Capangas e vilões:** também caem e precisam ser finalizados. O portão, a loja e a vitória só vêm depois disso.
- **Herói:** ajuda a derrubar o vilão, mas não finaliza. O jogador finaliza e o herói fica com o holofote, como já é na história.
- **Cartão-chave:** cai no chão na primeira queda de quem o carrega.

### Ordem na luta

- **[proposta]** O limite de atacantes passa a ser da equipe inteira: 3 ao mesmo tempo nos graus F e E, 4 em D e C, 5 em B e A. Hoje são 2 por agente, até 10 juntos, e os golpes com marca no chão nem contam. Agora todos contam, menos os do chefe.
- Quem espera vaga ronda a 4,5 m em vez de 3,2 m, para abrir espaço.
- **Segurar:** cada aliado pega um mutante diferente, e o mutante segurado ataca quem o segura até um jogador bater nele. Sobrando aliado, ele ajuda no mais perto do jogador. A ordem Focar continua valendo por cima.
- **[proposta]** O dano de quem não é comandado por gente cai para 50%, e a vida dos mutantes comuns cai para 60%. Assim uma sequência completa do jogador (10 + 10 + 25 = 45) derruba o Perseguidor, que passa de 75 para 45 de vida. Nos graus altos a vida ainda sobe até 30%, como hoje, e aí falta um golpe. Capangas e vilões ficam com 70%.
- **[proposta]** Ficar 4 s numa luta sem bater, atirar, usar habilidade, dar ordem, levantar alguém ou mexer em algo dobra a atenção dos mutantes no jogador e reserva para ele uma das vagas de ataque. Só andar não conta como agir.

### O que brilha na tela

| Camada | O quê | Como aparece |
|---|---|---|
| 1, forte | Golpe do jogador, finalização, aviso de golpe inimigo | Desenho cheio, clarão no corpo, tremor, som alto |
| 2, média | Mutante caído | Anel vermelho que esvazia e os segundos. Fica amarelo, com o botão, só no que será finalizado |
| 3, fraca | Golpe e tiro dos aliados | Poeira cinza pequena, sem clarão, sem tremor, som 8 dB mais baixo |

- Na luta, os aliados mostram só o anel no chão, sem o rótulo. O rótulo volta quando a luta acaba.
- As esferas, cubos e barras dos efeitos de combate saem: faísca, rastro de tiro, clarão da arma, mira do Atirador, anéis e raios do gás e fio do Suporte. Entram desenhos do ImageGen, no estilo de serigrafia já usado no jogo, em branco e cinza para receberem a cor do código (amarelo jogador, vermelho perigo, roxo gás).
- São cerca de 17 desenhos: 3 cortes, 3 impactos, 4 estilhaços, 3 clarões de arma, 1 rastro, 2 poeiras, 1 onda da finalização.

### Animações

- **Mutantes** (11 modelos): `fallen` (no chão, respirando e se debatendo), `rise` e `finished`. São feitas pelo script do Blender que já anima todos eles, `art_source/monstros/anim_monstro.py`, partindo do fim da `death`.
- **Agentes:** `finish_1`, que apoia a bota no corpo e crava a coronha. Serve para qualquer arma. Todos os agentes usam o mesmo corpo, então uma animação basta.

### Finalizações compradas

- **[dono]** Outras finalizações são vendidas nas lojas como cosméticos, mais caras.
- Esta parte entrega a padrão e deixa a finalização como arquivo em `data/finishers/` (nome, animação, desenho, som). Duração, quadro do impacto e alcance são iguais em todas: cosmético não dá vantagem.
- A venda fica na parte 2, com a loja em grade. **[proposta]** Compra permanente, com dinheiro, acima do item mais caro de hoje ($ 120).

## Objetivos medíveis

1. Robô lutando, nas mesmas sementes: pelo menos 30% do dano (hoje 18%), andar 1 em 4 de 4 e tempo de luta no andar 1 até 30% acima de hoje (111 a 126 s).
2. Robô parado: passa o andar 1 em 0 de 4 (hoje 3 de 4).
3. Nunca mais de 3 mutantes comuns atacando juntos no grau F.
4. Golpe de aliado nunca gera clarão nem tremor.
5. Nenhuma `BoxMesh`, `SphereMesh` ou `TorusMesh` nos efeitos de combate listados acima.
6. Mutante finaliza agente caído só com a janela e a interrupção acima, nunca dois ao mesmo tempo.
7. O quadro mais pesado do andar 1 não fica mais lento que hoje, medido no PC.

A sensação só o dono pode julgar: o fim da parte 1 é ele jogar o andar 1.

## Fora desta parte

Loja em grade, melhorias de classe e Doses (parte 2). Escudo do Brutamontes, espinhos, placas e acabamento dos corpos (parte 3). Vozes, eco e sons novos (parte 4); aqui só muda o volume dos aliados. Finalizar mutante dormindo.

## O que faria isto dar errado

- Sala que não abre porque há um caído que ninguém alcança, por exemplo dentro do vazamento tóxico. Ele levanta e volta a perseguir; o robô precisa confirmar que nenhuma sala fica presa.
- Finalização virar pausa chata. Se 0,7 s cansar, o número está em `data/`.
- Perder agente sem ter como reagir. Os 4 s, o 1,5 s e o aviso existem para isso; os três números estão em `data/`.
- O número 2 sofrer por ter de chegar perto. Observar no teste do dono; o alcance está em `data/`.
- Mais uma camada de marcas na tela. Por isso o rótulo dos aliados some na luta.

## Limites

- Regras de `AGENTS.md`: números em `data/`, lógica sem conhecer o visual, tudo tipado, teste para cada regra nova, sem tutorial nem pop-up.
- Online em passo travado: queda, contagem e finalização são contadas em quadros de física, nunca pela animação. A versão da rede sobe de `gas-4` para `gas-5`.
- Sem câmera lenta no mundo: só a pausa curta nos dois corpos, que já existe.

## Caminhos considerados

1. **Caído como estado da vida (escolhido).** Ao zerar, a vida avisa "caiu"; "morreu" só sai na finalização. Como o resto do jogo já ignora quem está com a vida zerada, aliados, mira e ordens param sozinhos, e sala, moedas e chefe continuam ouvindo "morreu".
2. **Trocar o corpo por um cadáver que recria o mutante.** É o que o Suporte faz hoje. Perde mutação, marca e posição na sala.
3. **Barra de postura em todos.** Existe nos chefes. Poria mais uma barra em cada mutante, contra o pedido de limpar a tela.

Para o que depende do jogador, foram oferecidos "Eu finalizo" e "Eu comando". **[dono]** Ficou o primeiro.

## Notas para quem constrói

- `Damageable.take_hit` emite `died` ao zerar. O novo aviso só vale para quem tem contagem na ficha (`EnemyStats`); agentes e objetos, como a câmera de vigia, continuam iguais.
- `EnemyCube._physics_process` trata "vida zerada" como morte e apaga o corpo. É ali que entram caído e levantar.
- `EnemyDevourer._swallow` mata a presa com um golpe de dano enorme. Isso só a derrubaria: precisa encerrar direto.
- `EnemySupporter` guarda onde os mutantes morreram e pede um novo à sala (`raised`, `_on_raised`). Tudo isso sai.
- `BunkerDirector._is_fighting` precisa contar caído como luta, senão a loja abre com mutante prestes a levantar.
- A esquiva liga e desliga `invulnerable` a cada quadro. A finalização precisa de proteção que a esquiva não apague.
- `AgentAttack` guarda aperto antecipado: ele não pode virar finalização.
- `tools/sim_bunker.gd` precisa aprender a finalizar e ganhar a opção de ficar parado e a contagem de dano e finalizações por agente.
- Testes que matam mutante com um golpe vão mudar, porque agora ele cai. Há 20 arquivos de teste que usam golpe ou morte; nem todos mudam.
- Conferir se os aliados travam ao contornar o vazamento tóxico, como o robô travou em 4 andares.

Fica a critério de quem constrói: nomes de classes e sinais, onde mora o contador de vagas da equipe, o formato das folhas de desenho e a ordem das tarefas.
